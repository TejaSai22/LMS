--
-- Helper Functions
-- Shared logic used by triggers, views, and reports
--

-- 1. Role check (BR-9)
-- A user holds a role if it is their primary role ("User".Role) or an additional role in UserRole.
CREATE OR REPLACE FUNCTION fn_HasRole(p_user_id INTEGER, p_role user_role)
RETURNS BOOLEAN AS $$
    SELECT EXISTS (SELECT 1 FROM "User" WHERE UserID = p_user_id AND Role = p_role)
        OR EXISTS (SELECT 1 FROM UserRole WHERE UserID = p_user_id AND Role = p_role);
$$ LANGUAGE sql STABLE;

-- 2. Teaching staff check (UR-9)
-- True if the user is the primary instructor or a listed instructor/TA of the offering.
CREATE OR REPLACE FUNCTION fn_IsOfferingStaff(p_user_id INTEGER, p_offering_id INTEGER)
RETURNS BOOLEAN AS $$
    SELECT EXISTS (SELECT 1 FROM CourseOffering WHERE OfferingID = p_offering_id AND InstructorID = p_user_id)
        OR EXISTS (SELECT 1 FROM OfferingStaff WHERE OfferingID = p_offering_id AND UserID = p_user_id);
$$ LANGUAGE sql STABLE;

-- 3. Administrative override (BR-1, BR-2)
-- An administrator can bypass capacity and prerequisite checks for one transaction with:
--     BEGIN;
--     SET LOCAL lms.admin_override = 'on';
--     INSERT INTO Enrollment ...;
--     COMMIT;
CREATE OR REPLACE FUNCTION fn_AdminOverride()
RETURNS BOOLEAN AS $$
    SELECT COALESCE(current_setting('lms.admin_override', TRUE), '') IN ('on', 'true');
$$ LANGUAGE sql STABLE;

-- 4. Numeric -> letter grade on the institutional scale (BR-6)
CREATE OR REPLACE FUNCTION fn_LetterGrade(p_numeric DECIMAL)
RETURNS VARCHAR(5) AS $$
    SELECT CASE
        WHEN p_numeric IS NULL THEN NULL
        WHEN p_numeric >= 93 THEN 'A'
        WHEN p_numeric >= 90 THEN 'A-'
        WHEN p_numeric >= 87 THEN 'B+'
        WHEN p_numeric >= 83 THEN 'B'
        WHEN p_numeric >= 80 THEN 'B-'
        WHEN p_numeric >= 77 THEN 'C+'
        WHEN p_numeric >= 70 THEN 'C'
        WHEN p_numeric >= 60 THEN 'D'
        ELSE 'F'
    END;
$$ LANGUAGE sql IMMUTABLE;

-- 5. Weighted final grade for an enrollment (UR-6, BR-7, BR-8)
-- Uses only graded assessments in the offering:
--   * assignments: the official submission (BR-7: last submission on or before the deadline,
--     otherwise the latest late submission)
--   * quizzes: the best completed attempt
-- Each item contributes (Score / MaxPoints) * WeightPercentage; the result is normalised by the
-- total weight of the graded items so it is always on a 0-100 scale.
CREATE OR REPLACE FUNCTION fn_CalculateFinalGrade(p_enrollment_id INTEGER)
RETURNS DECIMAL(5,2) AS $$
DECLARE
    v_student  INTEGER;
    v_offering INTEGER;
    v_result   DECIMAL(5,2);
BEGIN
    SELECT StudentID, OfferingID INTO v_student, v_offering
    FROM Enrollment WHERE EnrollmentID = p_enrollment_id;

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    WITH graded_items AS (
        SELECT os.Score / a.MaxPoints AS Ratio, a.WeightPercentage AS Weight
        FROM v_OfficialSubmission os
        JOIN Assignment a ON a.AssignmentID = os.AssignmentID
        WHERE os.StudentID = v_student
          AND a.OfferingID = v_offering
          AND os.Score IS NOT NULL
        UNION ALL
        SELECT MAX(qa.Score) / q.MaxPoints, q.WeightPercentage
        FROM QuizAttempt qa
        JOIN Quiz q ON q.QuizID = qa.QuizID
        WHERE qa.StudentID = v_student
          AND q.OfferingID = v_offering
          AND qa.IsCompleted
          AND qa.Score IS NOT NULL
        GROUP BY q.QuizID, q.MaxPoints, q.WeightPercentage
    )
    SELECT ROUND(SUM(Ratio * Weight) / NULLIF(SUM(Weight), 0) * 100, 2)
    INTO v_result
    FROM graded_items;

    RETURN v_result;
END;
$$ LANGUAGE plpgsql STABLE;
