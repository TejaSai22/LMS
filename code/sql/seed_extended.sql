--
-- Extended Seed Data
-- Populates Quiz, QuizAttempt, Module, Material, and Grade tables
-- Assumes seed_final.sql has already been run
--

-- 1. Insert Modules (Organizing content for CourseOfferings)
-- For CS101 (Offering 1)
INSERT INTO
    Module (
        OfferingID,
        ModuleName,
        Description,
        SequenceNumber,
        StartDate
    )
VALUES (
        1,
        'Module 1: Introduction to Programming',
        'Basic concepts and setup',
        1,
        '2024-08-26'
    ),
    (
        1,
        'Module 2: Variables and Data Types',
        'Understanding storage and types',
        2,
        '2024-09-02'
    ),
    (
        1,
        'Module 3: Control Flow',
        'If statements and loops',
        3,
        '2024-09-16'
    );

-- For MATH203 (Offering 5)
INSERT INTO
    Module (
        OfferingID,
        ModuleName,
        Description,
        SequenceNumber,
        StartDate
    )
VALUES (
        5,
        'Module 1: Vectors',
        'Introduction to vectors in 3D',
        1,
        '2024-08-26'
    ),
    (
        5,
        'Module 2: Partial Derivatives',
        'Calculus of multiple variables',
        2,
        '2024-09-15'
    );

-- 2. Insert Materials (Content for Modules)
-- CS101 Materials
INSERT INTO
    Material (
        ModuleID,
        Title,
        ContentType,
        FileURL,
        SequenceNumber
    )
VALUES (
        1,
        'Syllabus',
        'PDF',
        '/content/cs101/syllabus.pdf',
        1
    ),
    (
        1,
        'Lecture 1 Slides',
        'Document',
        '/content/cs101/lecture1.pptx',
        2
    ),
    (
        1,
        'Setup Guide',
        'Link',
        'https://docs.python.org/3/tutorial/',
        3
    ),
    (
        2,
        'Lecture 2 Slides',
        'Document',
        '/content/cs101/lecture2.pptx',
        1
    ),
    (
        2,
        'Variable Cheatsheet',
        'Image',
        '/content/cs101/variables.png',
        2
    );

-- MATH203 Materials
INSERT INTO
    Material (
        ModuleID,
        Title,
        ContentType,
        FileURL,
        SequenceNumber
    )
VALUES (
        4,
        'Vector Properties',
        'PDF',
        '/content/math203/vectors.pdf',
        1
    ),
    (
        4,
        '3D Graphing Tool',
        'Link',
        'https://www.geogebra.org/3d',
        2
    );

-- 3. Insert Quizzes
-- CS101 Quiz
INSERT INTO
    Quiz (
        OfferingID,
        Title,
        Description,
        MaxPoints,
        DueDate,
        TimeLimit,
        WeightPercentage
    )
VALUES (
        1,
        'CS101 Quiz 1',
        'Basics of Python',
        50,
        '2024-09-20 23:59:59',
        60,
        10.00
    ),
    (
        1,
        'CS101 Quiz 2',
        'Control Flow',
        50,
        '2024-10-05 23:59:59',
        45,
        10.00
    ),
    (
        1,
        'CS101 Quiz 3',
        'Functions',
        50,
        '2024-10-20 23:59:59',
        45,
        10.00
    );

-- MATH203 Quiz
INSERT INTO
    Quiz (
        OfferingID,
        Title,
        Description,
        MaxPoints,
        DueDate,
        TimeLimit,
        WeightPercentage
    )
VALUES (
        5,
        'MATH203 Quiz 1',
        'Vector Operations',
        50,
        '2024-09-30 23:59:59',
        45,
        10.00
    ),
    (
        5,
        'MATH203 Quiz 2',
        '3D Geometry',
        50,
        '2024-10-15 23:59:59',
        60,
        10.00
    );

-- 4. Insert Quiz Attempts
-- Students 6, 7, 8 taking CS101 Quiz 1 (QuizID 1)
INSERT INTO
    QuizAttempt (
        QuizID,
        StudentID,
        AttemptNumber,
        StartTime,
        SubmitTime,
        Score,
        IsCompleted
    )
VALUES (
        1,
        6,
        1,
        '2024-09-19 10:00:00',
        '2024-09-19 10:45:00',
        48.50,
        TRUE
    ),
    (
        1,
        7,
        1,
        '2024-09-19 14:00:00',
        '2024-09-19 14:50:00',
        42.00,
        TRUE
    ),
    (
        1,
        8,
        1,
        '2024-09-20 20:00:00',
        '2024-09-20 20:55:00',
        35.00,
        TRUE
    );

-- Students 16, 17 taking MATH203 Quiz 1 (QuizID 4 - assuming auto-inc)
-- Note: QuizIDs will be 1, 2, 3 (CS101) and 4, 5 (MATH203) based on insertion order
INSERT INTO
    QuizAttempt (
        QuizID,
        StudentID,
        AttemptNumber,
        StartTime,
        SubmitTime,
        Score,
        IsCompleted
    )
VALUES (
        4,
        16,
        1,
        '2024-09-29 09:00:00',
        '2024-09-29 09:40:00',
        50.00,
        TRUE
    ),
    (
        4,
        17,
        1,
        '2024-09-30 11:00:00',
        '2024-09-30 11:42:00',
        45.00,
        TRUE
    ),
    (
        2,
        6,
        1,
        '2024-10-04 10:00:00',
        '2024-10-04 10:40:00',
        45.00,
        TRUE
    ),
    (
        2,
        7,
        1,
        '2024-10-04 14:00:00',
        '2024-10-04 14:45:00',
        48.00,
        TRUE
    );

-- 5. Insert Additional Courses (14 records, for a total of 20)
-- CourseIDs 7-20 follow insertion order.
INSERT INTO Course (CourseCode, CourseName, Description, CreditHours, Department) VALUES
('BIO101', 'General Biology', 'Introduction to biology.', 4.0, 'Biology'),
('CHEM101', 'General Chemistry', 'Introduction to chemistry.', 4.0, 'Chemistry'),
('PSY101', 'Intro to Psychology', 'Basics of psychology.', 3.0, 'Psychology'),
('SOC101', 'Intro to Sociology', 'Basics of sociology.', 3.0, 'Sociology'),
('ECON101', 'Microeconomics', 'Principles of microeconomics.', 3.0, 'Economics'),
('ECON102', 'Macroeconomics', 'Principles of macroeconomics.', 3.0, 'Economics'),
('POLS101', 'Intro to Political Science', 'Basics of politics.', 3.0, 'Political Science'),
('PHIL101', 'Intro to Philosophy', 'Basics of philosophy.', 3.0, 'Philosophy'),
('MUS101', 'Music Appreciation', 'History of music.', 3.0, 'Music'),
('THEA101', 'Intro to Theatre', 'Basics of theatre arts.', 3.0, 'Theatre'),
('ANTH101', 'Intro to Anthropology', 'Study of human societies.', 3.0, 'Anthropology'),
('GEOG101', 'Intro to Geography', 'Study of earth and people.', 3.0, 'Geography'),
('COMM101', 'Public Speaking', 'Effective communication.', 3.0, 'Communications'),
('BUS101', 'Intro to Business', 'Basics of business administration.', 3.0, 'Business');

-- 6. Insert Additional Course Offerings (2 records, for a total of 20)
INSERT INTO CourseOffering (CourseID, TermID, InstructorID, SectionNumber, MaxEnrollment) VALUES
((SELECT CourseID FROM Course WHERE CourseCode = 'BIO101'), 1, 1, '001', 50),
((SELECT CourseID FROM Course WHERE CourseCode = 'CHEM101'), 1, 2, '001', 50);

-- 7. Insert Course Prerequisites (5 records) (BR-2)
-- Course -> required prerequisite. Looked up by code so the IDs cannot drift.
INSERT INTO CoursePrerequisite (CourseID, PrereqCourseID)
SELECT c.CourseID, p.CourseID
FROM (VALUES
    ('ECON102', 'ECON101'),  -- Macroeconomics requires Microeconomics
    ('BUS101',  'ECON101'),  -- Intro to Business requires Microeconomics
    ('SOC101',  'PSY101'),   -- Intro to Sociology requires Intro to Psychology
    ('ANTH101', 'SOC101'),   -- Intro to Anthropology requires Intro to Sociology
    ('THEA101', 'COMM101')   -- Intro to Theatre requires Public Speaking
) AS pr(CourseCode, PrereqCode)
JOIN Course c ON c.CourseCode = pr.CourseCode
JOIN Course p ON p.CourseCode = pr.PrereqCode;

-- 8. Insert Final Grades (5 records) and mark those enrollments Completed (BR-6, BR-12)
-- Enrollments are looked up by (student, offering) rather than by guessed EnrollmentIDs.
INSERT INTO Grade (EnrollmentID, NumericGrade, LetterGrade, GradeDate, Comments)
SELECT e.EnrollmentID, g.NumericGrade, g.LetterGrade, g.GradeDate::TIMESTAMP, g.Comments
FROM (VALUES
    (6,  1, 94.50, 'A',  '2024-12-15 10:00:00', 'Excellent performance throughout the semester.'),
    (7,  1, 88.00, 'B+', '2024-12-15 10:05:00', 'Good work, but missed a few concepts in the final.'),
    (8,  1, 78.00, 'C+', '2024-12-15 10:10:00', 'Satisfactory work.'),
    (16, 5, 98.00, 'A',  '2024-12-16 09:00:00', 'Outstanding understanding of the material.'),
    (17, 5, 85.00, 'B',  '2024-12-16 09:05:00', 'Good effort.')
) AS g(StudentID, OfferingID, NumericGrade, LetterGrade, GradeDate, Comments)
JOIN Enrollment e ON e.StudentID = g.StudentID AND e.OfferingID = g.OfferingID;

UPDATE Enrollment e
SET Status = 'Completed'
FROM Grade g
WHERE g.EnrollmentID = e.EnrollmentID;

-- 9. Additional roles (BR-9): Sarah Davis (student, UserID 6) is also a teaching assistant
INSERT INTO UserRole (UserID, Role) VALUES
(6, 'TA');

-- 10. Teaching staff beyond the in-charge instructor (UR-9)
INSERT INTO OfferingStaff (OfferingID, UserID, StaffRole) VALUES
(3, 3, 'Instructor'),  -- Daniel Brown co-teaches CS101 Fall 2025 with Michael Johnson
(2, 6, 'TA');          -- Sarah Davis (A in CS101 Fall 2024) is a TA for CS101 Spring 2025

-- 11. Quiz Questions (UR-5)
-- CS101 Quiz 3 (QuizID 3): objective questions only, so attempts are scored automatically.
INSERT INTO QuizQuestion (QuizID, QuestionText, QuestionType, OptionsJSON, CorrectAnswer, Points, SequenceNumber) VALUES
(3, 'Which keyword defines a function in Python?', 'MultipleChoice', '["func", "def", "function", "lambda"]', 'def', 10, 1),
(3, 'A function without a return statement returns None.', 'TrueFalse', '["True", "False"]', 'True', 10, 2),
(3, 'What does len("abc") return?', 'MultipleChoice', '["2", "3", "4", "Error"]', '3', 10, 3),
(3, 'Default parameter values are evaluated once, when the function is defined.', 'TrueFalse', '["True", "False"]', 'True', 10, 4),
(3, 'Which call passes the argument by keyword?', 'MultipleChoice', '["f(1)", "f(x=1)", "f(*a)", "f[1]"]', 'f(x=1)', 10, 5),
-- MATH203 Quiz 2 (QuizID 5): includes an essay question, so attempts need manual grading.
(5, 'The cross product of two parallel vectors is the zero vector.', 'TrueFalse', '["True", "False"]', 'True', 20, 1),
(5, 'Derive the equation of the plane through three given points and explain each step.', 'Essay', NULL, NULL, 30, 2);
