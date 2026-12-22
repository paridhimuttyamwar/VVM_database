-- Admin: Admin only: aggregate portal counts.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: summary
-- Independent counts avoid join multiplication.
SELECT (SELECT COUNT(*) FROM users WHERE role='student' AND status='active') AS active_students,(SELECT COUNT(*) FROM users WHERE role='mentor' AND status='active') AS active_mentors,(SELECT COUNT(*) FROM mentor_assignments WHERE ended_at IS NULL) AS allocations,(SELECT COUNT(*) FROM assignments WHERE status='active') AS active_assignments,(SELECT COUNT(*) FROM v_assignment_status WHERE work_status='under_review') AS pending_reviews,(SELECT COUNT(*) FROM scholarship_applications WHERE status='pending') AS pending_applications,(SELECT COUNT(*) FROM achievements WHERE status='verified') AS verified_achievements;
