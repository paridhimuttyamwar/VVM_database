-- Mentor: Read and grade own assignment submissions, not every shared student.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: review_list
-- Own submitted work only; class, assignment, status and optional focused submission.
SELECT v.*,u.first_name,u.last_name,u.public_id FROM v_assignment_status v JOIN users u ON u.user_id=v.student_id WHERE v.mentor_id=:actor_id AND v.submission_id IS NOT NULL
AND (:standard_id IS NULL OR v.standard_id=:standard_id)
AND (:assignment_id IS NULL OR v.assignment_id=:assignment_id)
AND (:work_status IS NULL OR v.work_status=:work_status)
AND (:submission_id IS NULL OR v.submission_id=:submission_id)
ORDER BY v.submitted_at DESC,v.submission_id DESC;

-- name: review_files
-- Metadata only; backend authorizes private object download.
SELECT f.file_id,f.original_name,f.mime_type,f.size_bytes FROM submission_files sf JOIN files f USING(file_id) JOIN submissions s USING(submission_id) JOIN assignments a USING(assignment_id) WHERE s.submission_id=:submission_id AND a.mentor_id=:actor_id;

-- name: lock_submission
-- Lock same assignment/submission rows before grading/resubmission.
SELECT s.submission_id,a.max_marks FROM submissions s JOIN assignments a USING(assignment_id) WHERE s.submission_id=:submission_id AND a.mentor_id=:actor_id FOR UPDATE;

-- name: grade
-- Zero valid; one row per submission. Upsert after owner/lock/mark checks.
INSERT INTO evaluations(submission_id,evaluator_id,marks,feedback,graded_at,updated_at) SELECT s.submission_id,:actor_id,:marks,:feedback,UTC_TIMESTAMP(6),UTC_TIMESTAMP(6) FROM submissions s JOIN assignments a USING(assignment_id) WHERE s.submission_id=:submission_id AND a.mentor_id=:actor_id AND :marks BETWEEN 0 AND a.max_marks
ON DUPLICATE KEY UPDATE marks=:marks,feedback=:feedback,evaluator_id=:actor_id,updated_at=UTC_TIMESTAMP(6);

-- name: clear_marks
-- Owner only; explicit action makes work ungraded, not zero.
DELETE e FROM evaluations e JOIN submissions s USING(submission_id) JOIN assignments a USING(assignment_id) WHERE e.submission_id=:submission_id AND a.mentor_id=:actor_id;
