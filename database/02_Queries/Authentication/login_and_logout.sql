-- Authentication: Server authentication only; no credential comparison inside raw SQL. Forgot page is disabled in newer demo.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: find_account
-- Server-only result; verify password hash with modern password hashing library; generic error and rate limits.
SELECT user_id,role,password_hash,status FROM users WHERE (email=LOWER(TRIM(:identifier)) OR public_id=:identifier) AND role=:requested_role;

-- name: log_attempt
-- Log success/failure without password/token; unknown account NULL. On success lock account and recheck active before creating session.
INSERT INTO login_logs(user_id,attempted_at,outcome,requested_role,failure_code) VALUES(:user_id,UTC_TIMESTAMP(6),:outcome,:requested_role,:failure_code);

-- name: create_session
-- Requires successful verification; log ID and user must match; insert exactly one row.
INSERT INTO auth_sessions(user_id,login_log_id,token_hash,created_at,expires_at)
SELECT u.user_id,l.login_log_id,:token_hash,UTC_TIMESTAMP(6),:expires_at FROM users u JOIN login_logs l ON l.user_id=u.user_id
WHERE u.user_id=:user_id AND u.status='active' AND l.login_log_id=:login_log_id AND l.outcome='success' AND l.requested_role=u.role;

-- name: authenticate_session
-- Server token hash only; never return password hash to browser.
SELECT u.user_id,u.role,u.public_id FROM auth_sessions s JOIN users u USING(user_id) WHERE s.token_hash=:token_hash AND s.revoked_at IS NULL AND s.expires_at>UTC_TIMESTAMP(6) AND u.status='active';

-- name: logout
-- Revoke own session.
UPDATE auth_sessions SET revoked_at=UTC_TIMESTAMP(6) WHERE user_id=:actor_id AND token_hash=:token_hash AND revoked_at IS NULL;

-- name: last_login
-- Latest successful login; NULL if never.
SELECT last_login_at FROM v_last_login WHERE user_id=:actor_id;
