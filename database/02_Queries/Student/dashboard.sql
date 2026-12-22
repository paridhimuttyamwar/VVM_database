-- Student: Own summary and allocated mentors, upcoming sessions.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: summary
-- Student counts and marks not demo data.
SELECT (SELECT COUNT(*) FROM v_assignment_status WHERE student_id=:actor_id AND work_status IN ('pending','overdue')) AS pending_assignments,
(SELECT COUNT(*) FROM v_assignment_status WHERE student_id=:actor_id AND work_status='marked') AS graded,
(SELECT COUNT(*) FROM student_queries WHERE student_id=:actor_id AND response IS NULL) AS pending_queries,
(SELECT COUNT(*) FROM notification_recipients WHERE user_id=:actor_id AND read_at IS NULL) AS unread,
(SELECT progress_pct FROM v_student_progress WHERE student_id=:actor_id) AS progress_pct;

-- name: my_mentors
-- Names and expertise, no private contact fields.
SELECT u.public_id,u.first_name,u.last_name,m.expertise FROM v_active_mentor_students r JOIN mentors m USING(mentor_id) JOIN users u ON u.user_id=m.mentor_id WHERE r.student_id=:actor_id;

-- name: upcoming_sessions
-- Active allocated mentor, correct audience class.
SELECT ms.mentoring_session_id,ms.title,ms.starts_at,ms.meeting_url,ms.agenda FROM mentoring_sessions ms JOIN v_active_mentor_students r USING(mentor_id) WHERE r.student_id=:actor_id AND (ms.standard_id IS NULL OR ms.standard_id=r.standard_id) AND ms.status='scheduled' AND ms.starts_at>=UTC_TIMESTAMP(6) ORDER BY ms.starts_at;
