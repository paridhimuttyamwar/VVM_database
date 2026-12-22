-- Mentor: Mentor dashboard; independent scalar subqueries prevent inflated counts.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: summary
-- Counts for mentor only.
SELECT (SELECT COUNT(*) FROM v_active_mentor_students WHERE mentor_id=:actor_id) AS students,
(SELECT COUNT(*) FROM assignments WHERE mentor_id=:actor_id AND status='active') AS assignments,
(SELECT COUNT(*) FROM v_assignment_status WHERE mentor_id=:actor_id AND work_status='under_review') AS awaiting_review,
(SELECT COUNT(*) FROM quizzes WHERE mentor_id=:actor_id AND status='active') AS quizzes,
(SELECT COUNT(*) FROM mentoring_sessions WHERE mentor_id=:actor_id AND status='scheduled' AND starts_at>=UTC_TIMESTAMP(6)) AS upcoming_sessions;

-- name: recent_work
-- List own pending reviews.
SELECT assignment_id,submission_id,student_id,title,submitted_at,work_status FROM v_assignment_status WHERE mentor_id=:actor_id AND submission_id IS NOT NULL ORDER BY submitted_at DESC LIMIT :limit;
