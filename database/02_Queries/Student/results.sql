-- Student: Own subject aggregates and progress.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: subject_marks
-- Marked-only weighted earned/available percent, not semester marks.
SELECT r.*,s.name AS subject FROM v_subject_results r JOIN subjects s USING(subject_id) WHERE r.student_id=:actor_id;

-- name: overall_progress
-- Equal weight normalized marked item average.
SELECT * FROM v_student_progress WHERE student_id=:actor_id;
