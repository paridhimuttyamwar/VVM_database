-- Admin: Admin aggregate report datasets; CSV formatting at app layer.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: student_summary
-- Regional/class counts only current reference data.
SELECT p.name AS prant,s.standard_id,COUNT(*) AS students FROM students s JOIN prants p USING(prant_id) JOIN users u ON u.user_id=s.student_id WHERE u.status='active' GROUP BY p.name,s.standard_id;

-- name: mentor_summary
-- Count active allocated students per mentor.
SELECT m.mentor_id,u.public_id,COUNT(r.student_id) AS students FROM mentors m JOIN users u ON u.user_id=m.mentor_id LEFT JOIN v_active_mentor_students r USING(mentor_id) GROUP BY m.mentor_id,u.public_id;

-- name: assignment_summary
-- Status counts each assignment.
SELECT assignment_id,work_status,COUNT(*) AS total FROM v_assignment_status GROUP BY assignment_id,work_status;

-- name: scholarship_summary
-- Totals by month/status, no bank details.
SELECT period_start,status,COUNT(*) AS students,SUM(amount_due) AS amount_due FROM v_monthly_scholarship_status GROUP BY period_start,status;

-- name: achievement_summary
-- Counts by category/status.
SELECT type,status,COUNT(*) AS total FROM achievements GROUP BY type,status;
