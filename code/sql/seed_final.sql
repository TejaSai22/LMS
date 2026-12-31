--
-- PostgreSQL database seed data for Final Project Submission
-- This script populates the database with a larger, more comprehensive dataset.
--

-- Insert Users (21 records)
-- UserIDs 1-5: Instructors, 6-20: Students, 21: Admin
-- Password for all users is 'password' (hashed: $2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e)
INSERT INTO "User" (FirstName, LastName, Email, PasswordHash, Role) VALUES
('Michael', 'Johnson', 'michael.johnson@university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Instructor'),
('Emily', 'Williams', 'emily.williams@university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Instructor'),
('Daniel', 'Brown', 'daniel.brown@university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Instructor'),
('Jessica', 'Jones', 'jessica.jones@university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Instructor'),
('David', 'Miller', 'david.miller@university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Instructor'),
('Sarah', 'Davis', 'sarah.davis@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Christopher', 'Garcia', 'christopher.garcia@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Ashley', 'Rodriguez', 'ashley.rodriguez@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Matthew', 'Wilson', 'matthew.wilson@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Amanda', 'Martinez', 'amanda.martinez@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Joshua', 'Anderson', 'joshua.anderson@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Megan', 'Taylor', 'megan.taylor@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Andrew', 'Thomas', 'andrew.thomas@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Jennifer', 'Hernandez', 'jennifer.hernandez@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('James', 'Moore', 'james.moore@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Elizabeth', 'Martin', 'elizabeth.martin@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Robert', 'Jackson', 'robert.jackson@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Linda', 'Thompson', 'linda.thompson@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('William', 'White', 'william.white@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Patricia', 'Harris', 'patricia.harris@student.university.edu', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Student'),
('Admin', 'User', 'admin@lms.com', '$2b$10$MqxcwXvQi3Jv1OR3DiV/9ezWIhFGRk1HBndtFbpZbkwG6mIbvZ12e', 'Admin');

-- Insert Terms (5 records)
INSERT INTO Term (TermName, TermType, StartDate, EndDate) VALUES
('Fall 2024', 'Fall', '2024-08-26', '2024-12-13'),
('Spring 2025', 'Spring', '2025-01-13', '2025-05-09'),
('Fall 2025', 'Fall', '2025-08-25', '2025-12-12'),
('Spring 2026', 'Spring', '2026-01-12', '2026-05-08'),
('Summer 2026', 'Summer', '2026-05-18', '2026-08-07');

-- Insert Courses (6 records)
INSERT INTO Course (CourseCode, CourseName, Description, CreditHours, Department) VALUES
('CS101', 'Introduction to Computer Science', 'A foundational course on the principles of computer science.', 3.0, 'Computer Science'),
('MATH203', 'Calculus III', 'Advanced topics in calculus, including multi-variable calculus.', 4.0, 'Mathematics'),
('PHYS101', 'General Physics I', 'An introduction to classical mechanics.', 4.0, 'Physics'),
('ENGL220', 'British Literature', 'A survey of major British writers from the medieval period to the 20th century.', 3.0, 'English'),
('HIST301', 'American History: 1865 to Present', 'A study of the United States from the end of the Civil War to modern times.', 3.0, 'History'),
('ART100', 'Introduction to Art History', 'A survey of Western art from the ancient world to the present.', 3.0, 'Art History');

-- Insert Course Offerings (18 records; 2 more are added in seed_extended.sql for a total of 20)
-- OfferingIDs follow insertion order: 1-4 CS101, 5-8 MATH203, 9-11 PHYS101, 12-14 ENGL220, 15-16 HIST301, 17-18 ART100
INSERT INTO CourseOffering (CourseID, TermID, InstructorID, SectionNumber, MaxEnrollment) VALUES
(1, 1, 1, '001', 50), (1, 2, 2, '001', 50), (1, 3, 1, '001', 60), (1, 4, 2, '002', 60),
(2, 1, 3, 'A', 35), (2, 2, 3, 'A', 40), (2, 3, 4, 'B', 40), (2, 4, 4, 'B', 40),
(3, 1, 5, 'S1', 70), (3, 2, 5, 'S1', 75), (3, 3, 1, 'S2', 75),
(4, 2, 2, 'L1', 30), (4, 3, 2, 'L1', 30), (4, 4, 3, 'L2', 35),
(5, 1, 4, 'H1', 45), (5, 3, 4, 'H1', 50),
(6, 2, 5, 'AH1', 80), (6, 4, 5, 'AH1', 80);

-- Insert Enrollments (27 records)
-- Students (UserIDs 6-20) enrolling in course offerings. Capacity, role, prerequisite, and
-- once-per-term rules are checked by triggers on insert.
INSERT INTO Enrollment (StudentID, OfferingID) VALUES
(6, 1), (7, 1), (8, 1), (9, 1), (10, 1),
(11, 2), (12, 2), (13, 2), (14, 2), (15, 2),
(16, 5), (17, 5), (18, 5), (19, 5), (20, 5),
(6, 6), (7, 7), (8, 8), (9, 9), (10, 10),
(11, 11), (12, 12), (13, 13), (14, 14), (15, 15),
(9, 3), (10, 3);

-- Insert Assignments (20 records)
INSERT INTO Assignment (OfferingID, Title, Description, MaxPoints, DueDate, WeightPercentage) VALUES
(1, 'CS101 HW1', 'Hello World program.', 100, '2024-09-10', 10),
(1, 'CS101 HW2', 'Variables and Data Types.', 100, '2024-09-24', 10),
(2, 'CS101 HW3', 'Control Flow.', 100, '2025-02-15', 15),
(3, 'CS101 Midterm Project', 'Build a simple calculator.', 200, '2025-10-20', 25),
(3, 'CS101 Final Project', 'Build a text-based adventure game.', 300, '2025-12-05', 35),
(5, 'MATH203 HW1', 'Vectors and the Geometry of Space.', 100, '2024-09-12', 5),
(5, 'MATH203 HW2', 'Vector Functions.', 100, '2024-09-26', 5),
(6, 'MATH203 Exam 1', 'Midterm exam covering chapters 12-13.', 150, '2025-03-01', 20),
(7, 'MATH203 HW3', 'Partial Derivatives.', 100, '2025-10-15', 5),
(8, 'MATH203 Final Exam', 'Comprehensive final exam.', 250, '2026-05-01', 30),
(9, 'PHYS101 Lab 1', 'Measurement and Error Analysis.', 50, '2024-09-05', 5),
(9, 'PHYS101 Lab 2', 'Kinematics.', 50, '2024-09-19', 5),
(10, 'PHYS101 Midterm 1', 'Covering chapters 1-5.', 100, '2025-03-10', 20),
(11, 'PHYS101 Lab 3', 'Newtons Laws.', 50, '2025-10-02', 5),
(12, 'ENGL220 Essay 1', 'Analysis of Beowulf.', 100, '2025-02-20', 25),
(12, 'ENGL220 Essay 2', 'Shakespearean Sonnet Analysis.', 100, '2025-04-10', 25),
(14, 'ENGL220 Research Paper Proposal', 'Submit a topic and preliminary bibliography.', 50, '2026-02-28', 10),
(15, 'HIST301 Midterm Exam', 'Exam covering Reconstruction to WWII.', 100, '2024-10-25', 30),
(16, 'HIST301 Museum Visit Report', 'Report on a visit to a local history museum.', 100, '2025-11-15', 20),
(18, 'ART100 Final Paper', 'Research paper on a Renaissance artist.', 150, '2026-04-20', 30);

-- Insert Submissions (20 records)
-- Every submission is by a student enrolled in that assignment's offering.
-- IsLate and VersionNumber are set by trg_ValidateSubmission from the timestamps (BR-5, BR-7).
-- Student 8 submits CS101 HW2 twice: version 1 on time, version 2 after the deadline.
INSERT INTO Submission (AssignmentID, StudentID, SubmissionDate, FileURL, Score) VALUES
(1, 6, '2024-09-09 20:15', '/sub/cs101_hw1_s6.zip', 95),
(1, 7, '2024-09-09 22:40', '/sub/cs101_hw1_s7.zip', 88),
(2, 6, '2024-09-23 18:00', '/sub/cs101_hw2_s6.zip', 92),
(2, 8, '2024-09-22 21:00', '/sub/cs101_hw2_s8_v1.zip', 70),
(2, 8, '2024-09-25 09:30', '/sub/cs101_hw2_s8_v2.zip', 75),
(3, 11, '2025-02-14 17:00', '/sub/cs101_hw3_s11.zip', 90),
(4, 9, '2025-10-19 21:10', '/sub/cs101_midterm_s9.zip', 180),
(4, 10, '2025-10-18 16:45', '/sub/cs101_midterm_s10.zip', 165),
(6, 16, '2024-09-11 19:00', '/sub/math203_hw1_s16.pdf', 100),
(6, 17, '2024-09-11 21:30', '/sub/math203_hw1_s17.pdf', 94),
(7, 18, '2024-09-25 16:00', '/sub/math203_hw2_s18.pdf', 85),
(9, 7, '2025-10-16 10:00', '/sub/math203_hw3_s7.pdf', 80),
(11, 9, '2024-09-04 15:00', '/sub/phys101_lab1_s9.pdf', 45),
(12, 9, '2024-09-18 15:00', '/sub/phys101_lab2_s9.pdf', 48),
(13, 10, '2025-03-09 12:00', '/sub/phys101_midterm_s10.pdf', 88),
(14, 11, '2025-10-01 14:00', '/sub/phys101_lab3_s11.pdf', 47),
(15, 12, '2025-02-19 23:00', '/sub/engl220_essay1_s12.docx', 82),
(16, 12, '2025-04-12 11:00', '/sub/engl220_essay2_s12.docx', 78),
(17, 14, '2026-02-27 20:00', '/sub/engl220_proposal_s14.pdf', 45),
(18, 15, '2024-10-24 18:00', '/sub/hist301_midterm_s15.pdf', 88);

-- Record who graded each scored submission (the offering's instructor) and when
UPDATE Submission s
SET GradedByID = co.InstructorID,
    GradedDate = s.SubmissionDate + INTERVAL '3 days'
FROM Assignment a
JOIN CourseOffering co ON co.OfferingID = a.OfferingID
WHERE a.AssignmentID = s.AssignmentID
  AND s.Score IS NOT NULL;
