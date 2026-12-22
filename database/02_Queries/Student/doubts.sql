-- Student: Own question list/detail and raise query.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: question_list
-- Derived pending/answered status.
SELECT query_id,query_code,title,subject_id,description,created_at,response,responded_at,IF(response IS NULL,'Pending','Answered') AS status FROM student_queries WHERE student_id=:actor_id AND (:query_id IS NULL OR query_id=:query_id) ORDER BY created_at DESC;

-- name: raise_query
-- Validate text and server-generated unique ID.
INSERT INTO student_queries(student_id,subject_id,query_code,title,description,created_at) VALUES(:actor_id,:subject_id,:query_code,:title,:description,UTC_TIMESTAMP(6));
