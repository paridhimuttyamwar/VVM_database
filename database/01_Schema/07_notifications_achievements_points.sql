-- 07 notifications achievements points. MySQL 8.0.16+; run in order using bootstrap.sql.

-- Admin’s announcement list
-- Admin only; publish to current target users. Only current broadcast audience types.
CREATE TABLE announcements (
  announcement_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  title VARCHAR(200) NOT NULL,
  message TEXT NOT NULL,
  audience ENUM('students','mentors','all') NOT NULL,
  status ENUM('draft','published') NOT NULL,
  created_at DATETIME(6) NOT NULL,
  published_at DATETIME(6) NULL,
  created_by BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (announcement_id),
  FOREIGN KEY (created_by) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Shared event message
-- One notification event may have many recipients; safe internal route only. Event key unique for idempotent generation.
CREATE TABLE notifications (
  notification_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  event_key VARCHAR(190) NOT NULL,
  title VARCHAR(200) NOT NULL,
  message TEXT NOT NULL,
  type VARCHAR(50) NOT NULL,
  route VARCHAR(255) NULL,
  created_at DATETIME(6) NOT NULL,
  announcement_id BIGINT UNSIGNED NULL,
  created_by BIGINT UNSIGNED NULL,
  PRIMARY KEY (notification_id),
  UNIQUE (event_key),
  FOREIGN KEY (announcement_id) REFERENCES announcements (announcement_id),
  FOREIGN KEY (created_by) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Each user’s read state
-- Unread = read_at NULL. Only recipient may mark read. Admin bell uses same model.
CREATE TABLE notification_recipients (
  notification_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  delivered_at DATETIME(6) NOT NULL,
  read_at DATETIME(6) NULL,
  PRIMARY KEY (notification_id, user_id),
  FOREIGN KEY (notification_id) REFERENCES notifications (notification_id),
  FOREIGN KEY (user_id) REFERENCES users (user_id),
  INDEX (user_id,read_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Existing student acknowledgement list prototype
-- Use system-recorded receipt/resolution for current list; verify linked record belongs to student. Do not build Received/Understood/Query workflow. Demo semester acknowledgement not proof of real results.
CREATE TABLE acknowledgements (
  acknowledgement_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  title VARCHAR(200) NOT NULL,
  description VARCHAR(255) NOT NULL,
  details TEXT NOT NULL,
  status ENUM('acknowledged','pending') NOT NULL,
  recorded_at DATETIME(6) NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  submission_id BIGINT UNSIGNED NULL,
  query_id BIGINT UNSIGNED NULL,
  PRIMARY KEY (acknowledgement_id),
  FOREIGN KEY (student_id) REFERENCES students (student_id),
  FOREIGN KEY (submission_id) REFERENCES submissions (submission_id),
  FOREIGN KEY (query_id) REFERENCES student_queries (query_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Admin achievements and certificate records
-- Existing admin list/add/view only; use student FK not name text. No separate certificate generation or showcase scope.
CREATE TABLE achievements (
  achievement_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  title VARCHAR(200) NOT NULL,
  type ENUM('achievement','certificate') NOT NULL,
  achievement_date DATE NOT NULL,
  status ENUM('pending','verified') NOT NULL,
  verified_at DATETIME(6) NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  created_by BIGINT UNSIGNED NOT NULL,
  verified_by BIGINT UNSIGNED NULL,
  PRIMARY KEY (achievement_id),
  FOREIGN KEY (student_id) REFERENCES students (student_id),
  FOREIGN KEY (created_by) REFERENCES users (user_id),
  FOREIGN KEY (verified_by) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Current five leaderboard categories
-- Nonnegative; source demo totals are not official records. Rank derived from SUM(points); point award policy not finalized. Do not program automatic awarded points yet.
CREATE TABLE student_points (
  student_id BIGINT UNSIGNED NOT NULL,
  category ENUM('assignments','achievements','participation','academics','mentor') NOT NULL,
  points DECIMAL(10,2) NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  PRIMARY KEY (student_id, category),
  FOREIGN KEY (student_id) REFERENCES students (student_id),
  CHECK (points >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
