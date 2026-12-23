-- Mentor: Own materials and published shared admin resources; create, edit, archive.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list_resources
-- Own resources or published admin resources; group all scope checks before filters. Global admin items remain visible for any class.
SELECT r.resource_id,r.title,r.description,r.type,r.subject_id,r.standard_id,r.status,r.created_at,r.file_id,r.external_url FROM resources r JOIN users u ON u.user_id=r.uploaded_by JOIN subjects s ON s.subject_id=r.subject_id
WHERE (r.uploaded_by=:actor_id OR (u.role='admin' AND r.status='published'))
AND (:standard_id IS NULL OR r.standard_id=:standard_id OR (u.role='admin' AND r.standard_id IS NULL))
AND (:subject_id IS NULL OR r.subject_id=:subject_id)
AND (:kind IS NULL OR (:kind='notes' AND r.type IN ('notes','pdf','document')) OR (:kind IN ('video','link') AND r.type=:kind))
AND (:status IS NULL OR r.status=:status)
AND (:search IS NULL OR LOCATE(LOWER(:search),LOWER(CONCAT_WS(' ', r.title, s.name))) > 0)
ORDER BY r.created_at DESC,r.resource_id DESC;

-- name: create_resource
-- Require valid content and own verified file if provided; class required mentor.
INSERT INTO resources(uploaded_by,subject_id,standard_id,file_id,title,description,type,duration,text_content,external_url,status,created_at,updated_at)
SELECT :actor_id,:subject_id,:standard_id,:file_id,:title,:description,:type,:duration,:text_content,:external_url,:status,UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)
WHERE :standard_id IS NOT NULL AND (:file_id IS NULL OR EXISTS(SELECT 1 FROM files WHERE file_id=:file_id AND uploader_user_id=:actor_id));

-- name: edit_resource
-- Own resource; use server-validated link/file/content; no replacement of another uploader file.
UPDATE resources SET title=:title,description=:description,status=:status,updated_at=UTC_TIMESTAMP(6) WHERE resource_id=:resource_id AND uploaded_by=:actor_id;

-- name: archive_resource
-- Owner and retain history.
UPDATE resources SET status='archived',updated_at=UTC_TIMESTAMP(6) WHERE resource_id=:resource_id AND uploaded_by=:actor_id;
