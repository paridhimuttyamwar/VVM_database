-- Authentication: Shared identity settings; server verifies current password before password change.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: my_identity
-- Only own display data.
SELECT user_id,public_id,role,first_name,last_name,email,phone,photo_file_id FROM users WHERE user_id=:actor_id;

-- name: update_identity
-- Update own permitted fields; normalize email and re-verify ownership before accepting changes.
UPDATE users SET first_name=:first_name,last_name=:last_name,phone=:phone,updated_at=UTC_TIMESTAMP(6) WHERE user_id=:actor_id AND status='active';

-- name: attach_photo
-- Use file uploaded by same user; secure storage outside SQL.
UPDATE users u JOIN files f ON f.file_id=:file_id AND f.uploader_user_id=u.user_id SET u.photo_file_id=f.file_id,u.updated_at=UTC_TIMESTAMP(6) WHERE u.user_id=:actor_id;

-- name: preferences
-- Read own preferences.
SELECT language,theme,email_notifications,assignment_notifications FROM user_preferences WHERE user_id=:actor_id;

-- name: save_preferences
-- Update own settings; backend validates locale/theme.
INSERT INTO user_preferences(user_id,language,theme,email_notifications,assignment_notifications,updated_at) VALUES(:actor_id,:language,:theme,:email_notifications,:assignment_notifications,UTC_TIMESTAMP(6)) ON DUPLICATE KEY UPDATE language=:language,theme=:theme,email_notifications=:email_notifications,assignment_notifications=:assignment_notifications,updated_at=UTC_TIMESTAMP(6);

-- name: change_password
-- Verified old password, server-produced hash only. Revoke all sessions in same transaction.
UPDATE users SET password_hash=:new_password_hash,updated_at=UTC_TIMESTAMP(6) WHERE user_id=:actor_id AND password_hash=:verified_previous_hash;

-- name: revoke_all
-- After verified password change or admin deactivation (admin gate).
UPDATE auth_sessions SET revoked_at=UTC_TIMESTAMP(6) WHERE user_id=:target_user_id AND revoked_at IS NULL;

-- name: register_file
-- After content inspection and secure upload, store metadata only; return new ID.
INSERT INTO files(uploader_user_id,storage_key,original_name,mime_type,size_bytes,created_at) VALUES(:actor_id,:storage_key,:original_name,:mime_type,:size_bytes,UTC_TIMESTAMP(6));
