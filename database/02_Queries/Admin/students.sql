-- Admin: Admin-only account/profile management; use registration inserts in a transaction; never public admin creation.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list_students
-- Display status; search and filter, no password hash.
SELECT u.user_id,u.public_id,u.first_name,u.last_name,u.email,u.status,u.created_at,l.last_login_at,p.* FROM users u JOIN students p ON p.student_id=u.user_id LEFT JOIN v_last_login l USING(user_id) WHERE u.role='student' AND (:status IS NULL OR u.status=:status) AND CONCAT(u.public_id,' ',u.first_name,' ',u.last_name,' ',u.email) LIKE CONCAT('%',:search,'%') ORDER BY u.user_id LIMIT :limit OFFSET :offset;

-- name: edit_identity
-- Admin role verified; target role fixed; email changes require verification.
UPDATE users SET first_name=:first_name,last_name=:last_name,phone=:phone,updated_at=UTC_TIMESTAMP(6) WHERE user_id=:target_user_id AND role='student';

-- name: deactivate
-- Deactivate instead of deleting; revoke sessions and end active allocations in same transaction.
UPDATE users SET status='inactive',deactivated_at=UTC_TIMESTAMP(6),updated_at=UTC_TIMESTAMP(6) WHERE user_id=:target_user_id AND role='student' AND status='active';

-- name: reactivate
-- Explicit admin action; do not automatically restore past allocations.
UPDATE users SET status='active',deactivated_at=NULL,updated_at=UTC_TIMESTAMP(6) WHERE user_id=:target_user_id AND role='student' AND status='inactive';

-- name: edit_profile
-- Validated admin-only institutional fields.
UPDATE students SET school_id=:school_id,standard_id=:standard_id,prant_id=:prant_id,state_id=:state_id,section=:section,district=:district,city=:city WHERE student_id=:target_user_id;
