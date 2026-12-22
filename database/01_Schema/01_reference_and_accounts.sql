-- 01 reference and accounts. MySQL 8.0.16+; run in order using bootstrap.sql.

-- Reference list for the existing state dropdown
-- Official state/UT naming; state selection optional where shown.
CREATE TABLE states (
  state_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  PRIMARY KEY (state_id),
  UNIQUE (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- VVM Prant selection and regional filtering
-- Seed the 38 currently listed options from the frontend after VVM verifies labels. Prant is not the same as state; do not assume a district mapping.
CREATE TABLE prants (
  prant_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(120) NOT NULL,
  PRIMARY KEY (prant_id),
  UNIQUE (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- School dropdown and school-based rank
-- Other school entry resolves to a normalized school record; avoid merging unrelated schools with the same name.
CREATE TABLE schools (
  school_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(200) NOT NULL,
  city VARCHAR(100) NULL,
  PRIMARY KEY (school_id),
  UNIQUE (name, city)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Class 6 to 11
-- Seed 6, 7, 8, 9, 10, 11; check range. No semester table.
CREATE TABLE standards (
  standard_id TINYINT UNSIGNED NOT NULL,
  label VARCHAR(30) NOT NULL,
  PRIMARY KEY (standard_id),
  CHECK (standard_id BETWEEN 6 AND 11)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Assignments, quizzes, resources and queries share subject labels
-- Normalize labels/case and aliases on entry (e.g. Maths); seed actual approved subjects.
CREATE TABLE subjects (
  subject_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  PRIMARY KEY (subject_id),
  UNIQUE (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Common account details for Students, Mentors and Admins
-- Public ID = displayed Student/Staff/Admin ID; immutable user_id used in joins. Normalize email/ID uniqueness; never store plain or confirm password. One role only as current UI.
CREATE TABLE users (
  user_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  public_id VARCHAR(40) NOT NULL,
  role ENUM('student','mentor','admin') NOT NULL,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(254) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  phone VARCHAR(30) NULL,
  status ENUM('active','inactive') NOT NULL,
  created_at DATETIME(6) NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  deactivated_at DATETIME(6) NULL,
  photo_file_id BIGINT UNSIGNED NULL,
  PRIMARY KEY (user_id),
  UNIQUE (email),
  UNIQUE (public_id),
  UNIQUE (user_id, role),
  CHECK ((status='inactive') = (deactivated_at IS NOT NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Metadata for secure stored attachments and photos
-- Store bytes privately outside MySQL; validate size/type, scan, authorize download. No public unrestricted URLs. files is created after users; add users.photo_file_id FK later.
CREATE TABLE files (
  file_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  storage_key VARCHAR(255) NOT NULL,
  original_name VARCHAR(255) NOT NULL,
  mime_type VARCHAR(100) NOT NULL,
  size_bytes BIGINT UNSIGNED NOT NULL,
  created_at DATETIME(6) NOT NULL,
  uploader_user_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (file_id),
  UNIQUE (storage_key),
  FOREIGN KEY (uploader_user_id) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
ALTER TABLE users ADD CONSTRAINT fk_users_photo FOREIGN KEY (photo_file_id) REFERENCES files(file_id);
