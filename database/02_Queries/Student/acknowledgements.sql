-- Student: Prototype own acknowledgement list, no new reply workflow.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: acknowledgements
-- Only own rows.
SELECT acknowledgement_id,title,description,details,status,recorded_at FROM acknowledgements WHERE student_id=:actor_id ORDER BY recorded_at DESC;
