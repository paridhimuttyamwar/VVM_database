-- Scholarship: Finance only; policy month window is explicit and must be approved. Lock award/month and relevant assignment/submission rows.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: create_month
-- One month per award; period_start first day; ensure overlap with entitlement period.
INSERT INTO scholarship_months(award_id,period_start,amount_due,status) SELECT award_id,:period_start,monthly_amount,'pending' FROM scholarship_awards WHERE award_id=:award_id AND status='active' AND starts_on<=LAST_DAY(:period_start) AND (ends_on IS NULL OR ends_on>=:period_start);

-- name: lock_month
-- Require one row and pending/held for assessment; paid/approved evidence immutable via query workflow.
SELECT month_id,award_id,status,period_start,amount_due FROM scholarship_months WHERE month_id=:month_id AND status IN ('pending','held') FOR UPDATE;

-- name: clear_pending_evidence
-- Only while pending/held; within locked assessment transaction.
DELETE e FROM scholarship_month_assignments e JOIN scholarship_months m USING(month_id) WHERE m.month_id=:month_id AND m.status IN ('pending','held');

-- name: snapshot_required_work
-- Provisional rule due dates within approved UTC month interval, explicit required flag and student recipient. Capture all required rows including missing submissions.
INSERT INTO scholarship_month_assignments(month_id,assignment_id,submission_id,deadline_snapshot,submitted_at_snapshot,met_requirement,checked_at)
SELECT m.month_id,x.assignment_id,s.submission_id,x.due_at,s.first_submitted_at,IF(s.first_submitted_at IS NOT NULL AND s.first_submitted_at<=x.due_at,1,0),UTC_TIMESTAMP(6)
FROM scholarship_months m JOIN scholarship_awards a USING(award_id) JOIN vvm_participations p ON p.participation_id=a.winner_participation_id
JOIN assignment_recipients r ON r.student_id=p.student_id AND r.withdrawn_at IS NULL JOIN assignments x USING(assignment_id)
LEFT JOIN submissions s ON s.assignment_id=r.assignment_id AND s.student_id=r.student_id
WHERE m.month_id=:month_id AND m.status IN ('pending','held') AND x.mandatory_for_scholarship=1 AND x.due_at>=:window_start_utc AND x.due_at<:window_end_utc;

-- name: assess_hold
-- Pending review if missing/late or empty; reason documented; no automatic approval.
UPDATE scholarship_months SET status='held',hold_reason=:reason,assessed_at=UTC_TIMESTAMP(6),reviewed_at=UTC_TIMESTAMP(6),reviewed_by=:actor_id WHERE month_id=:month_id AND status IN ('pending','held');

-- name: review_approve
-- Explicit authorized review, nonempty all-met evidence, verified eligible award + verified beneficiary; validate complete window and sources under lock before calling.
UPDATE scholarship_months m JOIN scholarship_awards a USING(award_id) JOIN vvm_participations p ON p.participation_id=a.winner_participation_id
JOIN scholarship_programs g ON g.program_id=a.program_id AND g.cycle_id=p.cycle_id
SET m.status='approved',m.reviewed_by=:actor_id,m.reviewed_at=UTC_TIMESTAMP(6),m.assessed_at=UTC_TIMESTAMP(6),m.hold_reason=NULL
WHERE m.month_id=:month_id AND m.status IN ('pending','held') AND a.status='active' AND p.verification_status='verified' AND p.is_national_participant=1
AND EXISTS(SELECT 1 FROM scholarship_month_assignments e WHERE e.month_id=m.month_id) AND NOT EXISTS(SELECT 1 FROM scholarship_month_assignments e WHERE e.month_id=m.month_id AND e.met_requirement=0)
AND EXISTS(SELECT 1 FROM bank_details b WHERE b.student_id=p.student_id AND b.verification_status='verified' AND b.revoked_at IS NULL);

-- name: status
-- Finance review list.
SELECT * FROM v_monthly_scholarship_status WHERE period_start=:period_start;

-- name: flag_required_assignment
-- Finance/admin only: explicit authorized mandatory decision; reject after approved evidence exists.
UPDATE assignments a SET a.mandatory_for_scholarship=:required,a.updated_at=UTC_TIMESTAMP(6)
WHERE a.assignment_id=:assignment_id AND NOT EXISTS(SELECT 1 FROM scholarship_month_assignments e JOIN scholarship_months m USING(month_id) WHERE e.assignment_id=a.assignment_id AND m.status IN ('approved','paid'));
