# Table and attribute dictionary

This is extracted from the implemented v001 SQL. SQL files are authoritative. PK identifies each row, FK refers to an existing row, UQ prevents duplicates. All non-nullable fields use NOT NULL, nullable fields use NULL. Default is absent unless shown. InnoDB creates needed FK indexes; explicit additional indexes are included in the definitions. All references default to RESTRICT/NO ACTION; no cascade deletions.

## 01 reference and accounts

Source: `database/01_Schema/01_reference_and_accounts.sql`.

### states

Reference list for the existing state dropdown

Official state/UT naming; state selection optional where shown.

Exact columns, data types and key/validation constraints:


```sql
  state_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  PRIMARY KEY (state_id),
  UNIQUE (name)
```

### prants

VVM Prant selection and regional filtering

Seed the 38 currently listed options from the frontend after VVM verifies labels. Prant is not the same as state; do not assume a district mapping.

Exact columns, data types and key/validation constraints:


```sql
  prant_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(120) NOT NULL,
  PRIMARY KEY (prant_id),
  UNIQUE (name)
```

### schools

School dropdown and school-based rank

Other school entry resolves to a normalized school record; avoid merging unrelated schools with the same name.

Exact columns, data types and key/validation constraints:


```sql
  school_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(200) NOT NULL,
  city VARCHAR(100) NULL,
  PRIMARY KEY (school_id),
  UNIQUE (name, city)
```

### standards

Class 6 to 11

Seed 6, 7, 8, 9, 10, 11; check range. No semester table.

Exact columns, data types and key/validation constraints:


```sql
  standard_id TINYINT UNSIGNED NOT NULL,
  label VARCHAR(30) NOT NULL,
  PRIMARY KEY (standard_id),
  CHECK (standard_id BETWEEN 6 AND 11)
```

### subjects

Assignments, quizzes, resources and queries share subject labels

Normalize labels/case and aliases on entry (e.g. Maths); seed actual approved subjects.

Exact columns, data types and key/validation constraints:


```sql
  subject_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  PRIMARY KEY (subject_id),
  UNIQUE (name)
```

### users

Common account details for Students, Mentors and Admins

Public ID = displayed Student/Staff/Admin ID; immutable user_id used in joins. Normalize email/ID uniqueness; never store plain or confirm password. One role only as current UI.

Exact columns, data types and key/validation constraints:


```sql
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
```

Circular photo reference is added after files exists: users.photo_file_id → files.file_id. Role is constrained by profile composite FK.

### files

Metadata for secure stored attachments and photos

Store bytes privately outside MySQL; validate size/type, scan, authorize download. No public unrestricted URLs. files is created after users; add users.photo_file_id FK later.

Exact columns, data types and key/validation constraints:


```sql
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
```

## 02 profiles and auth

Source: `database/01_Schema/02_profiles_and_auth.sql`.

### students

Student-only profile

User role must be student. Category is self-declared, never eligibility. Existing legacy demo data without required geography must be corrected before migration.

Exact columns, data types and key/validation constraints:


```sql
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
```

### mentors

Mentor-only profile

User role must be mentor. Keep current free-text fields; do not add structured PhD/specialization workflow.

Exact columns, data types and key/validation constraints:


```sql
  mentor_id BIGINT UNSIGNED NOT NULL,
  education VARCHAR(200) NULL,
  institution VARCHAR(200) NULL,
  expertise VARCHAR(255) NULL,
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
```

### terms_acceptances

Registration checkbox audit

Record accepted document version, not password or form confirmation values.

Exact columns, data types and key/validation constraints:


```sql
  acceptance_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  terms_version VARCHAR(40) NOT NULL,
  accepted_at DATETIME(6) NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (acceptance_id),
  UNIQUE (user_id, terms_version),
  FOREIGN KEY (user_id) REFERENCES users (user_id)
```

### login_logs

Sign-in activity required earlier in conversation

Last login = latest successful attempted_at; unknown account may have null user. Do not log credentials.

Exact columns, data types and key/validation constraints:


```sql
  login_log_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  attempted_at DATETIME(6) NOT NULL,
  outcome ENUM('success','failure') NOT NULL,
  requested_role ENUM('student','mentor','admin') NOT NULL,
  failure_code VARCHAR(40) NULL,
  user_id BIGINT UNSIGNED NULL,
  PRIMARY KEY (login_log_id),
  FOREIGN KEY (user_id) REFERENCES users (user_id),
  INDEX (user_id,outcome,attempted_at)
```

### auth_sessions

Authenticated web sessions, not mentoring sessions

Store hashed opaque tokens only; logout revokes session. Require active account; server decides role and access.

Exact columns, data types and key/validation constraints:


```sql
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
```

### user_preferences

Student settings and user display choices

Defaults per UI. Delivery status must not claim email sent unless backend provides delivery.

Exact columns, data types and key/validation constraints:


```sql
  user_id BIGINT UNSIGNED NOT NULL,
  language VARCHAR(10) NOT NULL,
  theme ENUM('light','dark','system') NOT NULL,
  email_notifications BOOLEAN NOT NULL,
  assignment_notifications BOOLEAN NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  PRIMARY KEY (user_id),
  FOREIGN KEY (user_id) REFERENCES users (user_id)
```

### system_settings

Current admin settings switches

Singleton row (id=1), restricted admin access. No additional settings system.

Exact columns, data types and key/validation constraints:


```sql
  settings_id TINYINT NOT NULL,
  email_notifications BOOLEAN NOT NULL,
  system_alerts BOOLEAN NOT NULL,
  maintenance_mode BOOLEAN NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  updated_by BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (settings_id),
  FOREIGN KEY (updated_by) REFERENCES users (user_id),
  CHECK (settings_id=1)
```

## 03 mentor allocation

Source: `database/01_Schema/03_mentor_allocation.sql`.

### mentor_assignments

Many-to-many student-to-mentor mapping

Active = ended_at IS NULL. Prevent duplicate active pair using transaction/unique generated active key; changing allocation ends row, preserves work. No new reassignment-history screen or subject allocations. Current UI allows multiple; cap of two is not enforced until instructed.

Exact columns, data types and key/validation constraints:


```sql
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
```

## 04 assignments and submissions

Source: `database/01_Schema/04_assignments_and_submissions.sql`.

### assignments

Mentor-created assignments/worksheets

UI default 10, confirm whether enforce fixed 10 before changing behavior. Only creator can modify; archive rather than delete evaluated history. Mandatory flag is scholarship exception.

Exact columns, data types and key/validation constraints:


```sql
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
```

### assignment_recipients

Snapshot of class-based assigned students

Populate from active allocated students of selected standard; each assignment/student unique. Retain prior recipients when allocations change. New-mentee backfill policy pending.

Exact columns, data types and key/validation constraints:


```sql
  assignment_id BIGINT UNSIGNED NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  assigned_at DATETIME(6) NOT NULL,
  withdrawn_at DATETIME(6) NULL,
  PRIMARY KEY (assignment_id, student_id),
  FOREIGN KEY (assignment_id) REFERENCES assignments (assignment_id),
  FOREIGN KEY (student_id) REFERENCES students (student_id)
```

### assignment_files

Multiple worksheet or reference attachments

Only creator attaches; shared files remain authorized by assignment recipients.

Exact columns, data types and key/validation constraints:


```sql
  assignment_id BIGINT UNSIGNED NOT NULL,
  file_id BIGINT UNSIGNED NOT NULL,
  display_order INT NOT NULL,
  PRIMARY KEY (assignment_id, file_id),
  FOREIGN KEY (assignment_id) REFERENCES assignments (assignment_id),
  FOREIGN KEY (file_id) REFERENCES files (file_id)
```

### submissions

Student answer and submitted timestamp

One current submission per recipient matches UI. Record first submission separately for scholarship timeliness. A resubmission invalidates prior evaluation atomically; preserve payment evidence after approval. Require text or an attachment.

Exact columns, data types and key/validation constraints:


```sql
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
```

### submission_files

Multiple uploaded answer files

Private access for submitting student, authorized evaluator and authorized admin.

Exact columns, data types and key/validation constraints:


```sql
  submission_id BIGINT UNSIGNED NOT NULL,
  file_id BIGINT UNSIGNED NOT NULL,
  display_order INT NOT NULL,
  PRIMARY KEY (submission_id, file_id),
  FOREIGN KEY (submission_id) REFERENCES submissions (submission_id),
  FOREIGN KEY (file_id) REFERENCES files (file_id)
```

### evaluations

Current marks and feedback

0 ≤ marks ≤ assignment.max_marks; enforce in server transaction. Missing evaluation means under review; marks=0 is a valid grade. No extra discretion, approval or satisfaction workflow.

Exact columns, data types and key/validation constraints:


```sql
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
```

## 05 quizzes

Source: `database/01_Schema/05_quizzes.sql`.

### quizzes

Quiz header

Total marks calculated from questions; no duplicative total column.

Exact columns, data types and key/validation constraints:


```sql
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
```

### quiz_recipients

Class-based quiz recipients

Snapshot allocated students in selected class, same policy as assignment recipients.

Exact columns, data types and key/validation constraints:


```sql
  quiz_id BIGINT UNSIGNED NOT NULL,
  student_id BIGINT UNSIGNED NOT NULL,
  assigned_at DATETIME(6) NOT NULL,
  withdrawn_at DATETIME(6) NULL,
  PRIMARY KEY (quiz_id, student_id),
  FOREIGN KEY (quiz_id) REFERENCES quizzes (quiz_id),
  FOREIGN KEY (student_id) REFERENCES students (student_id)
```

### quiz_questions

Questions in a quiz

Positive marks. Freeze question set once submitted attempts exist.

Exact columns, data types and key/validation constraints:


```sql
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
```

### quiz_options

Four answer options, including correct choice

Exactly 4 options and exactly 1 correct option when published; validate transactionally. Never return correctness before submission.

Exact columns, data types and key/validation constraints:


```sql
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
```

### quiz_attempts

Attempt or mentor-entered score

Manual score may exist without answers/attempt time. Auto score computed from responses; 0 ≤ score ≤ sum question marks.

Exact columns, data types and key/validation constraints:


```sql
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
```

### quiz_answers

Selected choice for each question

Composite FKs guarantee answer belongs to same quiz and selected option belongs to question. Store only answered questions.

Exact columns, data types and key/validation constraints:


```sql
  attempt_id BIGINT UNSIGNED NOT NULL,
  question_id BIGINT UNSIGNED NOT NULL,
  quiz_id BIGINT UNSIGNED NOT NULL,
  option_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (attempt_id, question_id),
  FOREIGN KEY (quiz_id, attempt_id) REFERENCES quiz_attempts (quiz_id, attempt_id),
  FOREIGN KEY (quiz_id, question_id) REFERENCES quiz_questions (quiz_id, question_id),
  FOREIGN KEY (question_id, option_id) REFERENCES quiz_options (question_id, option_id)
```

## 06 resources queries sessions

Source: `database/01_Schema/06_resources_queries_sessions.sql`.

### resources

Mentor and admin resource library

Mentor requires class; admin resource may be shared across classes. Require URL, file or text. Use authorized uploader role; published only for eligible learners. No bookmarks.

Exact columns, data types and key/validation constraints:


```sql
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
```

### student_queries

Existing one-question / one-response workflow

Pending when response NULL, Answered otherwise. Current assigned mentor may respond; store actual responder. No threaded replies or attachments.

Exact columns, data types and key/validation constraints:


```sql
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
```

### mentoring_sessions

Upcoming mentoring sessions

NULL class = all currently assigned students. Filter upcoming and active; canceled excluded. Meeting link only available to authorized participants.

Exact columns, data types and key/validation constraints:


```sql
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
```

## 07 notifications achievements points

Source: `database/01_Schema/07_notifications_achievements_points.sql`.

### announcements

Admin’s announcement list

Admin only; publish to current target users. Only current broadcast audience types.

Exact columns, data types and key/validation constraints:


```sql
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
```

### notifications

Shared event message

One notification event may have many recipients; safe internal route only. Event key unique for idempotent generation.

Exact columns, data types and key/validation constraints:


```sql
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
```

### notification_recipients

Each user’s read state

Unread = read_at NULL. Only recipient may mark read. Admin bell uses same model.

Exact columns, data types and key/validation constraints:


```sql
  notification_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  delivered_at DATETIME(6) NOT NULL,
  read_at DATETIME(6) NULL,
  PRIMARY KEY (notification_id, user_id),
  FOREIGN KEY (notification_id) REFERENCES notifications (notification_id),
  FOREIGN KEY (user_id) REFERENCES users (user_id),
  INDEX (user_id,read_at)
```

### acknowledgements

Existing student acknowledgement list prototype

Use system-recorded receipt/resolution for current list; verify linked record belongs to student. Do not build Received/Understood/Query workflow. Demo semester acknowledgement not proof of real results.

Exact columns, data types and key/validation constraints:


```sql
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
```

### achievements

Admin achievements and certificate records

Existing admin list/add/view only; use student FK not name text. No separate certificate generation or showcase scope.

Exact columns, data types and key/validation constraints:


```sql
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
```

### student_points

Current five leaderboard categories

Nonnegative; source demo totals are not official records. Rank derived from SUM(points); point award policy not finalized. Do not program automatic awarded points yet.

Exact columns, data types and key/validation constraints:


```sql
  student_id BIGINT UNSIGNED NOT NULL,
  category ENUM('assignments','achievements','participation','academics','mentor') NOT NULL,
  points DECIMAL(10,2) NOT NULL,
  updated_at DATETIME(6) NOT NULL,
  PRIMARY KEY (student_id, category),
  FOREIGN KEY (student_id) REFERENCES students (student_id),
  CHECK (points >= 0)
```

## 08 scholarship

Source: `database/01_Schema/08_scholarship.sql`.

### vvm_cycles

Annual competition identity

Year/cohort identifier for scholarship; not an alumni module. Confirm naming and dates.

Exact columns, data types and key/validation constraints:


```sql
  cycle_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  year_label VARCHAR(20) NOT NULL,
  starts_on DATE NULL,
  ends_on DATE NULL,
  PRIMARY KEY (cycle_id),
  UNIQUE (year_label),
  CHECK (ends_on IS NULL OR starts_on IS NULL OR ends_on >= starts_on)
```

### vvm_participations

Authoritative student competition record

Import only authorized records. Preserve competition class independently of later profile changes. Confirm one record/student/cycle assumption.

Exact columns, data types and key/validation constraints:


```sql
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
```

### national_winners

National winner subtype and official class rank

Rank strictly 1–3; at most 18 verified places per cycle. Only verified national-participant record may activate winner eligibility. Composite FK prevents mismatched year/class; no duplicate name/email.

Exact columns, data types and key/validation constraints:


```sql
  participation_id BIGINT UNSIGNED NOT NULL,
  cycle_id BIGINT UNSIGNED NOT NULL,
  standard_id TINYINT UNSIGNED NOT NULL,
  national_rank TINYINT UNSIGNED NOT NULL,
  declared_on DATE NOT NULL,
  PRIMARY KEY (participation_id),
  UNIQUE (cycle_id, standard_id, national_rank),
  FOREIGN KEY (participation_id, cycle_id, standard_id) REFERENCES vvm_participations (participation_id, cycle_id, standard_id),
  CHECK (national_rank BETWEEN 1 AND 3)
```

### zonal_winners

Zonal winner subtype

Zone identifier from VVM; do not assume zone equals Prant. Zonal winner alone is not eligible for current national scholarship; can coexist with national status.

Exact columns, data types and key/validation constraints:


```sql
  participation_id BIGINT UNSIGNED NOT NULL,
  zone_code VARCHAR(80) NOT NULL,
  zonal_rank INT NULL,
  declared_on DATE NOT NULL,
  PRIMARY KEY (participation_id),
  FOREIGN KEY (participation_id) REFERENCES vvm_participations (participation_id),
  CHECK (zonal_rank IS NULL OR zonal_rank > 0)
```

### scholarship_programs

Current admin scholarship cards and real program

Real program uses INR 2000 monthly and cycle, national_winner. Generic demo cards are not authorized scholarships; do not seed as real or enable others without approval.

Exact columns, data types and key/validation constraints:


```sql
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
```

### scholarship_applications

Current application / admin decision screen

Only approved eligibility route; if VVM national award automatic, no application needed. An approved application alone does not authorize payment.

Exact columns, data types and key/validation constraints:


```sql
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
```

### scholarship_awards

Eligibility flag / amount for verified national winner

Backend verifies program cycle = winner cycle, underlying verified record, and current approved amount. Derive student via participation; no duplicate student FK. Status is entitlement flag, not monthly release.

Exact columns, data types and key/validation constraints:


```sql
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
```

### scholarship_months

One monthly obligation/status per award

First day of month; amount snapshot. Approval requires official award active and verified timely mandatory work. Do not auto-release on an empty task set unless Sir authorizes.

Exact columns, data types and key/validation constraints:


```sql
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
```

### scholarship_month_assignments

Mandatory assignment evidence for monthly check

Verify assignment recipient and submission belong to award student. Snapshot deadlines and submission evidence before approval, lock evidence once approved; correct via authorized review not overwrite.

Exact columns, data types and key/validation constraints:


```sql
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
```

### bank_details

Restricted beneficiary payment profile

Only approved finance/admin workflow may access. Full account and routing details go in a secure vault/payment-provider record if approved, not normal profile/queries; no passwords, PINs, card data or actual banking information in Git/test data. Safe masked display only. Student beneficiary/guardian handling must be approved.

Exact columns, data types and key/validation constraints:


```sql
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
```

### scholarship_transactions

Monthly disbursement attempt and recorded receipt

Records only, not money transfer instructions. Validate bank student = award participant student; verified/non-revoked bank record, approved month, correct amount. Lock month; allow retry after failure without duplicate success. Paid only after independently verified settlement. No secret bank details in reports.

Exact columns, data types and key/validation constraints:


```sql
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
```
