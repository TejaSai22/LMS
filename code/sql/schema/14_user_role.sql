-- Create the UserRole table
-- BR-9: a user always has a primary role ("User".Role) and may hold additional roles here
-- (e.g. a graduate student who is also a teaching assistant).
CREATE TABLE UserRole (
    UserID INTEGER NOT NULL REFERENCES "User"(UserID) ON DELETE CASCADE,
    Role user_role NOT NULL,
    AssignedDate TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (UserID, Role)
);
