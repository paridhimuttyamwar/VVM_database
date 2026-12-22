-- Mentor: Rank within mentor roster; no unrestricted peer PII.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: roster_rank
-- Cohort rank after optional class restriction; ties share rank.
SELECT l.student_id,l.first_name,l.last_name,l.points,RANK() OVER(ORDER BY l.points DESC) AS roster_rank FROM v_leaderboard l JOIN v_active_mentor_students r USING(student_id) WHERE r.mentor_id=:actor_id AND (:standard_id IS NULL OR l.standard_id=:standard_id) ORDER BY roster_rank,l.student_id LIMIT :limit;
