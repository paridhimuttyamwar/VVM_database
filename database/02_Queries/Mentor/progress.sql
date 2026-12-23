-- Mentor: Current mean normalized scores shown for active roster; additionally per mentor status counts.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: roster_progress
-- Active roster only; optional class.
SELECT r.student_id,r.first_name,r.last_name,r.standard_id,p.progress_pct,p.marked_items FROM v_active_mentor_students r JOIN v_student_progress p USING(student_id) WHERE r.mentor_id=:actor_id
AND (:standard_id IS NULL OR r.standard_id=:standard_id)
ORDER BY p.progress_pct DESC,r.student_id;

-- name: own_assignment_counts
-- Per student; same class filter as roster; zero counts for no work.
SELECT r.student_id,COUNT(v.assignment_id) AS assigned,COALESCE(SUM(v.work_status='marked'),0) AS marked,COALESCE(SUM(v.work_status='under_review'),0) AS under_review FROM v_active_mentor_students r LEFT JOIN v_assignment_status v ON v.student_id=r.student_id AND v.mentor_id=r.mentor_id WHERE r.mentor_id=:actor_id
AND (:standard_id IS NULL OR r.standard_id=:standard_id)
GROUP BY r.student_id ORDER BY r.student_id;

