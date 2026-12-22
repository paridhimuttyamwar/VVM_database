-- Scholarship: Recordkeeping only, no gateway or transfer. Finance role verified externally. Lock month and beneficiary; use one transaction.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: lock_approved_month
-- Lock month, ensure approved and unambiguous; reject if reversed history requires reconciliation.
SELECT month_id,amount_due,status FROM scholarship_months WHERE month_id=:month_id AND status='approved' FOR UPDATE;

-- name: lock_beneficiary
-- Verify beneficiary belongs to award student, verified and nonrevoked; lock row.
SELECT b.bank_detail_id FROM bank_details b JOIN vvm_participations p ON p.student_id=b.student_id JOIN scholarship_awards a ON a.winner_participation_id=p.participation_id JOIN scholarship_months m USING(award_id) WHERE m.month_id=:month_id AND b.bank_detail_id=:bank_detail_id AND b.verification_status='verified' AND b.revoked_at IS NULL AND a.status='active' AND p.verification_status='verified' FOR UPDATE;

-- name: record_attempt
-- Only actual bookkeeping event; unique idempotency key; no pending/processing duplicate, stop on unresolved reversal.
INSERT INTO scholarship_transactions(month_id,bank_detail_id,recorded_by,idempotency_key,amount,currency,status,recorded_at)
SELECT m.month_id,b.bank_detail_id,:actor_id,:idempotency_key,m.amount_due,g.currency,'pending',UTC_TIMESTAMP(6) FROM scholarship_months m JOIN scholarship_awards a USING(award_id) JOIN scholarship_programs g USING(program_id) JOIN vvm_participations p ON p.participation_id=a.winner_participation_id JOIN bank_details b ON b.student_id=p.student_id
LEFT JOIN scholarship_transactions existing ON existing.month_id=m.month_id AND existing.status IN ('pending','processing','success','reversed')
WHERE m.month_id=:month_id AND m.status='approved' AND b.bank_detail_id=:bank_detail_id AND b.verification_status='verified' AND b.revoked_at IS NULL AND a.status='active' AND p.verification_status='verified' AND existing.transaction_id IS NULL;

-- name: record_failure
-- Verified failure; preserve attempt; allowed retry only with new unique idempotency key.
UPDATE scholarship_transactions SET status='failed',failure_reason=:failure_reason WHERE transaction_id=:transaction_id AND month_id=:month_id AND status IN ('pending','processing');

-- name: record_verified_settlement
-- Only independent confirmed settlement evidence, not a transfer. Same locked month transaction; require unique external reference and exact amount.
UPDATE scholarship_transactions t JOIN scholarship_months m USING(month_id) JOIN scholarship_awards a USING(award_id) JOIN vvm_participations p ON p.participation_id=a.winner_participation_id JOIN bank_details b ON b.bank_detail_id=t.bank_detail_id AND b.student_id=p.student_id
SET t.status='success',t.external_reference=:external_reference,t.settled_at=:verified_settled_at
WHERE t.transaction_id=:transaction_id AND m.month_id=:month_id AND m.status='approved' AND t.status IN ('pending','processing') AND t.amount=m.amount_due AND t.amount=:verified_amount AND t.currency=:verified_currency AND b.verification_status='verified' AND b.revoked_at IS NULL AND a.status='active' AND p.verification_status='verified';

-- name: mark_month_paid
-- Only after one settlement row updated; verify exactly one update then commit.
UPDATE scholarship_months m SET m.status='paid' WHERE m.month_id=:month_id AND m.status='approved' AND EXISTS(SELECT 1 FROM scholarship_transactions t WHERE t.month_id=m.month_id AND t.status='success' AND t.amount=m.amount_due);

-- name: record_reversal
-- Independent verified reversal; preserve original reference and settlement date. Lock month (paid), execute next hold statement in same transaction; replacement payment disabled pending reconciliation.
UPDATE scholarship_transactions SET status='reversed',failure_reason=:reversal_evidence_summary WHERE transaction_id=:transaction_id AND month_id=:month_id AND status='success';

-- name: hold_reversed_month
-- After one verified reversal, payment updates stay blocked until approved reconciliation policy.
UPDATE scholarship_months SET status='held',hold_reason='Verified reversal; reconciliation required',reviewed_by=:actor_id,reviewed_at=UTC_TIMESTAMP(6) WHERE month_id=:month_id AND status='paid' AND EXISTS(SELECT 1 FROM scholarship_transactions t WHERE t.month_id=:month_id AND t.status='reversed');

-- name: transaction_history
-- Finance actor only; no raw bank data.
SELECT t.transaction_id,t.month_id,t.amount,t.currency,t.status,t.recorded_at,t.settled_at,t.external_reference,t.failure_reason,b.bank_name,b.account_last4 FROM scholarship_transactions t JOIN bank_details b USING(bank_detail_id) WHERE t.month_id=:month_id ORDER BY t.recorded_at;
