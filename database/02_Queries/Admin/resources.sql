-- Admin: Admin resource management and inspection; mentor-owned edits not assumed.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list
-- Filter by uploader role, exact resource type and literal title/subject/uploader/file search.
SELECT r.resource_id,r.title,r.type,r.standard_id,r.subject_id,r.status,r.file_id,r.created_at,u.public_id AS uploader FROM resources r JOIN users u ON u.user_id=r.uploaded_by JOIN subjects s USING(subject_id) LEFT JOIN files f USING(file_id) WHERE 1=1
AND (:source_role IS NULL OR u.role=:source_role)
AND (:type IS NULL OR r.type=:type OR (:type='document' AND r.type='notes'))
AND (:search IS NULL OR LOCATE(LOWER(:search),LOWER(CONCAT_WS(' ', r.title, s.name, u.first_name, u.last_name, u.public_id, f.original_name))) > 0)
ORDER BY r.created_at DESC,r.resource_id DESC;

-- name: create
-- Own admin resource; validate content and file ownership.
INSERT INTO resources(uploaded_by,subject_id,standard_id,file_id,title,description,type,duration,text_content,external_url,status,created_at,updated_at) SELECT :actor_id,:subject_id,:standard_id,:file_id,:title,:description,:type,:duration,:text_content,:external_url,:status,UTC_TIMESTAMP(6),UTC_TIMESTAMP(6)
WHERE :file_id IS NULL OR EXISTS(SELECT 1 FROM files WHERE file_id=:file_id AND uploader_user_id=:actor_id);

-- name: edit
-- Admin-owned resource only; validate safe status.
UPDATE resources SET title=:title,description=:description,status=:status,updated_at=UTC_TIMESTAMP(6) WHERE resource_id=:resource_id AND uploaded_by=:actor_id;

-- name: archive
-- Admin-owned content; other content review policy pending.
UPDATE resources SET status='archived',updated_at=UTC_TIMESTAMP(6) WHERE resource_id=:resource_id AND uploaded_by=:actor_id;
