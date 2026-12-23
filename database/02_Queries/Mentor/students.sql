-- Mentor: Mentor roster; search assigned students only.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: roster
-- Only active roster; optional class and literal search.
SELECT r.*,sc.name AS school,pr.name AS prant,p.progress_pct
FROM v_active_mentor_students r JOIN schools sc USING(school_id) JOIN prants pr USING(prant_id)
JOIN v_student_progress p USING(student_id) WHERE r.mentor_id=:actor_id
AND (:standard_id IS NULL OR r.standard_id=:standard_id)
AND (:search IS NULL OR LOCATE(LOWER(:search),LOWER(CONCAT_WS(' ', r.first_name, r.last_name, r.public_id))) > 0)
ORDER BY r.first_name,r.student_id LIMIT :limit OFFSET :offset;

