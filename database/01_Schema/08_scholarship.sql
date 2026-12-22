-- 08 scholarship. MySQL 8.0.16+; run in order using bootstrap.sql.

-- Annual competition identity
-- Year/cohort identifier for scholarship; not an alumni module. Confirm naming and dates.
CREATE TABLE vvm_cycles (
  cycle_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  year_label VARCHAR(20) NOT NULL,
  starts_on DATE NULL,
  ends_on DATE NULL,
  PRIMARY KEY (cycle_id),
  UNIQUE (year_label),
  CHECK (ends_on IS NULL OR starts_on IS NULL OR ends_on >= starts_on)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Authoritative student competition record
-- Import only authorized records. Preserve competition class independently of later profile changes. Confirm one record/student/cycle assumption.
CREATE TABLE vvm_participations (
  participation_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  official_reference VARCHAR(120) NOT NULL,
  is_national_participant BOOLEAN NOT NULL,
  verification_status ENUM('pending','verified','rejected') NOT NULL,
  verified_at DATETIME(6) NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  cycle_id BIGINT UNSIGNED NOT NULL,
  standard_id TINYINT UNSIGNED NOT NULL,
  verified_by BIGINT UNSIGNED NULL,
  PRIMARY KEY (participation_id),
  UNIQUE (student_id, cycle_id),
  UNIQUE (participation_id, cycle_id, standard_id),
  FOREIGN KEY (student_id) REFERENCES students (student_id),
  FOREIGN KEY (cycle_id) REFERENCES vvm_cycles (cycle_id),
  FOREIGN KEY (standard_id) REFERENCES standards (standard_id),
  FOREIGN KEY (verified_by) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- National winner subtype and official class rank
-- Rank strictly 1–3; at most 18 verified places per cycle. Only verified national-participant record may activate winner eligibility. Composite FK prevents mismatched year/class; no duplicate name/email.
CREATE TABLE national_winners (
  participation_id BIGINT UNSIGNED NOT NULL,
  cycle_id BIGINT UNSIGNED NOT NULL,
  standard_id TINYINT UNSIGNED NOT NULL,
  national_rank TINYINT UNSIGNED NOT NULL,
  declared_on DATE NOT NULL,
  PRIMARY KEY (participation_id),
  UNIQUE (cycle_id, standard_id, national_rank),
  FOREIGN KEY (participation_id, cycle_id, standard_id) REFERENCES vvm_participations (participation_id, cycle_id, standard_id),
  CHECK (national_rank BETWEEN 1 AND 3)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Zonal winner subtype
-- Zone identifier from VVM; do not assume zone equals Prant. Zonal winner alone is not eligible for current national scholarship; can coexist with national status.
CREATE TABLE zonal_winners (
  participation_id BIGINT UNSIGNED NOT NULL,
  zone_code VARCHAR(80) NOT NULL,
  zonal_rank INT NULL,
  declared_on DATE NOT NULL,
  PRIMARY KEY (participation_id),
  FOREIGN KEY (participation_id) REFERENCES vvm_participations (participation_id),
  CHECK (zonal_rank IS NULL OR zonal_rank > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Current admin scholarship cards and real program
-- Real program uses INR 2000 monthly and cycle, national_winner. Generic demo cards are not authorized scholarships; do not seed as real or enable others without approval.
CREATE TABLE scholarship_programs (
  program_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  program_code VARCHAR(40) NOT NULL,
  title VARCHAR(200) NOT NULL,
  eligibility_text TEXT NOT NULL,
  monthly_amount DECIMAL(12,2) NULL,
  listed_amount DECIMAL(12,2) NULL,
  currency CHAR(3) NOT NULL,
  deadline DATE NULL,
  status ENUM('open','closed') NOT NULL,
  eligibility_type ENUM('national_winner','other') NOT NULL,
  created_at DATETIME(6) NOT NULL,
  cycle_id BIGINT UNSIGNED NULL,
  PRIMARY KEY (program_id),
  UNIQUE (program_code),
  FOREIGN KEY (cycle_id) REFERENCES vvm_cycles (cycle_id),
  CHECK (monthly_amount IS NULL OR monthly_amount > 0),
  CHECK (listed_amount IS NULL OR listed_amount > 0),
  CHECK ((eligibility_type <> 'national_winner' OR (cycle_id IS NOT NULL AND monthly_amount IS NOT NULL AND currency='INR')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Current application / admin decision screen
-- Only approved eligibility route; if VVM national award automatic, no application needed. An approved application alone does not authorize payment.
CREATE TABLE scholarship_applications (
  application_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  applied_at DATETIME(6) NOT NULL,
  status ENUM('pending','approved','rejected') NOT NULL,
  reviewed_at DATETIME(6) NULL,
  review_note TEXT NULL,
  program_id BIGINT UNSIGNED NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  reviewed_by BIGINT UNSIGNED NULL,
  PRIMARY KEY (application_id),
  UNIQUE (program_id, student_id),
  FOREIGN KEY (program_id) REFERENCES scholarship_programs (program_id),
  FOREIGN KEY (student_id) REFERENCES students (student_id),
  FOREIGN KEY (reviewed_by) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Eligibility flag / amount for verified national winner
-- Backend verifies program cycle = winner cycle, underlying verified record, and current approved amount. Derive student via participation; no duplicate student FK. Status is entitlement flag, not monthly release.
CREATE TABLE scholarship_awards (
  award_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  monthly_amount DECIMAL(12,2) NOT NULL,
  starts_on DATE NOT NULL,
  ends_on DATE NULL,
  status ENUM('active','held','ended') NOT NULL,
  authorized_at DATETIME(6) NOT NULL,
  program_id BIGINT UNSIGNED NOT NULL,
  winner_participation_id BIGINT UNSIGNED NOT NULL,
  authorized_by BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (award_id),
  UNIQUE (program_id, winner_participation_id),
  FOREIGN KEY (program_id) REFERENCES scholarship_programs (program_id),
  FOREIGN KEY (winner_participation_id) REFERENCES national_winners (participation_id),
  FOREIGN KEY (authorized_by) REFERENCES users (user_id),
  CHECK (monthly_amount > 0),
  CHECK (ends_on IS NULL OR ends_on >= starts_on)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- One monthly obligation/status per award
-- First day of month; amount snapshot. Approval requires official award active and verified timely mandatory work. Do not auto-release on an empty task set unless Sir authorizes.
CREATE TABLE scholarship_months (
  month_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  period_start DATE NOT NULL,
  amount_due DECIMAL(12,2) NOT NULL,
  status ENUM('pending','held','approved','paid') NOT NULL,
  assessed_at DATETIME(6) NULL,
  reviewed_at DATETIME(6) NULL,
  hold_reason VARCHAR(255) NULL,
  award_id BIGINT UNSIGNED NOT NULL,
  reviewed_by BIGINT UNSIGNED NULL,
  PRIMARY KEY (month_id),
  UNIQUE (award_id, period_start),
  FOREIGN KEY (award_id) REFERENCES scholarship_awards (award_id),
  FOREIGN KEY (reviewed_by) REFERENCES users (user_id),
  CHECK (DAY(period_start)=1),
  CHECK (amount_due > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Mandatory assignment evidence for monthly check
-- Verify assignment recipient and submission belong to award student. Snapshot deadlines and submission evidence before approval, lock evidence once approved; correct via authorized review not overwrite.
CREATE TABLE scholarship_month_assignments (
  month_id BIGINT UNSIGNED NOT NULL,
  assignment_id BIGINT UNSIGNED NOT NULL,
  deadline_snapshot DATETIME(6) NOT NULL,
  submitted_at_snapshot DATETIME(6) NULL,
  met_requirement BOOLEAN NOT NULL,
  checked_at DATETIME(6) NOT NULL,
  submission_id BIGINT UNSIGNED NULL,
  PRIMARY KEY (month_id, assignment_id),
  FOREIGN KEY (month_id) REFERENCES scholarship_months (month_id),
  FOREIGN KEY (assignment_id) REFERENCES assignments (assignment_id),
  FOREIGN KEY (submission_id) REFERENCES submissions (submission_id),
  CHECK (met_requirement IN (0,1)),
  CHECK (met_requirement=0 OR (submission_id IS NOT NULL AND submitted_at_snapshot IS NOT NULL AND submitted_at_snapshot <= deadline_snapshot))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Restricted beneficiary payment profile
-- Only approved finance/admin workflow may access. Full account and routing details go in a secure vault/payment-provider record if approved, not normal profile/queries; no passwords, PINs, card data or actual banking information in Git/test data. Safe masked display only. Student beneficiary/guardian handling must be approved.
CREATE TABLE bank_details (
  bank_detail_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  payment_profile_ref VARCHAR(255) NOT NULL,
  bank_name VARCHAR(120) NULL,
  account_last4 CHAR(4) NULL,
  masked_holder_name VARCHAR(120) NULL,
  verification_status ENUM('pending','verified','rejected') NOT NULL,
  created_at DATETIME(6) NOT NULL,
  verified_at DATETIME(6) NULL,
  revoked_at DATETIME(6) NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  verified_by BIGINT UNSIGNED NULL,
  PRIMARY KEY (bank_detail_id),
  UNIQUE (payment_profile_ref),
  FOREIGN KEY (student_id) REFERENCES students (student_id),
  FOREIGN KEY (verified_by) REFERENCES users (user_id),
  CHECK (account_last4 IS NULL OR account_last4 REGEXP '^[0-9]{4}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Monthly disbursement attempt and recorded receipt
-- Records only, not money transfer instructions. Validate bank student = award participant student; verified/non-revoked bank record, approved month, correct amount. Lock month; allow retry after failure without duplicate success. Paid only after independently verified settlement. No secret bank details in reports.
CREATE TABLE scholarship_transactions (
  transaction_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  idempotency_key VARCHAR(120) NOT NULL,
  external_reference VARCHAR(150) NULL,
  amount DECIMAL(12,2) NOT NULL,
  currency CHAR(3) NOT NULL,
  status ENUM('pending','processing','success','failed','reversed') NOT NULL,
  recorded_at DATETIME(6) NOT NULL,
  settled_at DATETIME(6) NULL,
  failure_reason VARCHAR(255) NULL,
  month_id BIGINT UNSIGNED NOT NULL,
  bank_detail_id BIGINT UNSIGNED NOT NULL,
  recorded_by BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (transaction_id),
  UNIQUE (idempotency_key),
  UNIQUE (external_reference),
  FOREIGN KEY (month_id) REFERENCES scholarship_months (month_id),
  FOREIGN KEY (bank_detail_id) REFERENCES bank_details (bank_detail_id),
  FOREIGN KEY (recorded_by) REFERENCES users (user_id),
  CHECK (amount > 0),
  CHECK ((status NOT IN ('success','reversed') OR (settled_at IS NOT NULL AND external_reference IS NOT NULL))),
  successful_month BIGINT UNSIGNED GENERATED ALWAYS AS (CASE WHEN status='success' THEN month_id ELSE NULL END) STORED,
  UNIQUE (successful_month),
  INDEX (month_id,status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
