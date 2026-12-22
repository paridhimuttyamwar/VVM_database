-- Scholarship: Restricted finance access; only masked data and approved external reference; no actual bank account numbers.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: create_profile
-- Secure vault already provisioned through approved process; do not write real data in fixtures.
INSERT INTO bank_details(student_id,payment_profile_ref,bank_name,account_last4,masked_holder_name,verification_status,created_at) VALUES(:student_id,:opaque_ref,:bank_name,:last4,:masked_name,'pending',UTC_TIMESTAMP(6));

-- name: verify_profile
-- Verify via approved process and explicit finance authorization.
UPDATE bank_details SET verification_status='verified',verified_by=:actor_id,verified_at=UTC_TIMESTAMP(6) WHERE bank_detail_id=:bank_detail_id AND verification_status='pending' AND revoked_at IS NULL;

-- name: revoke_profile
-- Preserve historic references.
UPDATE bank_details SET revoked_at=UTC_TIMESTAMP(6) WHERE bank_detail_id=:bank_detail_id AND revoked_at IS NULL;

-- name: masked_profiles
-- Only masked display, no vault reference.
SELECT bank_detail_id,bank_name,account_last4,masked_holder_name,verification_status,verified_at,revoked_at FROM bank_details WHERE student_id=:student_id;
