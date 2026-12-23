-- Admin: Admin-only account/profile management; use registration inserts in a transaction; never public admin creation.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list_students
-- Optional filters combine with AND; NULL means All. Search is literal; no password hash.
SELECT u.user_id,u.public_id,u.first_name,u.last_name,u.email,u.status,u.created_at,l.last_login_at,p.* FROM users u JOIN students p ON p.student_id=u.user_id LEFT JOIN v_last_login l USING(user_id) LEFT JOIN schools sc ON sc.school_id=p.school_id
WHERE u.role='student'
AND (:status IS NULL OR u.status=:status)
AND (:prant_id IS NULL OR p.prant_id=:prant_id)
AND (:district IS NULL OR p.district=:district)
AND (:city IS NULL OR p.city=:city)
AND (:standard_id IS NULL OR p.standard_id=:standard_id)
AND (:search IS NULL OR LOCATE(LOWER(:search),LOWER(CONCAT_WS(' ', u.public_id, u.first_name, u.last_name, u.email, sc.name))) > 0)
ORDER BY u.user_id LIMIT :limit OFFSET :offset;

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
-- name: filter_prants
-- Distinct Prants present in this role; labels for selection.
SELECT DISTINCT pr.prant_id,pr.name FROM students p JOIN prants pr USING(prant_id) ORDER BY pr.name,pr.prant_id;

-- name: filter_districts
-- District options depend on selected Prant. Reset district/city after Prant changes.
SELECT DISTINCT p.district FROM students p WHERE p.district IS NOT NULL AND p.district<>'' AND (:prant_id IS NULL OR p.prant_id=:prant_id) ORDER BY p.district;

-- name: filter_cities
-- City options depend on selected Prant and district.
SELECT DISTINCT p.city FROM students p WHERE p.city IS NOT NULL AND p.city<>'' AND (:prant_id IS NULL OR p.prant_id=:prant_id) AND (:district IS NULL OR p.district=:district) ORDER BY p.city;
