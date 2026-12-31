-- Create a custom ENUM type for teaching staff roles
CREATE TYPE staff_role AS ENUM ('Instructor', 'TA');

-- Create the OfferingStaff table
-- UR-9: supports multiple instructors and teaching assistants per course offering.
-- CourseOffering.InstructorID remains the primary (in-charge) instructor required by BR-4.
CREATE TABLE OfferingStaff (
    OfferingStaffID SERIAL PRIMARY KEY,
    OfferingID INTEGER NOT NULL REFERENCES CourseOffering(OfferingID) ON DELETE CASCADE,
    UserID INTEGER NOT NULL REFERENCES "User"(UserID),
    StaffRole staff_role NOT NULL,
    UNIQUE (OfferingID, UserID)
);
