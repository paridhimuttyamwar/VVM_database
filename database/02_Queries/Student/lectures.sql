-- Student: Read eligible published admin or allocated mentor resources, including private file metadata.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: lecture_list
-- Only eligible published resources; optional detail ID, subject, kind and literal search.
SELECT r.resource_id,r.title,r.description,r.type,r.duration,r.text_content,r.external_url,r.file_id,r.subject_id FROM resources r JOIN users u ON u.user_id=r.uploaded_by JOIN subjects sub ON sub.subject_id=r.subject_id JOIN students s ON s.student_id=:actor_id
WHERE r.status='published' AND (r.standard_id IS NULL OR r.standard_id=s.standard_id) AND (u.role='admin' OR EXISTS(SELECT 1 FROM v_active_mentor_students m WHERE m.student_id=s.student_id AND m.mentor_id=u.user_id))
AND (:resource_id IS NULL OR r.resource_id=:resource_id)
AND (:subject_id IS NULL OR r.subject_id=:subject_id)
AND (:kind IS NULL OR (:kind='notes' AND r.type IN ('notes','pdf','document')) OR (:kind IN ('video','link') AND r.type=:kind))
AND (:search IS NULL OR LOCATE(LOWER(:search),LOWER(CONCAT_WS(' ', r.title, sub.name))) > 0)
ORDER BY r.created_at DESC,r.resource_id DESC;

