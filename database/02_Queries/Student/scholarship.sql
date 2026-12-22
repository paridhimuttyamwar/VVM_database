-- Student: Own application and award/month status, no banking identifiers.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: programs
-- Only configured open programs; no assumed eligibility.
SELECT program_id,title,eligibility_text,monthly_amount,listed_amount,currency,deadline FROM scholarship_programs WHERE status='open' ORDER BY deadline;

-- name: my_applications
-- Own application status.
SELECT a.application_id,p.title,a.applied_at,a.status,a.review_note FROM scholarship_applications a JOIN scholarship_programs p USING(program_id) WHERE a.student_id=:actor_id;

-- name: apply_if_eligible
-- Only if program accepts applications per approved policy; verified winner for national program, deny others absent policy.
INSERT INTO scholarship_applications(program_id,student_id,applied_at,status) SELECT g.program_id,:actor_id,UTC_TIMESTAMP(6),'pending' FROM scholarship_programs g JOIN vvm_participations p ON p.cycle_id=g.cycle_id JOIN national_winners w ON w.participation_id=p.participation_id WHERE g.program_id=:program_id AND g.status='open' AND g.eligibility_type='national_winner' AND (g.deadline IS NULL OR g.deadline>=UTC_DATE()) AND p.student_id=:actor_id AND p.verification_status='verified' AND p.is_national_participant=1;

-- name: my_months
-- Own approved/held/paid status; no bank or settlement details.
SELECT month_id,period_start,amount_due,status,hold_reason,required_count,met_count FROM v_monthly_scholarship_status WHERE student_id=:actor_id ORDER BY period_start DESC;
