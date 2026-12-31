--
-- Master Schema Creation Script
-- Runs all individual schema definition files.
-- Paths are relative to this file (\ir), so it works from any directory:
--     psql -d lms_db -f code/sql/create_schema.sql
--

-- Core Entities
\ir schema/01_user.sql
\ir schema/02_course.sql
\ir schema/03_term.sql
\ir schema/04_course_offering.sql
\ir schema/05_enrollment.sql

-- Academic Entities
\ir schema/06_assignment.sql
\ir schema/07_submission.sql
\ir schema/08_quiz.sql
\ir schema/09_quiz_attempt.sql

-- Content Entities
\ir schema/10_module.sql
\ir schema/11_material.sql

-- Grading and Curriculum Entities
\ir schema/12_grade.sql
\ir schema/13_course_prerequisite.sql

-- Roles, Teaching Staff, and Question Bank (BR-9, UR-9, UR-5)
\ir schema/14_user_role.sql
\ir schema/15_offering_staff.sql
\ir schema/16_quiz_question.sql

-- Functions, Views, Indexes, and Triggers (functions first: the others depend on them)
\ir functions.sql
\ir views.sql
\ir indexes.sql
\ir triggers.sql

-- Seed data is loaded separately; see setup.sql for the full build.
