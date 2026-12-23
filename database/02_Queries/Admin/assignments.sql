-- Admin: Admin read-only monitoring; no unapproved admin task workflow.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: assignment_list
-- Optional mentor, status and literal search of title, subject and mentor name.
SELECT a.assignment_id,a.title,a.mentor_id,a.standard_id,a.subject_id,a.status,a.due_at,(SELECT COUNT(*) FROM v_assignment_status v WHERE v.assignment_id=a.assignment_id) AS recipients,(SELECT COUNT(*) FROM v_assignment_status v WHERE v.assignment_id=a.assignment_id AND v.submission_id IS NOT NULL) AS submitted FROM assignments a JOIN subjects s USING(subject_id) JOIN users u ON u.user_id=a.mentor_id WHERE 1=1
AND (:mentor_id IS NULL OR a.mentor_id=:mentor_id)
AND (:status IS NULL OR a.status=:status)
AND (:search IS NULL OR LOCATE(LOWER(:search),LOWER(CONCAT_WS(' ', a.title, s.name, u.first_name, u.last_name))) > 0)
ORDER BY a.created_at DESC,a.assignment_id DESC;

-- name: assignment_tracking
-- Admin authorized student work metadata only.
SELECT student_id,assignment_id,submission_id,work_status,marks,submitted_at FROM v_assignment_status WHERE assignment_id=:assignment_id;
