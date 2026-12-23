-- Student: Search authorized existing assignment/lecture/query content; search does not expand access.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: search
-- Return minimal labels and stable IDs; bind literal search parameter. Results capped.
SELECT kind,id,title FROM (
SELECT 'assignment' AS kind,CAST(v.assignment_id AS CHAR) AS id,v.title FROM v_assignment_status v WHERE v.student_id=:actor_id
UNION ALL SELECT 'query',CAST(q.query_id AS CHAR),q.title FROM student_queries q WHERE q.student_id=:actor_id
UNION ALL SELECT 'resource',CAST(r.resource_id AS CHAR),r.title FROM resources r JOIN users u ON u.user_id=r.uploaded_by JOIN students s ON s.student_id=:actor_id WHERE r.status='published' AND (r.standard_id IS NULL OR r.standard_id=s.standard_id) AND (u.role='admin' OR EXISTS(SELECT 1 FROM v_active_mentor_students m WHERE m.student_id=s.student_id AND m.mentor_id=u.user_id))
) x WHERE LOCATE(LOWER(COALESCE(:search,'')),LOWER(title))>0 OR COALESCE(:search,'')='' ORDER BY title,kind,id LIMIT :limit;
