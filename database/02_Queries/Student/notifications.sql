-- Student: Own inbox and mark read.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: notifications_list
-- Own delivered notifications, newest first; nullable detail ID.
SELECT n.notification_id,n.title,n.message,n.type,n.route,n.created_at,r.read_at FROM notification_recipients r JOIN notifications n USING(notification_id) WHERE r.user_id=:actor_id AND (:notification_id IS NULL OR r.notification_id=:notification_id) ORDER BY n.created_at DESC LIMIT :limit OFFSET :offset;

-- name: mark_read
-- Only own recipient row.
UPDATE notification_recipients SET read_at=COALESCE(read_at,UTC_TIMESTAMP(6)) WHERE user_id=:actor_id AND notification_id=:notification_id;

-- name: mark_all_read
-- Only own recipient rows.
UPDATE notification_recipients SET read_at=UTC_TIMESTAMP(6) WHERE user_id=:actor_id AND read_at IS NULL;
