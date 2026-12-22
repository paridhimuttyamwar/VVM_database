-- 06 resources queries sessions. MySQL 8.0.16+; run in order using bootstrap.sql.

-- Mentor and admin resource library
-- Mentor requires class; admin resource may be shared across classes. Require URL, file or text. Use authorized uploader role; published only for eligible learners. No bookmarks.
CREATE TABLE resources (
  resource_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  title VARCHAR(200) NOT NULL,
  description TEXT NULL,
  type ENUM('pdf','document','video','link','notes') NOT NULL,
  duration VARCHAR(40) NULL,
  text_content TEXT NULL,
  external_url VARCHAR(2048) NULL,
  status ENUM('draft','published','archived') NOT NULL,
  created_at DATETIME(6) NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  uploaded_by BIGINT UNSIGNED NOT NULL,
  subject_id BIGINT UNSIGNED NOT NULL,
  standard_id TINYINT UNSIGNED NULL,
  file_id BIGINT UNSIGNED NULL,
  PRIMARY KEY (resource_id),
  FOREIGN KEY (uploaded_by) REFERENCES users (user_id),
  FOREIGN KEY (subject_id) REFERENCES subjects (subject_id),
  FOREIGN KEY (standard_id) REFERENCES standards (standard_id),
  FOREIGN KEY (file_id) REFERENCES files (file_id),
  CHECK (file_id IS NOT NULL OR external_url IS NOT NULL OR text_content IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Existing one-question / one-response workflow
-- Pending when response NULL, Answered otherwise. Current assigned mentor may respond; store actual responder. No threaded replies or attachments.
CREATE TABLE student_queries (
  query_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  query_code VARCHAR(40) NOT NULL,
  title VARCHAR(200) NOT NULL,
  description TEXT NOT NULL,
  created_at DATETIME(6) NOT NULL,
  response TEXT NULL,
  responded_at DATETIME(6) NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  subject_id BIGINT UNSIGNED NOT NULL,
  responded_by BIGINT UNSIGNED NULL,
  PRIMARY KEY (query_id),
  UNIQUE (query_code),
  FOREIGN KEY (student_id) REFERENCES students (student_id),
  FOREIGN KEY (subject_id) REFERENCES subjects (subject_id),
  FOREIGN KEY (responded_by) REFERENCES mentors (mentor_id),
  CHECK ((response IS NULL AND responded_by IS NULL AND responded_at IS NULL) OR (response IS NOT NULL AND responded_by IS NOT NULL AND responded_at IS NOT NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Upcoming mentoring sessions
-- NULL class = all currently assigned students. Filter upcoming and active; canceled excluded. Meeting link only available to authorized participants.
CREATE TABLE mentoring_sessions (
  mentoring_session_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  title VARCHAR(200) NOT NULL,
  starts_at DATETIME(6) NOT NULL,
  meeting_url VARCHAR(2048) NOT NULL,
  agenda TEXT NULL,
  created_at DATETIME(6) NOT NULL,
  status ENUM('scheduled','cancelled') NOT NULL,
  mentor_id BIGINT UNSIGNED NOT NULL,
  standard_id TINYINT UNSIGNED NULL,
  PRIMARY KEY (mentoring_session_id),
  FOREIGN KEY (mentor_id) REFERENCES mentors (mentor_id),
  FOREIGN KEY (standard_id) REFERENCES standards (standard_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
