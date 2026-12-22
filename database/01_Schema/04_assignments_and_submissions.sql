-- 04 assignments and submissions. MySQL 8.0.16+; run in order using bootstrap.sql.

-- Mentor-created assignments/worksheets
-- UI default 10, confirm whether enforce fixed 10 before changing behavior. Only creator can modify; archive rather than delete evaluated history. Mandatory flag is scholarship exception.
CREATE TABLE assignments (
  assignment_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  title VARCHAR(200) NOT NULL,
  description TEXT NOT NULL,
  due_at DATETIME(6) NOT NULL,
  max_marks DECIMAL(5,2) NOT NULL,
  status ENUM('active','closed','archived') NOT NULL,
  created_at DATETIME(6) NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  mandatory_for_scholarship BOOLEAN NOT NULL DEFAULT FALSE,
  mentor_id BIGINT UNSIGNED NOT NULL,
  subject_id BIGINT UNSIGNED NOT NULL,
  standard_id TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (assignment_id),
  FOREIGN KEY (mentor_id) REFERENCES mentors (mentor_id),
  FOREIGN KEY (subject_id) REFERENCES subjects (subject_id),
  FOREIGN KEY (standard_id) REFERENCES standards (standard_id),
  CHECK (max_marks > 0),
  INDEX (mentor_id,standard_id,status,due_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Snapshot of class-based assigned students
-- Populate from active allocated students of selected standard; each assignment/student unique. Retain prior recipients when allocations change. New-mentee backfill policy pending.
CREATE TABLE assignment_recipients (
  assignment_id BIGINT UNSIGNED NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  assigned_at DATETIME(6) NOT NULL,
  withdrawn_at DATETIME(6) NULL,
  PRIMARY KEY (assignment_id, student_id),
  FOREIGN KEY (assignment_id) REFERENCES assignments (assignment_id),
  FOREIGN KEY (student_id) REFERENCES students (student_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Multiple worksheet or reference attachments
-- Only creator attaches; shared files remain authorized by assignment recipients.
CREATE TABLE assignment_files (
  assignment_id BIGINT UNSIGNED NOT NULL,
  file_id BIGINT UNSIGNED NOT NULL,
  display_order INT NOT NULL,
  PRIMARY KEY (assignment_id, file_id),
  FOREIGN KEY (assignment_id) REFERENCES assignments (assignment_id),
  FOREIGN KEY (file_id) REFERENCES files (file_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Student answer and submitted timestamp
-- One current submission per recipient matches UI. Record first submission separately for scholarship timeliness. A resubmission invalidates prior evaluation atomically; preserve payment evidence after approval. Require text or an attachment.
CREATE TABLE submissions (
  submission_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  answer TEXT NULL,
  submitted_at DATETIME(6) NOT NULL,
  first_submitted_at DATETIME(6) NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  assignment_id BIGINT UNSIGNED NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (submission_id),
  UNIQUE (assignment_id, student_id),
  FOREIGN KEY (assignment_id, student_id) REFERENCES assignment_recipients (assignment_id, student_id),
  CHECK (first_submitted_at <= submitted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Multiple uploaded answer files
-- Private access for submitting student, authorized evaluator and authorized admin.
CREATE TABLE submission_files (
  submission_id BIGINT UNSIGNED NOT NULL,
  file_id BIGINT UNSIGNED NOT NULL,
  display_order INT NOT NULL,
  PRIMARY KEY (submission_id, file_id),
  FOREIGN KEY (submission_id) REFERENCES submissions (submission_id),
  FOREIGN KEY (file_id) REFERENCES files (file_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Current marks and feedback
-- 0 ≤ marks ≤ assignment.max_marks; enforce in server transaction. Missing evaluation means under review; marks=0 is a valid grade. No extra discretion, approval or satisfaction workflow.
CREATE TABLE evaluations (
  evaluation_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  marks DECIMAL(5,2) NOT NULL,
  feedback TEXT NULL,
  graded_at DATETIME(6) NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  submission_id BIGINT UNSIGNED NOT NULL,
  evaluator_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (evaluation_id),
  UNIQUE (submission_id),
  FOREIGN KEY (submission_id) REFERENCES submissions (submission_id),
  FOREIGN KEY (evaluator_id) REFERENCES mentors (mentor_id),
  CHECK (marks >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
