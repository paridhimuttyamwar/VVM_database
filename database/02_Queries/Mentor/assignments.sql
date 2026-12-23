-- Mentor: Assignment creation/edit/close/archive with recipient snapshot and attachments.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list_assignments
-- Own assignments; class, status, search combined before pagination.
SELECT a.assignment_id,a.title,s.name AS subject,a.standard_id,a.due_at,a.max_marks,a.status,
(SELECT COUNT(*) FROM v_assignment_status v WHERE v.assignment_id=a.assignment_id) AS recipients,
(SELECT COUNT(*) FROM v_assignment_status v WHERE v.assignment_id=a.assignment_id AND v.submission_id IS NOT NULL) AS submitted
FROM assignments a JOIN subjects s USING(subject_id) WHERE a.mentor_id=:actor_id
AND (:standard_id IS NULL OR a.standard_id=:standard_id)
AND (:status IS NULL OR a.status=:status)
AND (:search IS NULL OR LOCATE(LOWER(:search),LOWER(CONCAT_WS(' ', a.title, s.name))) > 0)
ORDER BY a.created_at DESC,a.assignment_id DESC LIMIT :limit OFFSET :offset;

-- name: create_assignment
-- Return insert ID; validate future deadline positive marks; mandatory flag finance policy only, defaults false.
INSERT INTO assignments(mentor_id,subject_id,standard_id,title,description,due_at,max_marks,status,created_at,updated_at,mandatory_for_scholarship)
VALUES(:actor_id,:subject_id,:standard_id,:title,:description,:due_at,:max_marks,'active',UTC_TIMESTAMP(6),UTC_TIMESTAMP(6),0);

-- name: snapshot_recipients
-- In same transaction as creation; only current allocated class.
INSERT INTO assignment_recipients(assignment_id,student_id,assigned_at)
SELECT a.assignment_id,r.student_id,UTC_TIMESTAMP(6) FROM assignments a JOIN v_active_mentor_students r ON r.mentor_id=a.mentor_id AND r.standard_id=a.standard_id
WHERE a.assignment_id=:assignment_id AND a.mentor_id=:actor_id;

-- name: assignment_attachment
-- Attach verified uploader-owned file in same transaction.
INSERT INTO assignment_files(assignment_id,file_id,display_order)
SELECT a.assignment_id,f.file_id,:display_order FROM assignments a JOIN files f ON f.file_id=:file_id AND f.uploader_user_id=:actor_id WHERE a.assignment_id=:assignment_id AND a.mentor_id=:actor_id;

-- name: edit_assignment
-- Lock header and reject changes to class/max/deadline when awarded evidence or grades depend on them. This template edits title/description only.
UPDATE assignments SET title=:title,description=:description,updated_at=UTC_TIMESTAMP(6) WHERE assignment_id=:assignment_id AND mentor_id=:actor_id AND status='active';

-- name: close_or_archive
-- No deletion; check no pending scholarship assessment needs change.
UPDATE assignments SET status=:status,updated_at=UTC_TIMESTAMP(6) WHERE assignment_id=:assignment_id AND mentor_id=:actor_id AND :status IN ('closed','archived');
