-- Admin: Admin announcements and inbox. Publish with notification and recipients in one transaction.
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

-- name: announcement_list
-- Admin broadcast records.
SELECT * FROM announcements ORDER BY created_at DESC;

-- name: draft
-- Create draft, then publish with event.
INSERT INTO announcements(created_by,title,message,audience,status,created_at) VALUES(:actor_id,:title,:message,:audience,'draft',UTC_TIMESTAMP(6));

-- name: publish
-- Lock announcement first; require one updated draft.
UPDATE announcements SET status='published',published_at=UTC_TIMESTAMP(6) WHERE announcement_id=:announcement_id AND status='draft';

-- name: notification_event
-- Idempotent unique event key.
INSERT INTO notifications(announcement_id,created_by,event_key,title,message,type,created_at) SELECT announcement_id,:actor_id,CONCAT('announcement:',announcement_id),title,message,'announcement',UTC_TIMESTAMP(6) FROM announcements WHERE announcement_id=:announcement_id AND status='published';

-- name: deliver_audience
-- Insert audience snapshot after notification event; read state per recipient.
INSERT INTO notification_recipients(notification_id,user_id,delivered_at) SELECT n.notification_id,u.user_id,UTC_TIMESTAMP(6) FROM notifications n JOIN announcements a USING(announcement_id) JOIN users u ON u.status='active' AND ((a.audience='all' AND u.role IN ('student','mentor')) OR (a.audience='students' AND u.role='student') OR (a.audience='mentors' AND u.role='mentor')) WHERE n.announcement_id=:announcement_id;
