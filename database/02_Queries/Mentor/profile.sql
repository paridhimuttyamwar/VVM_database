-- Mentor: Mentor-only fields; identity/password common auth file.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: get_profile
-- Own mentor fields.
SELECT m.*,u.public_id,u.first_name,u.last_name,u.email,u.phone,u.photo_file_id FROM mentors m JOIN users u ON u.user_id=m.mentor_id WHERE m.mentor_id=:actor_id;

-- name: save_profile
-- Editable own fields.
UPDATE mentors SET education=:education,institution=:institution,expertise=:expertise,district=:district,city=:city,bio=:bio,prant_id=:prant_id,state_id=:state_id WHERE mentor_id=:actor_id;
