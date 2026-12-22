-- Student: Own student profile and approved self-editable fields.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: profile
-- Own profile with reference labels.
SELECT s.*,u.public_id,u.first_name,u.last_name,u.email,u.phone,u.photo_file_id,sc.name AS school,p.name AS prant FROM students s JOIN users u ON u.user_id=s.student_id JOIN schools sc USING(school_id) JOIN prants p USING(prant_id) WHERE s.student_id=:actor_id;

-- name: edit_profile
-- No change to official winner, class or allocation; admin verifies institutional changes.
UPDATE students SET dob=:dob,gender=:gender,address=:address,city=:city,guardian_name=:guardian_name,guardian_phone=:guardian_phone WHERE student_id=:actor_id;
