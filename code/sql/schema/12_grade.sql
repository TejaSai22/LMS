-- Create the Grade table
CREATE TABLE Grade (
    GradeID SERIAL PRIMARY KEY,
    EnrollmentID INTEGER NOT NULL UNIQUE REFERENCES Enrollment(EnrollmentID) ON DELETE CASCADE,
    NumericGrade DECIMAL(5,2) NULL CHECK (NumericGrade >= 0 AND NumericGrade <= 100),
    -- BR-6: final mark must be on the institutional grade scale
    LetterGrade VARCHAR(5) NULL CHECK (LetterGrade IN ('A', 'A-', 'B+', 'B', 'B-', 'C+', 'C', 'D', 'F')),
    GradeDate TIMESTAMP NULL,
    Comments TEXT NULL
);
