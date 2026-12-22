-- 03 mentor allocation. MySQL 8.0.16+; run in order using bootstrap.sql.

-- Many-to-many student-to-mentor mapping
-- Active = ended_at IS NULL. Prevent duplicate active pair using transaction/unique generated active key; changing allocation ends row, preserves work. No new reassignment-history screen or subject allocations. Current UI allows multiple; cap of two is not enforced until instructed.
CREATE TABLE mentor_assignments (
  allocation_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  assigned_at DATETIME(6) NOT NULL,
  ended_at DATETIME(6) NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  mentor_id BIGINT UNSIGNED NOT NULL,
  assigned_by BIGINT UNSIGNED NULL,
  PRIMARY KEY (allocation_id),
  FOREIGN KEY (student_id) REFERENCES students (student_id),
  FOREIGN KEY (mentor_id) REFERENCES mentors (mentor_id),
  FOREIGN KEY (assigned_by) REFERENCES users (user_id),
  CHECK (ended_at IS NULL OR ended_at >= assigned_at),
  active_pair TINYINT GENERATED ALWAYS AS (CASE WHEN ended_at IS NULL THEN 1 ELSE NULL END) STORED,
  UNIQUE (student_id, mentor_id, active_pair),
  INDEX (mentor_id,ended_at,student_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
