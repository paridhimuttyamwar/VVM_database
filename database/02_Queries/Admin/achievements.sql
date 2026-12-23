-- Admin: Admin achievement/certificate records.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list
-- Optional type and literal student/title search.
SELECT a.*,u.public_id,u.first_name,u.last_name FROM achievements a JOIN users u ON u.user_id=a.student_id WHERE 1=1
AND (:type IS NULL OR a.type=:type)
AND (:search IS NULL OR LOCATE(LOWER(:search),LOWER(CONCAT_WS(' ', u.first_name, u.last_name, a.title))) > 0)
ORDER BY achievement_date DESC,a.achievement_id DESC;

-- name: create
-- Pending verification, do not generate certificates.
INSERT INTO achievements(student_id,created_by,title,type,achievement_date,status) VALUES(:student_id,:actor_id,:title,:type,:achievement_date,'pending');

-- name: verify
-- Explicit verification with actor/time.
UPDATE achievements SET status='verified',verified_by=:actor_id,verified_at=UTC_TIMESTAMP(6) WHERE achievement_id=:achievement_id AND status='pending';
