-- Create a custom ENUM type for quiz question types
CREATE TYPE question_type AS ENUM ('MultipleChoice', 'TrueFalse', 'Essay', 'FileUpload');

-- Create the QuizQuestion table
-- UR-5: question bank for each quiz, with objective (auto-scored) and subjective question types.
-- Students' answers are stored in QuizAttempt.ResponsesJSON as {"<QuestionID>": "<answer>", ...}.
CREATE TABLE QuizQuestion (
    QuestionID SERIAL PRIMARY KEY,
    QuizID INTEGER NOT NULL REFERENCES Quiz(QuizID) ON DELETE CASCADE,
    QuestionText TEXT NOT NULL,
    QuestionType question_type NOT NULL,
    OptionsJSON JSON NULL,
    CorrectAnswer VARCHAR(500) NULL,
    Points DECIMAL(5,2) NOT NULL CHECK (Points > 0),
    SequenceNumber INTEGER NOT NULL CHECK (SequenceNumber > 0),
    UNIQUE (QuizID, SequenceNumber),
    -- Objective questions need an answer key so they can be scored automatically
    CHECK (QuestionType NOT IN ('MultipleChoice', 'TrueFalse') OR CorrectAnswer IS NOT NULL)
);
