-- 02 profiles and auth. MySQL 8.0.16+; run in order using bootstrap.sql.

-- Student-only profile
-- User role must be student. Category is self-declared, never eligibility. Existing legacy demo data without required geography must be corrected before migration.
CREATE TABLE students (
  student_id BIGINT UNSIGNED NOT NULL,
  section VARCHAR(20) NOT NULL,
  district VARCHAR(100) NOT NULL,
  city VARCHAR(100) NOT NULL,
  front_region VARCHAR(100) NULL,
  self_reported_category ENUM('zonal_winner','national_participant','national_winner') NULL,
  dob DATE NULL,
  gender VARCHAR(30) NULL,
  address TEXT NULL,
  guardian_name VARCHAR(150) NULL,
  guardian_phone VARCHAR(30) NULL,
  school_id BIGINT UNSIGNED NOT NULL,
  standard_id TINYINT UNSIGNED NOT NULL,
  prant_id BIGINT UNSIGNED NOT NULL,
  state_id BIGINT UNSIGNED NULL,
  profile_role ENUM('student','mentor','admin') NOT NULL DEFAULT 'student',
  PRIMARY KEY (student_id),
  FOREIGN KEY (student_id) REFERENCES users (user_id),
  FOREIGN KEY (school_id) REFERENCES schools (school_id),
  FOREIGN KEY (standard_id) REFERENCES standards (standard_id),
  FOREIGN KEY (prant_id) REFERENCES prants (prant_id),
  FOREIGN KEY (state_id) REFERENCES states (state_id),
  FOREIGN KEY (student_id, profile_role) REFERENCES users (user_id, role),
  CHECK (profile_role='student')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Mentor-only profile
-- User role must be mentor. Keep current free-text fields; do not add structured PhD/specialization workflow.
CREATE TABLE mentors (
  mentor_id BIGINT UNSIGNED NOT NULL,
  education VARCHAR(200) NULL,
  institution VARCHAR(200) NULL,
  expertise VARCHAR(255) NULL,
  district VARCHAR(100) NULL,
  city VARCHAR(100) NULL,
  bio TEXT NULL,
  prant_id BIGINT UNSIGNED NULL,
  state_id BIGINT UNSIGNED NULL,
  profile_role ENUM('student','mentor','admin') NOT NULL DEFAULT 'mentor',
  PRIMARY KEY (mentor_id),
  FOREIGN KEY (mentor_id) REFERENCES users (user_id),
  FOREIGN KEY (prant_id) REFERENCES prants (prant_id),
  FOREIGN KEY (state_id) REFERENCES states (state_id),
  FOREIGN KEY (mentor_id, profile_role) REFERENCES users (user_id, role),
  CHECK (profile_role='mentor')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Registration checkbox audit
-- Record accepted document version, not password or form confirmation values.
CREATE TABLE terms_acceptances (
  acceptance_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  terms_version VARCHAR(40) NOT NULL,
  accepted_at DATETIME(6) NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (acceptance_id),
  UNIQUE (user_id, terms_version),
  FOREIGN KEY (user_id) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Sign-in activity required earlier in conversation
-- Last login = latest successful attempted_at; unknown account may have null user. Do not log credentials.
CREATE TABLE login_logs (
  login_log_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  attempted_at DATETIME(6) NOT NULL,
  outcome ENUM('success','failure') NOT NULL,
  requested_role ENUM('student','mentor','admin') NOT NULL,
  failure_code VARCHAR(40) NULL,
  user_id BIGINT UNSIGNED NULL,
  PRIMARY KEY (login_log_id),
  FOREIGN KEY (user_id) REFERENCES users (user_id),
  INDEX (user_id,outcome,attempted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Authenticated web sessions, not mentoring sessions
-- Store hashed opaque tokens only; logout revokes session. Require active account; server decides role and access.
CREATE TABLE auth_sessions (
  session_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  token_hash VARCHAR(255) NOT NULL,
  created_at DATETIME(6) NOT NULL,
  expires_at DATETIME(6) NOT NULL,
  revoked_at DATETIME(6) NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  login_log_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (session_id),
  UNIQUE (token_hash),
  FOREIGN KEY (user_id) REFERENCES users (user_id),
  FOREIGN KEY (login_log_id) REFERENCES login_logs (login_log_id),
  CHECK (expires_at > created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Student settings and user display choices
-- Defaults per UI. Delivery status must not claim email sent unless backend provides delivery.
CREATE TABLE user_preferences (
  user_id BIGINT UNSIGNED NOT NULL,
  language VARCHAR(10) NOT NULL,
  theme ENUM('light','dark','system') NOT NULL,
  email_notifications BOOLEAN NOT NULL,
  assignment_notifications BOOLEAN NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  PRIMARY KEY (user_id),
  FOREIGN KEY (user_id) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Current admin settings switches
-- Singleton row (id=1), restricted admin access. No additional settings system.
CREATE TABLE system_settings (
  settings_id TINYINT NOT NULL,
  email_notifications BOOLEAN NOT NULL,
  system_alerts BOOLEAN NOT NULL,
  maintenance_mode BOOLEAN NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  updated_by BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (settings_id),
  FOREIGN KEY (updated_by) REFERENCES users (user_id),
  CHECK (settings_id=1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
