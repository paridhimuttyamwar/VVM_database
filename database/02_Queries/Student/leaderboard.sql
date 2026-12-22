-- Student: Personal rank default; peer visibility policy pending.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: my_global_rank
-- Own rank only; no peer PII.
SELECT student_id,points,global_rank FROM v_leaderboard WHERE student_id=:actor_id;

-- name: my_class_rank
-- Rank in own class; compute rank before filtering self.
SELECT student_id,points,class_rank FROM (SELECT l.student_id,l.points,RANK() OVER(ORDER BY l.points DESC) AS class_rank FROM v_leaderboard l JOIN students s ON s.student_id=:actor_id AND s.standard_id=l.standard_id) ranked WHERE student_id=:actor_id;
