-- Admin: Admin overview; finance-only extended writes in Scholarship/.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: program_list
-- Optional program status and literal title/eligibility search. Read only.
SELECT * FROM scholarship_programs WHERE 1=1
AND (:status IS NULL OR status=:status)
AND (:search IS NULL OR LOCATE(LOWER(:search),LOWER(CONCAT_WS(' ', title, eligibility_text))) > 0)
ORDER BY created_at DESC,program_id DESC;

-- name: review_applications
-- Authorized student name and application status.
SELECT a.application_id,a.status,a.applied_at,p.title,u.public_id,u.first_name,u.last_name FROM scholarship_applications a JOIN scholarship_programs p USING(program_id) JOIN users u ON u.user_id=a.student_id ORDER BY a.applied_at DESC;

-- name: review_application
-- Admin review only; not payment approval.
UPDATE scholarship_applications SET status=:status,reviewed_by=:actor_id,reviewed_at=UTC_TIMESTAMP(6),review_note=:note WHERE application_id=:application_id AND status='pending' AND :status IN ('approved','rejected');
