--
-- Data Retrieval and Simple Reports (Final Report, Section 2.2)
-- Each query uses scalar functions, aggregate functions, and joins or subqueries.
-- Run after setup.sql (Query 5 relies on add_ungraded.sql).
--

-- Query 1: Calculate Average Assignment Grades
-- What is the average grade for each assignment in a specific course offering (CS101, Fall 2025)?
-- Helps instructors understand overall student performance on different assignments.
-- Features: AVG(), MAX(), MIN(), COUNT(), ROUND(); JOIN; WHERE on OfferingID; GROUP BY with ORDER BY.
-- Uses each student's official submission (BR-7), so resubmissions are not double-counted.
SELECT
    a.Title AS AssignmentTitle,
    a.MaxPoints,
    COUNT(s.Score) AS GradedSubmissions,
    ROUND(AVG(s.Score), 2) AS AverageScore,
    MAX(s.Score) AS HighestScore,
    MIN(s.Score) AS LowestScore,
    ROUND(AVG(s.Score) / a.MaxPoints * 100, 1) AS AveragePercent
FROM
    v_OfficialSubmission s
JOIN
    Assignment a ON s.AssignmentID = a.AssignmentID
WHERE
    a.OfferingID = 3 -- CS101, Fall 2025
    AND s.Score IS NOT NULL
GROUP BY
    a.AssignmentID, a.Title, a.MaxPoints
ORDER BY
    AverageScore DESC;

-- Query 2: Find Students with Late Submissions
-- Which students have submitted one or more assignments late, and by how much?
-- Useful for identifying students struggling with deadlines, enabling early intervention.
-- Features: date subtraction for days late, CEIL()/EXTRACT(); 5-table JOIN; WHERE s.IsLate = TRUE.
SELECT
    u.FirstName,
    u.LastName,
    c.CourseCode,
    c.CourseName,
    a.Title AS AssignmentTitle,
    a.DueDate,
    s.SubmissionDate,
    CEIL(EXTRACT(EPOCH FROM (s.SubmissionDate - a.DueDate)) / 86400)::INTEGER AS DaysLate
FROM
    "User" u
JOIN
    Submission s ON u.UserID = s.StudentID
JOIN
    Assignment a ON s.AssignmentID = a.AssignmentID
JOIN
    CourseOffering co ON a.OfferingID = co.OfferingID
JOIN
    Course c ON co.CourseID = c.CourseID
WHERE
    s.IsLate = TRUE
ORDER BY
    u.LastName, u.FirstName, c.CourseName;

-- Query 3: Instructor Teaching Load Analysis
-- What is the teaching load for a specific instructor (Michael Johnson) in the Fall 2025 term,
-- showing the number of students enrolled in each course section?
-- Features: COUNT(), ROUND(), ::DECIMAL cast; LEFT JOIN to keep empty sections; AND conditions;
-- calculated fill-rate column. Dropped/withdrawn students do not count toward the load.
SELECT
    c.CourseName,
    c.CourseCode,
    co.SectionNumber,
    t.TermName,
    COUNT(e.StudentID) AS NumberOfStudents,
    co.MaxEnrollment,
    ROUND((COUNT(e.StudentID)::DECIMAL / co.MaxEnrollment) * 100, 1) AS FillRatePercent
FROM
    Course c
JOIN
    CourseOffering co ON c.CourseID = co.CourseID
JOIN
    Term t ON co.TermID = t.TermID
LEFT JOIN
    Enrollment e ON co.OfferingID = e.OfferingID
    AND e.Status IN ('Pending', 'Enrolled', 'Completed')
WHERE
    co.InstructorID = 1 -- Michael Johnson
    AND t.TermName = 'Fall 2025'
GROUP BY
    c.CourseName, c.CourseCode, co.SectionNumber, t.TermName, co.MaxEnrollment
ORDER BY
    c.CourseName;

-- Query 4: Top 5 Performing Students in a Course
-- Who are the top 5 students with the highest average score in a specific course (CS101, Fall 2024)?
-- Helps identify high-performing students for recognition or peer mentoring.
-- Scores are compared as percentages of MaxPoints so assignments of different sizes are comparable.
-- Features: AVG(), COUNT(), SUM(), ROUND(); HAVING; LIMIT; JOINs of User, Submission, Assignment.
SELECT
    u.FirstName,
    u.LastName,
    COUNT(s.SubmissionID) AS GradedAssignments,
    SUM(s.Score) AS TotalPoints,
    SUM(a.MaxPoints) AS PossiblePoints,
    ROUND(AVG(s.Score / a.MaxPoints * 100), 1) AS AveragePercent
FROM
    "User" u
JOIN
    v_OfficialSubmission s ON u.UserID = s.StudentID
JOIN
    Assignment a ON s.AssignmentID = a.AssignmentID
WHERE
    a.OfferingID = 1 -- CS101, Fall 2024
    AND s.Score IS NOT NULL
GROUP BY
    u.UserID, u.FirstName, u.LastName
HAVING
    COUNT(s.SubmissionID) >= 1
ORDER BY
    AveragePercent DESC, TotalPoints DESC
LIMIT 5;

-- Query 5: Ungraded Submissions Report (Instructor To-Do List)
-- Which submitted assignments across all courses are currently ungraded?
-- Features: CURRENT_DATE, ::DATE cast, date arithmetic; CASE for late display;
-- 5-table JOIN; WHERE s.Score IS NULL; multiple ORDER BY keys (oldest first).
SELECT
    c.CourseCode,
    c.CourseName,
    a.Title AS AssignmentTitle,
    u.FirstName AS StudentFirstName,
    u.LastName AS StudentLastName,
    s.SubmissionDate,
    CASE WHEN s.IsLate THEN 'Late' ELSE 'On time' END AS SubmissionStatus,
    CURRENT_DATE - s.SubmissionDate::DATE AS DaysWaiting
FROM
    Submission s
JOIN
    Assignment a ON s.AssignmentID = a.AssignmentID
JOIN
    CourseOffering co ON a.OfferingID = co.OfferingID
JOIN
    Course c ON co.CourseID = c.CourseID
JOIN
    "User" u ON s.StudentID = u.UserID
WHERE
    s.Score IS NULL
ORDER BY
    s.SubmissionDate ASC, c.CourseName, a.Title;
