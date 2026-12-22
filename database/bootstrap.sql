-- Run once in an EMPTY, selected database from repository root.
SET time_zone = '+00:00';
SOURCE database/01_Schema/01_reference_and_accounts.sql;
SOURCE database/01_Schema/02_profiles_and_auth.sql;
SOURCE database/01_Schema/03_mentor_allocation.sql;
SOURCE database/01_Schema/04_assignments_and_submissions.sql;
SOURCE database/01_Schema/05_quizzes.sql;
SOURCE database/01_Schema/06_resources_queries_sessions.sql;
SOURCE database/01_Schema/07_notifications_achievements_points.sql;
SOURCE database/01_Schema/08_scholarship.sql;
SOURCE database/03_Views/01_portal_views.sql;
SOURCE database/06_Seed_Data/01_reference.sql;
