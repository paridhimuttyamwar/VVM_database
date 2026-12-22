-- Admin: Admin only, active student/mentor mapping.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list_allocations
-- List links and status.
SELECT ma.*,s.public_id AS student_code,m.public_id AS mentor_code FROM mentor_assignments ma JOIN users s ON s.user_id=ma.student_id JOIN users m ON m.user_id=ma.mentor_id WHERE ma.ended_at IS NULL ORDER BY ma.assigned_at DESC;

-- name: allocate
-- Lock student and mentor accounts; require active, unique active pair. Confirm cap separately.
INSERT INTO mentor_assignments(student_id,mentor_id,assigned_at,assigned_by) SELECT s.student_id,m.mentor_id,UTC_TIMESTAMP(6),:actor_id FROM students s JOIN users su ON su.user_id=s.student_id JOIN mentors m ON m.mentor_id=:mentor_id JOIN users mu ON mu.user_id=m.mentor_id WHERE s.student_id=:student_id AND su.status='active' AND mu.status='active';

-- name: end_allocation
-- Preserve academic history.
UPDATE mentor_assignments SET ended_at=UTC_TIMESTAMP(6) WHERE student_id=:student_id AND mentor_id=:mentor_id AND ended_at IS NULL;
