-- Admin: Admin only system singleton; common auth file for own password.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: get_settings
-- Empty before first authorized configuration.
SELECT email_notifications,system_alerts,maintenance_mode,updated_at FROM system_settings WHERE settings_id=1;

-- name: save_settings
-- Admin role and approved state.
INSERT INTO system_settings(settings_id,updated_by,email_notifications,system_alerts,maintenance_mode,updated_at) VALUES(1,:actor_id,:email_notifications,:system_alerts,:maintenance_mode,UTC_TIMESTAMP(6)) ON DUPLICATE KEY UPDATE updated_by=:actor_id,email_notifications=:email_notifications,system_alerts=:system_alerts,maintenance_mode=:maintenance_mode,updated_at=UTC_TIMESTAMP(6);
