-- Scholarship: Finance-authorized admin only; verified official records, not portal rank.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: create_cycle
-- Official cycle only.
INSERT INTO vvm_cycles(year_label,starts_on,ends_on) VALUES(:year_label,:starts_on,:ends_on);

-- name: record_participation
-- Verify supplied official source before setting verified; no self-reported eligibility.
INSERT INTO vvm_participations(student_id,cycle_id,standard_id,official_reference,is_national_participant,verification_status,verified_by,verified_at) VALUES(:student_id,:cycle_id,:standard_id,:official_reference,:national_participant,'verified',:actor_id,UTC_TIMESTAMP(6));

-- name: national_winner
-- Official verified participant, unique class top three; lock participation.
INSERT INTO national_winners(participation_id,cycle_id,standard_id,national_rank,declared_on) SELECT participation_id,cycle_id,standard_id,:rank,:declared_on FROM vvm_participations WHERE participation_id=:participation_id AND verification_status='verified' AND is_national_participant=1;

-- name: zonal_winner
-- Official verified participation, separate zone.
INSERT INTO zonal_winners(participation_id,zone_code,zonal_rank,declared_on) SELECT participation_id,:zone_code,:zonal_rank,:declared_on FROM vvm_participations WHERE participation_id=:participation_id AND verification_status='verified';

-- name: winner_list
-- Official categories independent of leaderboard.
SELECT p.participation_id,p.student_id,p.cycle_id,p.standard_id,p.verification_status,n.national_rank,z.zone_code,z.zonal_rank FROM vvm_participations p LEFT JOIN national_winners n USING(participation_id) LEFT JOIN zonal_winners z USING(participation_id) WHERE p.cycle_id=:cycle_id AND (n.participation_id IS NOT NULL OR z.participation_id IS NOT NULL);
