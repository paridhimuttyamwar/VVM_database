-- Student: Own assignment list/detail and authorized private attachment metadata.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: assignments_list
-- Own recipient; optional detail ID, work status, subject and literal search.
SELECT v.*,a.description,s.name AS subject FROM v_assignment_status v JOIN assignments a USING(assignment_id) JOIN subjects s ON s.subject_id=v.subject_id WHERE v.student_id=:actor_id
AND (:assignment_id IS NULL OR v.assignment_id=:assignment_id)
AND (:work_status IS NULL OR v.work_status=:work_status)
AND (:subject_id IS NULL OR v.subject_id=:subject_id)
AND (:search IS NULL OR LOCATE(LOWER(:search),LOWER(CONCAT_WS(' ', v.title, s.name))) > 0)
ORDER BY v.due_at,v.assignment_id;

-- name: assignment_files
-- Only recipient; backend signs on authorized read.
SELECT f.file_id,f.original_name,f.mime_type,f.size_bytes FROM assignment_files af JOIN files f USING(file_id) JOIN assignment_recipients r USING(assignment_id) WHERE af.assignment_id=:assignment_id AND r.student_id=:actor_id AND r.withdrawn_at IS NULL ORDER BY af.display_order;

-- name: lock_recipient
-- Lock recipient and header against edit; require active assignment and backend deadline policy. Lock existing submission in same transaction.
SELECT a.assignment_id,a.status,a.due_at FROM assignment_recipients r JOIN assignments a USING(assignment_id) WHERE r.student_id=:actor_id AND r.assignment_id=:assignment_id AND r.withdrawn_at IS NULL AND a.status='active' FOR UPDATE;

-- name: save_submission
-- Insert or update after guard; require text or verified attachment; first timestamp preserved.
INSERT INTO submissions(assignment_id,student_id,answer,submitted_at,first_submitted_at,updated_at)
SELECT a.assignment_id,:actor_id,:answer,UTC_TIMESTAMP(6),UTC_TIMESTAMP(6),UTC_TIMESTAMP(6) FROM assignments a JOIN assignment_recipients r USING(assignment_id) WHERE a.assignment_id=:assignment_id AND r.student_id=:actor_id AND r.withdrawn_at IS NULL AND a.status='active'
ON DUPLICATE KEY UPDATE answer=:answer,submitted_at=UTC_TIMESTAMP(6),updated_at=UTC_TIMESTAMP(6);

-- name: invalidate_previous_grade
-- Same successful resubmission transaction; preserve approved scholarship evidence separately.
DELETE e FROM evaluations e JOIN submissions s USING(submission_id) WHERE s.assignment_id=:assignment_id AND s.student_id=:actor_id;

-- name: replace_attachment_links
-- Only after guard; remove links, not stored files. Roll back if no content remains.
DELETE sf FROM submission_files sf JOIN submissions s USING(submission_id) WHERE s.assignment_id=:assignment_id AND s.student_id=:actor_id;

-- name: attach_answer
-- After private file validation, only own file and submission.
INSERT INTO submission_files(submission_id,file_id,display_order) SELECT s.submission_id,f.file_id,:display_order FROM submissions s JOIN files f ON f.file_id=:file_id AND f.uploader_user_id=:actor_id WHERE s.assignment_id=:assignment_id AND s.student_id=:actor_id;
