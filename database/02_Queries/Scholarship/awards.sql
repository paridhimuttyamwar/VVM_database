-- Scholarship: Finance-authorized admin; confirm policy before enabling writes.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: configure_program
-- Approved rules, no automatic transfer; real program INR 2000 per month per MoM baseline, not seeded.
INSERT INTO scholarship_programs(cycle_id,program_code,title,eligibility_text,monthly_amount,currency,deadline,status,eligibility_type,created_at) VALUES(:cycle_id,:program_code,:title,:eligibility_text,:monthly_amount,'INR',:deadline,'open','national_winner',UTC_TIMESTAMP(6));

-- name: authorize_award
-- Require approved policy and verified official winner in same cycle; lock winner/program before insert.
INSERT INTO scholarship_awards(program_id,winner_participation_id,authorized_by,monthly_amount,starts_on,ends_on,status,authorized_at)
SELECT g.program_id,w.participation_id,:actor_id,g.monthly_amount,:starts_on,:ends_on,'active',UTC_TIMESTAMP(6) FROM scholarship_programs g JOIN vvm_participations p ON p.cycle_id=g.cycle_id JOIN national_winners w ON w.participation_id=p.participation_id WHERE g.program_id=:program_id AND g.eligibility_type='national_winner' AND g.status='open' AND p.participation_id=:participation_id AND p.verification_status='verified' AND p.is_national_participant=1;

-- name: list_awards
-- Finance authorized; no bank references.
SELECT a.award_id,a.program_id,p.student_id,a.monthly_amount,a.starts_on,a.ends_on,a.status FROM scholarship_awards a JOIN vvm_participations p ON p.participation_id=a.winner_participation_id WHERE a.program_id=:program_id;

-- name: hold_award
-- Explicit authorized hold, preserves history.
UPDATE scholarship_awards SET status='held' WHERE award_id=:award_id AND status='active';
