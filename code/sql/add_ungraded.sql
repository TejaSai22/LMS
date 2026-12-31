-- Insert Ungraded Submissions (Score is NULL) for the instructor to-do list (Query 5)
-- Each student is enrolled in the assignment's offering; IsLate and VersionNumber are set by trigger.
INSERT INTO Submission (AssignmentID, StudentID, SubmissionDate, FileURL, Score) VALUES
(1, 8, '2024-09-09 23:30', '/sub/cs101_hw1_s8.zip', NULL),        -- CS101 Fall 2024, on time
(3, 13, '2025-02-16 10:15', '/sub/cs101_hw3_s13.zip', NULL),      -- CS101 Spring 2025, late
(5, 10, '2025-12-04 19:00', '/sub/cs101_final_s10.zip', NULL);    -- CS101 Fall 2025, on time
