--
-- Database Views
-- Simplifies complex queries for application use
--

-- 1. Student Transcript View
-- Shows a student's history of courses, terms, and final grades
CREATE OR REPLACE VIEW v_StudentTranscript AS
SELECT
    u.UserID AS StudentID,
    u.FirstName,
    u.LastName,
    c.CourseCode,
    c.CourseName,
    t.TermName,
    g.NumericGrade,
    g.LetterGrade,
    c.CreditHours
FROM
    "User" u
JOIN Enrollment e ON u.UserID = e.StudentID
JOIN CourseOffering co ON e.OfferingID = co.OfferingID
JOIN Course c ON co.CourseID = c.CourseID
JOIN Term t ON co.TermID = t.TermID
LEFT JOIN Grade g ON e.EnrollmentID = g.EnrollmentID
WHERE
    fn_HasRole(u.UserID, 'Student');

-- 2. Course Performance View
-- Aggregates assignment scores to show average performance per course offering
CREATE OR REPLACE VIEW v_CoursePerformance AS
SELECT
    c.CourseCode,
    c.CourseName,
    t.TermName,
    co.SectionNumber,
    u.LastName AS InstructorName,
    COUNT(DISTINCT e.StudentID) AS EnrolledStudents,
    AVG(s.Score) AS AverageAssignmentScore
FROM
    CourseOffering co
JOIN Course c ON co.CourseID = c.CourseID
JOIN Term t ON co.TermID = t.TermID
JOIN "User" u ON co.InstructorID = u.UserID
LEFT JOIN Enrollment e ON co.OfferingID = e.OfferingID
LEFT JOIN Assignment a ON co.OfferingID = a.OfferingID
LEFT JOIN Submission s ON a.AssignmentID = s.AssignmentID
GROUP BY
    c.CourseCode, c.CourseName, t.TermName, co.SectionNumber, u.LastName;

-- 3. Instructor Load View
-- Shows how many courses and students each instructor is managing in active terms
CREATE OR REPLACE VIEW v_InstructorLoad AS
SELECT
    u.UserID AS InstructorID,
    u.FirstName,
    u.LastName,
    t.TermName,
    COUNT(DISTINCT co.OfferingID) AS CoursesTaught,
    SUM(co.CurrentEnrollment) AS TotalStudents
FROM
    "User" u
JOIN CourseOffering co ON u.UserID = co.InstructorID
JOIN Term t ON co.TermID = t.TermID
WHERE
    u.Role = 'Instructor'
    AND t.IsActive = TRUE
GROUP BY
    u.UserID, u.FirstName, u.LastName, t.TermName;

-- 4. Official Submission View (BR-7)
-- Every version is kept; the official one is the last submission on or before the deadline.
-- If a student only submitted late, the latest late submission is used.
CREATE OR REPLACE VIEW v_OfficialSubmission AS
SELECT DISTINCT ON (s.AssignmentID, s.StudentID)
    s.SubmissionID,
    s.AssignmentID,
    s.StudentID,
    s.VersionNumber,
    s.SubmissionDate,
    s.IsLate,
    s.Score,
    s.GradedDate,
    s.GradedByID
FROM Submission s
JOIN Assignment a ON a.AssignmentID = s.AssignmentID
ORDER BY
    s.AssignmentID,
    s.StudentID,
    (s.SubmissionDate <= a.DueDate) DESC,
    s.SubmissionDate DESC,
    s.VersionNumber DESC;

-- 5. Late Submission Log (BR-5, UR-11)
-- Records how late each late submission was.
CREATE OR REPLACE VIEW v_LateSubmission AS
SELECT
    s.SubmissionID,
    s.StudentID,
    s.AssignmentID,
    a.Title AS AssignmentTitle,
    a.DueDate,
    s.SubmissionDate,
    s.SubmissionDate - a.DueDate AS DelayPeriod,
    CEIL(EXTRACT(EPOCH FROM (s.SubmissionDate - a.DueDate)) / 86400)::INTEGER AS DaysLate
FROM Submission s
JOIN Assignment a ON a.AssignmentID = s.AssignmentID
WHERE s.IsLate;

-- 6. Calculated Grade View (UR-6, BR-8)
-- Weighted course grade computed from graded assessments, next to the recorded final grade.
CREATE OR REPLACE VIEW v_CalculatedGrade AS
SELECT
    e.EnrollmentID,
    e.StudentID,
    e.OfferingID,
    e.Status,
    fn_CalculateFinalGrade(e.EnrollmentID) AS CalculatedNumericGrade,
    fn_LetterGrade(fn_CalculateFinalGrade(e.EnrollmentID)) AS CalculatedLetterGrade,
    g.NumericGrade AS RecordedNumericGrade,
    g.LetterGrade AS RecordedLetterGrade
FROM Enrollment e
LEFT JOIN Grade g ON g.EnrollmentID = e.EnrollmentID;
