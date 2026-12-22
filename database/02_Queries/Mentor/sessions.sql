-- Mentor: Schedule/modify/cancel mentoring sessions.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list_sessions
-- Mentor owner.
SELECT mentoring_session_id,title,standard_id,starts_at,meeting_url,agenda,status FROM mentoring_sessions WHERE mentor_id=:actor_id ORDER BY starts_at;

-- name: create_session
-- Validate URL and UTC conversion; nullable class means entire roster.
INSERT INTO mentoring_sessions(mentor_id,standard_id,title,starts_at,meeting_url,agenda,created_at,status) VALUES(:actor_id,:standard_id,:title,:starts_at,:meeting_url,:agenda,UTC_TIMESTAMP(6),'scheduled');

-- name: update_session
-- Owner only, scheduled only.
UPDATE mentoring_sessions SET title=:title,starts_at=:starts_at,standard_id=:standard_id,meeting_url=:meeting_url,agenda=:agenda WHERE mentoring_session_id=:session_id AND mentor_id=:actor_id AND status='scheduled';

-- name: cancel_session
-- Preserve record.
UPDATE mentoring_sessions SET status='cancelled' WHERE mentoring_session_id=:session_id AND mentor_id=:actor_id;
