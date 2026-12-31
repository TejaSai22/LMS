-- Create the Submission table
CREATE TABLE Submission (
    SubmissionID SERIAL PRIMARY KEY,
    AssignmentID INTEGER NOT NULL REFERENCES Assignment(AssignmentID) ON DELETE CASCADE,
    StudentID INTEGER NOT NULL REFERENCES "User"(UserID),
    SubmissionDate TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FileURL VARCHAR(500) NULL,
    SubmissionText TEXT NULL,
    Score DECIMAL(5,2) NULL CHECK (Score >= 0),
    Feedback TEXT NULL,
    IsLate BOOLEAN NOT NULL DEFAULT FALSE,
    VersionNumber INTEGER NOT NULL DEFAULT 1 CHECK (VersionNumber > 0),
    GradedDate TIMESTAMP NULL,
    GradedByID INTEGER NULL REFERENCES "User"(UserID),
    UNIQUE (AssignmentID, StudentID, VersionNumber) -- BR-7: one row per submission version
);
