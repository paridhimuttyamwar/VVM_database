-- Admin: Admin authorized leaderboard; filter cohort then rank; no automatic scoring policy.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: ranked
-- Top list with bounded limit, filtered cohort ranks.
SELECT l.student_id,l.public_id,l.first_name,l.last_name,l.points,RANK() OVER(ORDER BY l.points DESC) AS cohort_rank FROM v_leaderboard l WHERE (:standard_id IS NULL OR l.standard_id=:standard_id) AND (:prant_id IS NULL OR l.prant_id=:prant_id) AND (:school_id IS NULL OR l.school_id=:school_id) ORDER BY cohort_rank,l.student_id LIMIT :limit OFFSET :offset;
