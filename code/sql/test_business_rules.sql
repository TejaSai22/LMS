--
-- Business Rule Test Suite
-- Tries to break each rule and reports PASS/FAIL. Everything runs inside one transaction
-- that is rolled back, so the seeded data is left untouched.
-- Run after setup.sql:
--     psql -h localhost -U postgres -d lms_db -f code/sql/test_business_rules.sql
--

BEGIN;

CREATE TEMP TABLE test_result (
    id     SERIAL,
    rule   TEXT,
    test   TEXT,
    result TEXT,
    detail TEXT
);

-- Runs a statement that must be rejected by the database
CREATE FUNCTION pg_temp.expect_error(p_rule TEXT, p_test TEXT, p_sql TEXT) RETURNS VOID AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
    EXCEPTION WHEN OTHERS THEN
        INSERT INTO test_result (rule, test, result, detail) VALUES (p_rule, p_test, 'PASS', SQLERRM);
        RETURN;
    END;
    INSERT INTO test_result (rule, test, result, detail) VALUES (p_rule, p_test, 'FAIL', 'statement was accepted');
END;
$$ LANGUAGE plpgsql;

-- Runs a statement that must be accepted, then checks a boolean condition
CREATE FUNCTION pg_temp.expect_ok(p_rule TEXT, p_test TEXT, p_sql TEXT, p_check TEXT DEFAULT 'SELECT TRUE')
RETURNS VOID AS $$
DECLARE
    v_ok BOOLEAN;
BEGIN
    BEGIN
        EXECUTE p_sql;
        EXECUTE p_check INTO v_ok;
    EXCEPTION WHEN OTHERS THEN
        INSERT INTO test_result (rule, test, result, detail) VALUES (p_rule, p_test, 'FAIL', SQLERRM);
        RETURN;
    END;
    INSERT INTO test_result (rule, test, result, detail)
    VALUES (p_rule, p_test, CASE WHEN v_ok THEN 'PASS' ELSE 'FAIL' END, CASE WHEN v_ok THEN 'ok' ELSE 'check failed' END);
END;
$$ LANGUAGE plpgsql;

-- Test fixtures: a small CS101 section in Spring 2026 and an ECON pair for prerequisites
INSERT INTO CourseOffering (CourseID, TermID, InstructorID, SectionNumber, MaxEnrollment)
VALUES (1, 4, 1, 'T1', 2);                                                         -- CS101 Spring 2026, 2 seats
INSERT INTO CourseOffering (CourseID, TermID, InstructorID, SectionNumber, MaxEnrollment)
VALUES ((SELECT CourseID FROM Course WHERE CourseCode = 'ECON101'), 3, 2, 'T1', 30); -- ECON101 Fall 2025
INSERT INTO CourseOffering (CourseID, TermID, InstructorID, SectionNumber, MaxEnrollment)
VALUES ((SELECT CourseID FROM Course WHERE CourseCode = 'ECON102'), 4, 2, 'T1', 30); -- ECON102 Spring 2026

CREATE TEMP TABLE fx AS
SELECT
    (SELECT OfferingID FROM CourseOffering WHERE CourseID = 1 AND TermID = 4 AND SectionNumber = 'T1') AS cs_small,
    (SELECT co.OfferingID FROM CourseOffering co JOIN Course c USING (CourseID) WHERE c.CourseCode = 'ECON101' AND co.SectionNumber = 'T1') AS econ101,
    (SELECT co.OfferingID FROM CourseOffering co JOIN Course c USING (CourseID) WHERE c.CourseCode = 'ECON102' AND co.SectionNumber = 'T1') AS econ102;

-- Builds a statement with the fixture IDs substituted in
CREATE FUNCTION pg_temp.q(p_sql TEXT) RETURNS TEXT AS $$
    SELECT replace(replace(replace(p_sql,
        ':cs_small', cs_small::TEXT), ':econ101', econ101::TEXT), ':econ102', econ102::TEXT)
    FROM fx;
$$ LANGUAGE sql;

DO $tests$
BEGIN
-- BR-1 Enrollment capacity ------------------------------------------------
PERFORM pg_temp.expect_ok('BR-1', 'Enroll up to capacity',
    pg_temp.q('INSERT INTO Enrollment (StudentID, OfferingID) VALUES (11, :cs_small), (12, :cs_small)'),
    pg_temp.q('SELECT CurrentEnrollment = 2 FROM CourseOffering WHERE OfferingID = :cs_small'));
PERFORM pg_temp.expect_error('BR-1', 'Reject enrollment into a full section',
    pg_temp.q('INSERT INTO Enrollment (StudentID, OfferingID) VALUES (13, :cs_small)'));
PERFORM pg_temp.expect_ok('BR-1', 'Admin override allows over-enrollment',
    pg_temp.q('SET LOCAL lms.admin_override = ''on''; INSERT INTO Enrollment (StudentID, OfferingID) VALUES (13, :cs_small); SET LOCAL lms.admin_override = ''off'''),
    pg_temp.q('SELECT CurrentEnrollment = 3 FROM CourseOffering WHERE OfferingID = :cs_small'));
PERFORM pg_temp.expect_ok('BR-1', 'Dropping frees the seat (count updates on status change)',
    pg_temp.q('UPDATE Enrollment SET Status = ''Dropped'' WHERE StudentID = 13 AND OfferingID = :cs_small'),
    pg_temp.q('SELECT CurrentEnrollment = 2 FROM CourseOffering WHERE OfferingID = :cs_small'));

-- BR-2 Prerequisites ------------------------------------------------------
PERFORM pg_temp.expect_error('BR-2', 'Reject ECON102 without a passing ECON101 grade',
    pg_temp.q('INSERT INTO Enrollment (StudentID, OfferingID) VALUES (14, :econ102)'));
PERFORM pg_temp.expect_ok('BR-2', 'Allow ECON102 after passing ECON101 (grade D or better)',
    pg_temp.q('INSERT INTO Enrollment (StudentID, OfferingID) VALUES (15, :econ101);
               INSERT INTO Grade (EnrollmentID, NumericGrade, LetterGrade)
                   SELECT EnrollmentID, 65, ''D'' FROM Enrollment WHERE StudentID = 15 AND OfferingID = :econ101;
               INSERT INTO Enrollment (StudentID, OfferingID) VALUES (15, :econ102)'));
PERFORM pg_temp.expect_error('BR-2', 'Reject ECON102 when the ECON101 grade is F',
    pg_temp.q('INSERT INTO Enrollment (StudentID, OfferingID) VALUES (16, :econ101);
               INSERT INTO Grade (EnrollmentID, NumericGrade, LetterGrade)
                   SELECT EnrollmentID, 40, ''F'' FROM Enrollment WHERE StudentID = 16 AND OfferingID = :econ101;
               INSERT INTO Enrollment (StudentID, OfferingID) VALUES (16, :econ102)'));
PERFORM pg_temp.expect_ok('BR-2', 'Admin override skips the prerequisite check',
    pg_temp.q('SET LOCAL lms.admin_override = ''on''; INSERT INTO Enrollment (StudentID, OfferingID) VALUES (14, :econ102); SET LOCAL lms.admin_override = ''off'''));
PERFORM pg_temp.expect_error('BR-2', 'Reject a circular prerequisite (ECON101 requiring ECON102)',
    'INSERT INTO CoursePrerequisite (CourseID, PrereqCourseID)
     SELECT a.CourseID, b.CourseID FROM Course a, Course b WHERE a.CourseCode = ''ECON101'' AND b.CourseCode = ''ECON102''');
PERFORM pg_temp.expect_error('BR-2', 'Reject a course as its own prerequisite',
    'INSERT INTO CoursePrerequisite (CourseID, PrereqCourseID) VALUES (1, 1)');

-- BR-3 Once per course per term ---------------------------------------------
PERFORM pg_temp.expect_error('BR-3', 'Reject the same section twice',
    'INSERT INTO Enrollment (StudentID, OfferingID) VALUES (6, 1)');
PERFORM pg_temp.expect_error('BR-3', 'Reject a second section of the same course in the same term',
    pg_temp.q('INSERT INTO CourseOffering (CourseID, TermID, InstructorID, SectionNumber, MaxEnrollment) VALUES (1, 4, 2, ''T2'', 10);
               INSERT INTO Enrollment (StudentID, OfferingID) VALUES (11, currval(''courseoffering_offeringid_seq'')::INT)'));
PERFORM pg_temp.expect_ok('BR-3', 'Allow the same course in a different term',
    'INSERT INTO Enrollment (StudentID, OfferingID) VALUES (6, 4)');

-- BR-4 Instructor in charge -------------------------------------------------
PERFORM pg_temp.expect_error('BR-4', 'Reject an offering without an instructor',
    'INSERT INTO CourseOffering (CourseID, TermID, SectionNumber, MaxEnrollment) VALUES (2, 5, ''Z'', 10)');
PERFORM pg_temp.expect_error('BR-4', 'Reject a student as the instructor in charge',
    'INSERT INTO CourseOffering (CourseID, TermID, InstructorID, SectionNumber, MaxEnrollment) VALUES (2, 5, 6, ''Z'', 10)');
PERFORM pg_temp.expect_error('BR-4', 'Reject enrollment into an inactive course',
    pg_temp.q('UPDATE Course SET IsActive = FALSE WHERE CourseCode = ''ECON101'';
               INSERT INTO Enrollment (StudentID, OfferingID) VALUES (20, :econ101)'));

-- BR-5 Deadlines and lateness ----------------------------------------------
PERFORM pg_temp.expect_ok('BR-5', 'Late flag is computed from timestamps, not trusted from input',
    'INSERT INTO Submission (AssignmentID, StudentID, SubmissionDate, IsLate) VALUES (1, 9, ''2024-09-12 08:00'', FALSE)',
    'SELECT IsLate FROM Submission WHERE AssignmentID = 1 AND StudentID = 9');
PERFORM pg_temp.expect_ok('BR-5', 'Delay period is logged in v_LateSubmission',
    'SELECT 1',
    'SELECT DaysLate = 3 FROM v_LateSubmission WHERE AssignmentID = 1 AND StudentID = 9');
PERFORM pg_temp.expect_error('BR-5', 'Reject late work when AllowLateSubmission is FALSE',
    'UPDATE Assignment SET AllowLateSubmission = FALSE WHERE AssignmentID = 1;
     INSERT INTO Submission (AssignmentID, StudentID, SubmissionDate) VALUES (1, 10, ''2024-09-15'')');

-- BR-6 Value ranges --------------------------------------------------------
PERFORM pg_temp.expect_error('BR-6', 'Reject a score above the assignment maximum',
    'UPDATE Submission SET Score = 999 WHERE SubmissionID = 1');
PERFORM pg_temp.expect_error('BR-6', 'Reject a negative score',
    'UPDATE Submission SET Score = -1 WHERE SubmissionID = 1');
PERFORM pg_temp.expect_error('BR-6', 'Reject a quiz score above the quiz maximum',
    'UPDATE QuizAttempt SET Score = 51 WHERE AttemptID = 1');
PERFORM pg_temp.expect_error('BR-6', 'Reject a letter grade outside the scale',
    'UPDATE Grade SET LetterGrade = ''ZZ'' WHERE GradeID = 1');
PERFORM pg_temp.expect_error('BR-6', 'Reject a numeric grade above 100',
    'UPDATE Grade SET NumericGrade = 101 WHERE GradeID = 1');

-- BR-7 Submission versioning -----------------------------------------------
PERFORM pg_temp.expect_ok('BR-7', 'Resubmissions are kept and numbered automatically',
    'INSERT INTO Submission (AssignmentID, StudentID, SubmissionDate, VersionNumber) VALUES (4, 9, ''2025-10-20 08:00'', 1)',
    'SELECT MAX(VersionNumber) = 2 AND COUNT(*) = 2 FROM Submission WHERE AssignmentID = 4 AND StudentID = 9');
PERFORM pg_temp.expect_ok('BR-7', 'Official submission is the last one on or before the deadline',
    'SELECT 1',
    'SELECT VersionNumber = 1 FROM v_OfficialSubmission WHERE AssignmentID = 2 AND StudentID = 8');
PERFORM pg_temp.expect_error('BR-7', 'Reject a submission from a student not enrolled in the offering',
    'INSERT INTO Submission (AssignmentID, StudentID) VALUES (1, 20)');

-- BR-8 Weights -------------------------------------------------------------
PERFORM pg_temp.expect_error('BR-8', 'Reject an assignment that pushes total weight over 100%',
    'INSERT INTO Assignment (OfferingID, Title, MaxPoints, DueDate, WeightPercentage) VALUES (3, ''Too heavy'', 10, ''2025-11-01'', 41)');
PERFORM pg_temp.expect_error('BR-8', 'Reject a quiz that pushes total weight over 100%',
    'INSERT INTO Quiz (OfferingID, Title, MaxPoints, DueDate, WeightPercentage) VALUES (1, ''Too heavy'', 10, ''2024-11-01'', 51)');
PERFORM pg_temp.expect_ok('BR-8', 'Allow weights that total exactly 100%',
    'INSERT INTO Assignment (OfferingID, Title, MaxPoints, DueDate, WeightPercentage) VALUES (3, ''Final Exam'', 100, ''2025-12-10'', 40)');
PERFORM pg_temp.expect_ok('BR-8', 'Weighted final grade is computed from graded work',
    'SELECT 1',
    'SELECT fn_CalculateFinalGrade(1) BETWEEN 0 AND 100');

-- BR-9 Roles ---------------------------------------------------------------
PERFORM pg_temp.expect_error('BR-9', 'Reject an instructor enrolling as a student',
    pg_temp.q('INSERT INTO Enrollment (StudentID, OfferingID) VALUES (1, :econ101)'));
PERFORM pg_temp.expect_ok('BR-9', 'A student can also hold the TA role',
    'SELECT 1',
    'SELECT fn_HasRole(6, ''Student'') AND fn_HasRole(6, ''TA'')');
PERFORM pg_temp.expect_error('BR-9', 'Reject a TA assignment for a user without the TA role',
    'INSERT INTO OfferingStaff (OfferingID, UserID, StaffRole) VALUES (1, 7, ''TA'')');
PERFORM pg_temp.expect_error('BR-9', 'Reject grading by someone outside the teaching staff',
    'UPDATE Submission SET GradedByID = 5 WHERE SubmissionID = 1');
PERFORM pg_temp.expect_ok('BR-9', 'A listed TA can grade',
    'UPDATE Submission SET GradedByID = 6 WHERE AssignmentID = 3 AND StudentID = 11');

-- BR-10 One term per offering ------------------------------------------------
PERFORM pg_temp.expect_error('BR-10', 'Reject an offering without a term',
    'INSERT INTO CourseOffering (CourseID, InstructorID, SectionNumber, MaxEnrollment) VALUES (2, 1, ''Z'', 10)');
PERFORM pg_temp.expect_error('BR-10', 'Reject a duplicate section in the same term',
    'INSERT INTO CourseOffering (CourseID, TermID, InstructorID, SectionNumber, MaxEnrollment) VALUES (1, 1, 1, ''001'', 10)');

-- BR-11 Assessment ownership -----------------------------------------------
PERFORM pg_temp.expect_ok('BR-11', 'Deleting an offering deletes its assessments and content',
    'DELETE FROM CourseOffering WHERE OfferingID = 18',
    'SELECT NOT EXISTS (SELECT 1 FROM Assignment WHERE AssignmentID = 20)');
PERFORM pg_temp.expect_error('BR-11', 'Offerings with enrollment history cannot be deleted',
    'DELETE FROM CourseOffering WHERE OfferingID = 1');

-- BR-12 Enrollment status transitions --------------------------------------
PERFORM pg_temp.expect_ok('BR-12', 'Pending -> Enrolled is allowed',
    pg_temp.q('INSERT INTO Enrollment (StudentID, OfferingID, Status) VALUES (17, :econ101, ''Pending'');
               UPDATE Enrollment SET Status = ''Enrolled'' WHERE StudentID = 17 AND OfferingID = :econ101'));
PERFORM pg_temp.expect_ok('BR-12', 'Enrolled -> Withdrawn sets DropDate',
    pg_temp.q('UPDATE Enrollment SET Status = ''Withdrawn'' WHERE StudentID = 17 AND OfferingID = :econ101'),
    pg_temp.q('SELECT DropDate IS NOT NULL FROM Enrollment WHERE StudentID = 17 AND OfferingID = :econ101'));
PERFORM pg_temp.expect_error('BR-12', 'Withdrawn -> Enrolled is rejected',
    pg_temp.q('UPDATE Enrollment SET Status = ''Enrolled'' WHERE StudentID = 17 AND OfferingID = :econ101'));
PERFORM pg_temp.expect_error('BR-12', 'Pending -> Completed is rejected',
    pg_temp.q('INSERT INTO Enrollment (StudentID, OfferingID, Status) VALUES (18, :econ101, ''Pending'');
               UPDATE Enrollment SET Status = ''Completed'' WHERE StudentID = 18 AND OfferingID = :econ101'));
PERFORM pg_temp.expect_error('BR-12', 'New enrollments cannot start as Completed',
    pg_temp.q('INSERT INTO Enrollment (StudentID, OfferingID, Status) VALUES (19, :econ101, ''Completed'')'));

-- UR-5 Quiz questions and auto-scoring --------------------------------------
PERFORM pg_temp.expect_ok('UR-5', 'Objective quiz is scored automatically on completion',
    'INSERT INTO QuizAttempt (QuizID, StudentID, AttemptNumber, StartTime, IsCompleted, ResponsesJSON)
     SELECT 3, 6, 1, ''2024-10-19 10:00'', TRUE,
            json_object_agg(QuestionID, CASE WHEN SequenceNumber = 3 THEN ''4'' ELSE CorrectAnswer END)
     FROM QuizQuestion WHERE QuizID = 3',
    'SELECT Score = 40 AND SubmitTime IS NOT NULL FROM QuizAttempt WHERE QuizID = 3 AND StudentID = 6');
PERFORM pg_temp.expect_ok('UR-5', 'Quiz with an essay question is left for manual grading',
    'INSERT INTO QuizAttempt (QuizID, StudentID, AttemptNumber, StartTime, IsCompleted, ResponsesJSON)
     VALUES (5, 16, 1, ''2024-10-14 10:00'', TRUE, ''{}'')',
    'SELECT Score IS NULL FROM QuizAttempt WHERE QuizID = 5 AND StudentID = 16');
PERFORM pg_temp.expect_error('UR-5', 'Reject an attempt beyond NumberOfAttempts',
    'INSERT INTO QuizAttempt (QuizID, StudentID, AttemptNumber, StartTime) VALUES (1, 6, 2, now())');
PERFORM pg_temp.expect_error('UR-5', 'Reject question points above the quiz maximum',
    'INSERT INTO QuizQuestion (QuizID, QuestionText, QuestionType, CorrectAnswer, Points, SequenceNumber) VALUES (3, ''Extra'', ''TrueFalse'', ''True'', 5, 6)');
PERFORM pg_temp.expect_error('UR-5', 'Reject an objective question without an answer key',
    'INSERT INTO QuizQuestion (QuizID, QuestionText, QuestionType, Points, SequenceNumber) VALUES (1, ''No key'', ''MultipleChoice'', 5, 1)');

-- UR-9 Multiple instructors and TAs ----------------------------------------
PERFORM pg_temp.expect_ok('UR-9', 'An offering can have a co-instructor and a TA',
    'SELECT 1',
    'SELECT fn_IsOfferingStaff(3, 3) AND fn_IsOfferingStaff(6, 2)');
END
$tests$;

-- Report -------------------------------------------------------------------
SELECT rule, test, result, detail FROM test_result ORDER BY id;
SELECT COUNT(*) FILTER (WHERE result = 'PASS') AS passed,
       COUNT(*) FILTER (WHERE result = 'FAIL') AS failed
FROM test_result;

ROLLBACK;
