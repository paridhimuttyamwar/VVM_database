-- Authentication: Register student/mentor (never public admin creation); shared reference lists and transaction steps.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: references_standards
-- Read class options.
SELECT standard_id,label FROM standards ORDER BY standard_id;

-- name: references_prants
-- Read Prant options.
SELECT prant_id,name FROM prants ORDER BY name;

-- name: references_states
-- Read state options.
SELECT state_id,name FROM states ORDER BY name;

-- name: references_schools
-- Read school options.
SELECT school_id,name,city FROM schools ORDER BY name;

-- name: resolve_school
-- Use exact normalized school and city; create only if authorized and not duplicate.
SELECT school_id FROM schools WHERE name=:school AND city <=> :city FOR UPDATE;

-- name: create_school
-- Insert new approved school if not resolved; backend handles duplicate race.
INSERT INTO schools(name,city) VALUES(:school,:city);

-- name: create_user
-- Public registration permits student or mentor only; hash server-side; validate fields/terms before beginning transaction. Use insert ID.
INSERT INTO users(public_id,role,first_name,last_name,email,password_hash,phone,status,created_at,updated_at)
SELECT :public_id,:role,:first_name,:last_name,LOWER(TRIM(:email)),:password_hash,:phone,'active',UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)
WHERE :role IN ('student','mentor');

-- name: create_student_profile
-- Use created user ID; role guard FK prevents mismatch.
INSERT INTO students(student_id,school_id,standard_id,prant_id,state_id,section,district,city,front_region,self_reported_category,dob,gender,address,guardian_name,guardian_phone)
VALUES(:new_user_id,:school_id,:standard_id,:prant_id,:state_id,:section,:district,:city,:front_region,:category,:dob,:gender,:address,:guardian_name,:guardian_phone);

-- name: create_mentor_profile
-- Use newly inserted mentor ID.
INSERT INTO mentors(mentor_id,prant_id,state_id,education,institution,expertise,district,city,bio)
VALUES(:new_user_id,:prant_id,:state_id,:education,:institution,:expertise,:district,:city,:bio);

-- name: accept_terms
-- Same registration transaction; accepted terms version from server configuration.
INSERT INTO terms_acceptances(user_id,terms_version,accepted_at) VALUES(:new_user_id,:terms_version,UTC_TIMESTAMP(6));

-- name: initial_preferences
-- Create defaults in registration transaction.
INSERT INTO user_preferences(user_id,language,theme,email_notifications,assignment_notifications,updated_at) VALUES(:new_user_id,'en','light',1,1,UTC_TIMESTAMP(6));
