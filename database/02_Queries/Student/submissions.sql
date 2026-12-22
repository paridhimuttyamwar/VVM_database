-- Student: Own submission history, evaluation and attachment metadata.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: submissions
-- Optional submission detail ID; missing grade is NULL.
SELECT v.*,s.answer FROM v_assignment_status v JOIN submissions s USING(submission_id) WHERE v.student_id=:actor_id AND (:submission_id IS NULL OR v.submission_id=:submission_id) ORDER BY s.submitted_at DESC;

-- name: files
-- Own submission attachments.
SELECT f.file_id,f.original_name,f.mime_type,f.size_bytes FROM submission_files sf JOIN files f USING(file_id) JOIN submissions s USING(submission_id) WHERE s.student_id=:actor_id AND s.submission_id=:submission_id;
