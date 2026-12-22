-- Student: Own notification/display settings; use Authentication/profile_and_settings.sql for password/identity.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: settings
-- Own preferences.
SELECT language,theme,email_notifications,assignment_notifications FROM user_preferences WHERE user_id=:actor_id;

-- name: save
-- Own existing preferences.
UPDATE user_preferences SET language=:language,theme=:theme,email_notifications=:email_notifications,assignment_notifications=:assignment_notifications,updated_at=UTC_TIMESTAMP(6) WHERE user_id=:actor_id;
