--
-- Database Triggers
-- Enforces the business rules (BR-1 .. BR-12) inside the database, so every client
-- (API, psql, reporting tools) is held to the same rules.
-- Requires functions.sql to be loaded first.
--

-- =====================================================================
-- ENROLLMENT
-- =====================================================================

-- 1. Keep CurrentEnrollment in sync (BR-1)
-- Only seat-holding enrollments (Pending, Enrolled, Completed) count. Dropping or withdrawing
-- frees the seat, whether the row is updated or deleted.
CREATE OR REPLACE FUNCTION fn_UpdateEnrollmentCount()
RETURNS TRIGGER AS $$
DECLARE
    v_offering INTEGER;
BEGIN
    FOR v_offering IN
        SELECT DISTINCT x FROM unnest(ARRAY[
            CASE WHEN TG_OP <> 'DELETE' THEN NEW.OfferingID END,
            CASE WHEN TG_OP <> 'INSERT' THEN OLD.OfferingID END
        ]) AS x WHERE x IS NOT NULL
    LOOP
        UPDATE CourseOffering
        SET CurrentEnrollment = (
            SELECT COUNT(*) FROM Enrollment
            WHERE OfferingID = v_offering
              AND Status IN ('Pending', 'Enrolled', 'Completed')
        )
        WHERE OfferingID = v_offering;
    END LOOP;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_UpdateEnrollmentCount
AFTER INSERT OR UPDATE OR DELETE ON Enrollment
FOR EACH ROW
EXECUTE FUNCTION fn_UpdateEnrollmentCount();

-- 2. Prevent over-enrollment (BR-1)
-- The offering row is locked so two concurrent enrollments cannot both take the last seat.
-- An administrator can override with: SET LOCAL lms.admin_override = 'on';
CREATE OR REPLACE FUNCTION fn_PreventOverEnrollment()
RETURNS TRIGGER AS $$
DECLARE
    curr_count INTEGER;
    max_count INTEGER;
BEGIN
    IF NEW.Status NOT IN ('Pending', 'Enrolled') OR fn_AdminOverride() THEN
        RETURN NEW;
    END IF;

    SELECT MaxEnrollment INTO max_count
    FROM CourseOffering
    WHERE OfferingID = NEW.OfferingID
    FOR UPDATE;

    SELECT COUNT(*) INTO curr_count
    FROM Enrollment
    WHERE OfferingID = NEW.OfferingID
      AND Status IN ('Pending', 'Enrolled', 'Completed');

    IF curr_count >= max_count THEN
        RAISE EXCEPTION 'Course is full. Cannot enroll. (BR-1: % of % seats taken)', curr_count, max_count;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_PreventOverEnrollment
BEFORE INSERT ON Enrollment
FOR EACH ROW
EXECUTE FUNCTION fn_PreventOverEnrollment();

-- 3. Validate new enrollments and status changes (BR-2, BR-3, BR-4, BR-9, BR-12)
CREATE OR REPLACE FUNCTION fn_ValidateEnrollment()
RETURNS TRIGGER AS $$
DECLARE
    v_course    INTEGER;
    v_term      INTEGER;
    v_active    BOOLEAN;
    v_missing   TEXT;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        -- BR-12: an enrollment record always belongs to the same student and offering
        IF NEW.StudentID <> OLD.StudentID OR NEW.OfferingID <> OLD.OfferingID THEN
            RAISE EXCEPTION 'An enrollment cannot be moved to another student or offering; create a new enrollment instead (BR-12)';
        END IF;

        -- BR-12: Pending -> Enrolled -> (Completed | Dropped | Withdrawn)
        IF NEW.Status IS DISTINCT FROM OLD.Status THEN
            IF NOT (
                (OLD.Status = 'Pending'  AND NEW.Status = 'Enrolled') OR
                (OLD.Status = 'Enrolled' AND NEW.Status IN ('Completed', 'Dropped', 'Withdrawn'))
            ) THEN
                RAISE EXCEPTION 'Invalid enrollment status change % -> % (BR-12)', OLD.Status, NEW.Status;
            END IF;
        END IF;

        IF NEW.Status IN ('Dropped', 'Withdrawn') AND NEW.DropDate IS NULL THEN
            NEW.DropDate := CURRENT_TIMESTAMP;
        END IF;

        RETURN NEW;
    END IF;

    -- INSERT -----------------------------------------------------------
    -- BR-12: new enrollments start at Pending or Enrolled
    IF NEW.Status NOT IN ('Pending', 'Enrolled') THEN
        RAISE EXCEPTION 'New enrollments must start as Pending or Enrolled, not % (BR-12)', NEW.Status;
    END IF;

    -- BR-9: only users holding the Student role can enroll
    IF NOT fn_HasRole(NEW.StudentID, 'Student') THEN
        RAISE EXCEPTION 'User % does not have the Student role and cannot enroll (BR-9)', NEW.StudentID;
    END IF;

    SELECT co.CourseID, co.TermID, c.IsActive
    INTO v_course, v_term, v_active
    FROM CourseOffering co
    JOIN Course c ON c.CourseID = co.CourseID
    WHERE co.OfferingID = NEW.OfferingID;

    -- BR-4: only active courses (which always have an instructor) accept enrollments
    IF NOT v_active THEN
        RAISE EXCEPTION 'Course for offering % is not active and cannot accept enrollments (BR-4)', NEW.OfferingID;
    END IF;

    -- BR-3: a student may take a course only once per term (across all sections)
    IF EXISTS (
        SELECT 1
        FROM Enrollment e
        JOIN CourseOffering co ON co.OfferingID = e.OfferingID
        WHERE e.StudentID = NEW.StudentID
          AND co.CourseID = v_course
          AND co.TermID = v_term
          AND e.Status IN ('Pending', 'Enrolled', 'Completed')
          AND e.EnrollmentID <> NEW.EnrollmentID
    ) THEN
        RAISE EXCEPTION 'Student % is already enrolled in this course for this term (BR-3)', NEW.StudentID;
    END IF;

    -- BR-2: every prerequisite must be passed (grade D or better), unless an admin overrides
    IF NOT fn_AdminOverride() THEN
        SELECT string_agg(pc.CourseCode, ', ' ORDER BY pc.CourseCode)
        INTO v_missing
        FROM CoursePrerequisite cp
        JOIN Course pc ON pc.CourseID = cp.PrereqCourseID
        WHERE cp.CourseID = v_course
          AND NOT EXISTS (
              SELECT 1
              FROM Enrollment e
              JOIN CourseOffering co ON co.OfferingID = e.OfferingID
              JOIN Grade g ON g.EnrollmentID = e.EnrollmentID
              WHERE e.StudentID = NEW.StudentID
                AND co.CourseID = cp.PrereqCourseID
                AND g.LetterGrade IS NOT NULL
                AND g.LetterGrade <> 'F'
          );

        IF v_missing IS NOT NULL THEN
            RAISE EXCEPTION 'Student % has not passed the prerequisite(s): % (BR-2)', NEW.StudentID, v_missing;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_ValidateEnrollment
BEFORE INSERT OR UPDATE ON Enrollment
FOR EACH ROW
EXECUTE FUNCTION fn_ValidateEnrollment();

-- =====================================================================
-- COURSE OFFERING AND STAFF
-- =====================================================================

-- 4. The in-charge instructor must hold the Instructor role (BR-4, BR-9)
CREATE OR REPLACE FUNCTION fn_ValidateOfferingInstructor()
RETURNS TRIGGER AS $$
BEGIN
    -- A missing instructor is rejected by the NOT NULL constraint
    IF NEW.InstructorID IS NOT NULL AND NOT fn_HasRole(NEW.InstructorID, 'Instructor') THEN
        RAISE EXCEPTION 'User % does not have the Instructor role and cannot be in charge of an offering (BR-4)', NEW.InstructorID;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_ValidateOfferingInstructor
BEFORE INSERT OR UPDATE OF InstructorID ON CourseOffering
FOR EACH ROW
EXECUTE FUNCTION fn_ValidateOfferingInstructor();

-- 5. Additional instructors / TAs must hold the matching role (UR-9, BR-9)
CREATE OR REPLACE FUNCTION fn_ValidateOfferingStaff()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.StaffRole = 'Instructor' AND NOT fn_HasRole(NEW.UserID, 'Instructor') THEN
        RAISE EXCEPTION 'User % does not have the Instructor role (BR-9)', NEW.UserID;
    ELSIF NEW.StaffRole = 'TA' AND NOT fn_HasRole(NEW.UserID, 'TA') THEN
        RAISE EXCEPTION 'User % does not have the TA role (BR-9)', NEW.UserID;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_ValidateOfferingStaff
BEFORE INSERT OR UPDATE ON OfferingStaff
FOR EACH ROW
EXECUTE FUNCTION fn_ValidateOfferingStaff();

-- 6. Prevent circular prerequisites (BR-2 integrity)
CREATE OR REPLACE FUNCTION fn_PreventPrerequisiteCycle()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        WITH RECURSIVE chain(CourseID) AS (
            SELECT PrereqCourseID FROM CoursePrerequisite WHERE CourseID = NEW.PrereqCourseID
            UNION
            SELECT cp.PrereqCourseID
            FROM CoursePrerequisite cp
            JOIN chain ON cp.CourseID = chain.CourseID
        )
        SELECT 1 FROM chain WHERE CourseID = NEW.CourseID
    ) THEN
        RAISE EXCEPTION 'Prerequisite % -> % would create a circular prerequisite chain', NEW.CourseID, NEW.PrereqCourseID;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_PreventPrerequisiteCycle
BEFORE INSERT OR UPDATE ON CoursePrerequisite
FOR EACH ROW
EXECUTE FUNCTION fn_PreventPrerequisiteCycle();

-- =====================================================================
-- ASSESSMENTS
-- =====================================================================

-- 7. Total assessment weight per offering may not exceed 100% (BR-8)
-- Applies to assignments and quizzes together.
CREATE OR REPLACE FUNCTION fn_CheckOfferingWeights()
RETURNS TRIGGER AS $$
DECLARE
    v_total DECIMAL(7,2);
BEGIN
    -- Serialise weight changes for this offering
    PERFORM 1 FROM CourseOffering WHERE OfferingID = NEW.OfferingID FOR UPDATE;

    IF TG_TABLE_NAME = 'assignment' THEN
        SELECT COALESCE(SUM(WeightPercentage), 0) INTO v_total
        FROM Assignment WHERE OfferingID = NEW.OfferingID AND AssignmentID <> NEW.AssignmentID;
        v_total := v_total + (SELECT COALESCE(SUM(WeightPercentage), 0) FROM Quiz WHERE OfferingID = NEW.OfferingID);
    ELSE
        SELECT COALESCE(SUM(WeightPercentage), 0) INTO v_total
        FROM Quiz WHERE OfferingID = NEW.OfferingID AND QuizID <> NEW.QuizID;
        v_total := v_total + (SELECT COALESCE(SUM(WeightPercentage), 0) FROM Assignment WHERE OfferingID = NEW.OfferingID);
    END IF;

    IF v_total + NEW.WeightPercentage > 100 THEN
        RAISE EXCEPTION 'Total assessment weight for offering % would be % percent (BR-8: maximum is 100 percent)',
            NEW.OfferingID, v_total + NEW.WeightPercentage;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_CheckAssignmentWeights
BEFORE INSERT OR UPDATE OF WeightPercentage, OfferingID ON Assignment
FOR EACH ROW
EXECUTE FUNCTION fn_CheckOfferingWeights();

CREATE TRIGGER trg_CheckQuizWeights
BEFORE INSERT OR UPDATE OF WeightPercentage, OfferingID ON Quiz
FOR EACH ROW
EXECUTE FUNCTION fn_CheckOfferingWeights();

-- 8. Submissions: enrollment, lateness, versioning, score range, grader (BR-5, BR-6, BR-7)
CREATE OR REPLACE FUNCTION fn_ValidateSubmission()
RETURNS TRIGGER AS $$
DECLARE
    v_offering  INTEGER;
    v_due       TIMESTAMP;
    v_max       DECIMAL(5,2);
    v_allowlate BOOLEAN;
BEGIN
    IF TG_OP = 'UPDATE' AND (NEW.AssignmentID <> OLD.AssignmentID OR NEW.StudentID <> OLD.StudentID
                             OR NEW.VersionNumber <> OLD.VersionNumber) THEN
        RAISE EXCEPTION 'A submission cannot be moved to another assignment, student, or version (BR-7)';
    END IF;

    SELECT OfferingID, DueDate, MaxPoints, AllowLateSubmission
    INTO v_offering, v_due, v_max, v_allowlate
    FROM Assignment WHERE AssignmentID = NEW.AssignmentID;

    IF TG_OP = 'INSERT' THEN
        -- Only students actively (or previously) enrolled in the offering can submit
        IF NOT EXISTS (
            SELECT 1 FROM Enrollment
            WHERE StudentID = NEW.StudentID AND OfferingID = v_offering
              AND Status IN ('Enrolled', 'Completed')
        ) THEN
            RAISE EXCEPTION 'Student % is not enrolled in the offering for assignment %', NEW.StudentID, NEW.AssignmentID;
        END IF;

        -- BR-7: keep every submission; number versions automatically per student/assignment
        SELECT COALESCE(MAX(VersionNumber), 0) + 1 INTO NEW.VersionNumber
        FROM Submission
        WHERE AssignmentID = NEW.AssignmentID AND StudentID = NEW.StudentID;
    END IF;

    -- BR-5: lateness is derived from the timestamps, never entered by hand
    NEW.IsLate := NEW.SubmissionDate > v_due;

    IF TG_OP = 'INSERT' AND NEW.IsLate AND NOT v_allowlate THEN
        RAISE EXCEPTION 'Assignment % does not accept late submissions (due %)', NEW.AssignmentID, v_due;
    END IF;

    -- BR-6: points must be between 0 and the assignment maximum
    IF NEW.Score IS NOT NULL AND NEW.Score > v_max THEN
        RAISE EXCEPTION 'Score % exceeds the maximum of % points for assignment % (BR-6)', NEW.Score, v_max, NEW.AssignmentID;
    END IF;

    -- Only the offering's teaching staff (or an admin) can grade
    IF NEW.GradedByID IS NOT NULL
       AND NOT fn_IsOfferingStaff(NEW.GradedByID, v_offering)
       AND NOT fn_HasRole(NEW.GradedByID, 'Admin') THEN
        RAISE EXCEPTION 'User % is not on the teaching staff of offering % and cannot grade it', NEW.GradedByID, v_offering;
    END IF;

    IF NEW.Score IS NOT NULL AND NEW.GradedDate IS NULL THEN
        NEW.GradedDate := CURRENT_TIMESTAMP;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_ValidateSubmission
BEFORE INSERT OR UPDATE ON Submission
FOR EACH ROW
EXECUTE FUNCTION fn_ValidateSubmission();

-- 9. Quiz attempts: enrollment, attempt limit, auto-scoring, score range (UR-5, BR-6)
CREATE OR REPLACE FUNCTION fn_ValidateQuizAttempt()
RETURNS TRIGGER AS $$
DECLARE
    v_offering   INTEGER;
    v_max        DECIMAL(5,2);
    v_attempts   INTEGER;
    v_used       INTEGER;
    v_subjective INTEGER;
    v_questions  INTEGER;
BEGIN
    IF TG_OP = 'UPDATE' AND (NEW.QuizID <> OLD.QuizID OR NEW.StudentID <> OLD.StudentID) THEN
        RAISE EXCEPTION 'A quiz attempt cannot be moved to another quiz or student';
    END IF;

    SELECT OfferingID, MaxPoints, NumberOfAttempts
    INTO v_offering, v_max, v_attempts
    FROM Quiz WHERE QuizID = NEW.QuizID;

    IF TG_OP = 'INSERT' THEN
        IF NOT EXISTS (
            SELECT 1 FROM Enrollment
            WHERE StudentID = NEW.StudentID AND OfferingID = v_offering
              AND Status IN ('Enrolled', 'Completed')
        ) THEN
            RAISE EXCEPTION 'Student % is not enrolled in the offering for quiz %', NEW.StudentID, NEW.QuizID;
        END IF;

        SELECT COUNT(*) INTO v_used FROM QuizAttempt
        WHERE QuizID = NEW.QuizID AND StudentID = NEW.StudentID;

        IF v_used >= v_attempts OR NEW.AttemptNumber > v_attempts THEN
            RAISE EXCEPTION 'Student % has no attempts left for quiz % (allowed: %)', NEW.StudentID, NEW.QuizID, v_attempts;
        END IF;
    END IF;

    IF NEW.IsCompleted AND NEW.SubmitTime IS NULL THEN
        NEW.SubmitTime := CURRENT_TIMESTAMP;
    END IF;

    IF NEW.SubmitTime IS NOT NULL AND NEW.SubmitTime < NEW.StartTime THEN
        RAISE EXCEPTION 'SubmitTime cannot be before StartTime';
    END IF;

    -- UR-5: automatically score quizzes made up only of objective questions
    IF NEW.IsCompleted AND NEW.Score IS NULL AND NEW.ResponsesJSON IS NOT NULL THEN
        SELECT COUNT(*), COUNT(*) FILTER (WHERE QuestionType IN ('Essay', 'FileUpload'))
        INTO v_questions, v_subjective
        FROM QuizQuestion WHERE QuizID = NEW.QuizID;

        IF v_questions > 0 AND v_subjective = 0 THEN
            SELECT COALESCE(SUM(qq.Points), 0) INTO NEW.Score
            FROM QuizQuestion qq
            WHERE qq.QuizID = NEW.QuizID
              AND lower(trim(NEW.ResponsesJSON ->> qq.QuestionID::TEXT)) = lower(trim(qq.CorrectAnswer));
        END IF;
    END IF;

    -- BR-6
    IF NEW.Score IS NOT NULL AND NEW.Score > v_max THEN
        RAISE EXCEPTION 'Score % exceeds the maximum of % points for quiz % (BR-6)', NEW.Score, v_max, NEW.QuizID;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_ValidateQuizAttempt
BEFORE INSERT OR UPDATE ON QuizAttempt
FOR EACH ROW
EXECUTE FUNCTION fn_ValidateQuizAttempt();

-- 10. Question points may not exceed the quiz maximum (UR-5, BR-6)
CREATE OR REPLACE FUNCTION fn_CheckQuizQuestionPoints()
RETURNS TRIGGER AS $$
DECLARE
    v_total DECIMAL(7,2);
    v_max   DECIMAL(5,2);
BEGIN
    SELECT MaxPoints INTO v_max FROM Quiz WHERE QuizID = NEW.QuizID FOR UPDATE;

    SELECT COALESCE(SUM(Points), 0) + NEW.Points INTO v_total
    FROM QuizQuestion WHERE QuizID = NEW.QuizID AND QuestionID <> NEW.QuestionID;

    IF v_total > v_max THEN
        RAISE EXCEPTION 'Question points for quiz % would total %, above the quiz maximum of %', NEW.QuizID, v_total, v_max;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_CheckQuizQuestionPoints
BEFORE INSERT OR UPDATE OF Points, QuizID ON QuizQuestion
FOR EACH ROW
EXECUTE FUNCTION fn_CheckQuizQuestionPoints();

-- =====================================================================
-- GRADES
-- =====================================================================

-- 11. Final grades only for active or completed enrollments (BR-6, BR-12)
CREATE OR REPLACE FUNCTION fn_ValidateGrade()
RETURNS TRIGGER AS $$
DECLARE
    v_status enrollment_status;
BEGIN
    SELECT Status INTO v_status FROM Enrollment WHERE EnrollmentID = NEW.EnrollmentID;
    IF v_status NOT IN ('Enrolled', 'Completed') THEN
        RAISE EXCEPTION 'Cannot record a final grade for a % enrollment', v_status;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_ValidateGrade
BEFORE INSERT OR UPDATE OF EnrollmentID ON Grade
FOR EACH ROW
EXECUTE FUNCTION fn_ValidateGrade();
