-- 05 quizzes. MySQL 8.0.16+; run in order using bootstrap.sql.

-- Quiz header
-- Total marks calculated from questions; no duplicative total column.
CREATE TABLE quizzes (
  quiz_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  title VARCHAR(200) NOT NULL,
  due_at DATETIME(6) NOT NULL,
  status ENUM('active','closed','archived') NOT NULL,
  created_at DATETIME(6) NOT NULL,
  mentor_id BIGINT UNSIGNED NOT NULL,
  subject_id BIGINT UNSIGNED NOT NULL,
  standard_id TINYINT UNSIGNED NOT NULL,
  PRIMARY KEY (quiz_id),
  FOREIGN KEY (mentor_id) REFERENCES mentors (mentor_id),
  FOREIGN KEY (subject_id) REFERENCES subjects (subject_id),
  FOREIGN KEY (standard_id) REFERENCES standards (standard_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Class-based quiz recipients
-- Snapshot allocated students in selected class, same policy as assignment recipients.
CREATE TABLE quiz_recipients (
  quiz_id BIGINT UNSIGNED NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  assigned_at DATETIME(6) NOT NULL,
  withdrawn_at DATETIME(6) NULL,
  PRIMARY KEY (quiz_id, student_id),
  FOREIGN KEY (quiz_id) REFERENCES quizzes (quiz_id),
  FOREIGN KEY (student_id) REFERENCES students (student_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Questions in a quiz
-- Positive marks. Freeze question set once submitted attempts exist.
CREATE TABLE quiz_questions (
  question_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  question_text TEXT NOT NULL,
  marks DECIMAL(5,2) NOT NULL,
  display_order INT NOT NULL,
  quiz_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (question_id),
  UNIQUE (quiz_id, display_order),
  UNIQUE (quiz_id, question_id),
  FOREIGN KEY (quiz_id) REFERENCES quizzes (quiz_id),
  CHECK (marks > 0),
  CHECK (display_order >= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Four answer options, including correct choice
-- Exactly 4 options and exactly 1 correct option when published; validate transactionally. Never return correctness before submission.
CREATE TABLE quiz_options (
  option_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  option_text TEXT NOT NULL,
  display_order TINYINT NOT NULL,
  is_correct BOOLEAN NOT NULL,
  question_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (option_id),
  UNIQUE (question_id, display_order),
  UNIQUE (question_id, option_id),
  FOREIGN KEY (question_id) REFERENCES quiz_questions (question_id),
  CHECK (display_order BETWEEN 1 AND 4),
  CHECK (is_correct IN (0,1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Attempt or mentor-entered score
-- Manual score may exist without answers/attempt time. Auto score computed from responses; 0 ≤ score ≤ sum question marks.
CREATE TABLE quiz_attempts (
  attempt_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  attempted_at DATETIME(6) NULL,
  marks_awarded DECIMAL(6,2) NULL,
  score_source ENUM('auto','mentor') NOT NULL,
  graded_at DATETIME(6) NULL,
  quiz_id BIGINT UNSIGNED NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  graded_by BIGINT UNSIGNED NULL,
  PRIMARY KEY (attempt_id),
  UNIQUE (quiz_id, student_id),
  UNIQUE (quiz_id, attempt_id),
  FOREIGN KEY (quiz_id, student_id) REFERENCES quiz_recipients (quiz_id, student_id),
  FOREIGN KEY (graded_by) REFERENCES mentors (mentor_id),
  CHECK (marks_awarded IS NULL OR marks_awarded >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Selected choice for each question
-- Composite FKs guarantee answer belongs to same quiz and selected option belongs to question. Store only answered questions.
CREATE TABLE quiz_answers (
  attempt_id BIGINT UNSIGNED NOT NULL,
  question_id BIGINT UNSIGNED NOT NULL,
  quiz_id BIGINT UNSIGNED NOT NULL,
  option_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (attempt_id, question_id),
  FOREIGN KEY (quiz_id, attempt_id) REFERENCES quiz_attempts (quiz_id, attempt_id),
  FOREIGN KEY (quiz_id, question_id) REFERENCES quiz_questions (quiz_id, question_id),
  FOREIGN KEY (question_id, option_id) REFERENCES quiz_options (question_id, option_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
