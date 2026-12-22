-- Mentor: Mentor answers questions from allocated students only.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list_queries
-- Current roster, one response status.
SELECT q.query_id,q.query_code,q.title,q.description,q.subject_id,q.created_at,q.response,q.responded_at,r.student_id,r.first_name,r.last_name
FROM student_queries q JOIN v_active_mentor_students r ON r.student_id=q.student_id WHERE r.mentor_id=:actor_id AND (:answered IS NULL OR (q.response IS NOT NULL)=:answered) ORDER BY q.created_at DESC;

-- name: respond
-- First responder wins; do not overwrite another mentor response.
UPDATE student_queries q JOIN v_active_mentor_students r ON r.student_id=q.student_id AND r.mentor_id=:actor_id
SET q.response=:response,q.responded_by=:actor_id,q.responded_at=UTC_TIMESTAMP(6) WHERE q.query_id=:query_id AND q.response IS NULL;
