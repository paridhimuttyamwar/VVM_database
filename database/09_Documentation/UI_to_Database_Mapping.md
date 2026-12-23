# Srijan — UI-to-Database Mapping (v002)

**Updated:** 23 December 2026  
**Database baseline:** 0995933a94ed31b89b246b10959aae8b0d28ec21, `database` branch  
**Scope:** December frontend ZIP and prior demo review, plus the approved scholarship schema extension. This is not a claim that the frontend is already connected or that every endpoint has been implemented.

**How to read the mapping:** Each row identifies the page, the data/actions it needs, its database tables/views and the named SQL templates in `database/02_Queries/<Module>/`. A named query is a prepared template, not a standalone API. The backend must enforce the authenticated actor, role, validation and transaction boundaries. Public registration/reference and account lookup are the limited exceptions. Read more in [database README](../README.md).

## 1. Page-wise mapping
| Module | Route / page | UI data and action | Tables / views | Query file and scope |
|---|---|---|---|---|
| Public | / ; /about | Static branding, gallery, terms, navigation | None; frontend static | No SQL; no new tables |
| Authentication | /register | Names/email/ID/password/phone/role; student school/class/section/district/city/Prant/category; mentor education/institute/expertise/Prant/state/city/district (nullable mentor district); terms | users + students or mentors, schools, standards, prants, states, terms_acceptances, user_preferences | registration.sql: references_standards, references_prants, references_states, references_schools, resolve_school, create_school, create_user, create_student_profile, create_mentor_profile, accept_terms, initial_preferences; one transaction; no public admin create |
| Authentication | /login ; /forgot (disabled reset) | Identifier/role/password; last login; login session; reset disabled in newer demo | users.password_hash, login_logs.attempted_at/outcome, auth_sessions | login_and_logout.sql: find_account, log_attempt, create_session, authenticate_session, logout, last_login; hash verification server-only |
| Authentication | all profile/settings | Identity/avatar/password/settings | users, files, user_preferences, auth_sessions | profile_and_settings.sql: my_identity, update_identity, register_file, attach_photo, preferences, save_preferences, change_password, revoke_all; own identity, token revocation and safe file metadata |
| Mentor | /mentor?tab=home | Allocated students, active assignments/quizzes, pending review, upcoming sessions | mentor_assignments, assignments, v_assignment_status, quizzes, mentoring_sessions | dashboard.sql: summary, recent_work; owner scope; counts active roster/work and upcoming sessions |
| Mentor | ?tab=students | Student name/ID/class/school/Prant/progress, search | v_active_mentor_students, schools, prants, v_student_progress | students.sql: roster; active allocation + class/search filter |
| Mentor | ?tab=activities | Title/subject/class/due date/marks/status/files; create/edit/archive and recipients | assignments, assignment_recipients, assignment_files, files, subjects | assignments.sql: list_assignments (class/status/search), create_assignment, snapshot_recipients, assignment_attachment, edit_assignment, close_or_archive; owner |
| Mentor | ?tab=quizzes | Quiz title, subject, class, deadline, questions/options, correct key, total, results/manual score | quizzes, quiz_questions, quiz_options, quiz_recipients, quiz_attempts, quiz_answers, v_quiz_totals | quizzes.sql: list_quizzes (class), create_quiz, add_question, add_option, invalid_questions, snapshot_quiz_recipients, review_scores, record_manual_score, edit_manual_score, archive_quiz; owner only |
| Mentor | ?tab=resources | Title/type/description/subject/class/duration/link/file/status, admin shared materials | resources, files, subjects, users | resources.sql: list_resources (class/subject/kind/status/search), create_resource, edit_resource, archive_resource; own CRUD, read published admin shared |
| Mentor | ?tab=review | Student assignment answer, submission files/time, marks/feedback; grade/clear | v_assignment_status, submissions, submission_files, evaluations, users | review_work.sql: review_list (class/assignment/work status/focused submission), review_files, lock_submission, grade, clear_marks |
| Mentor | ?tab=queries | Title/subject/description/date, pending/answered, response | student_queries, v_active_mentor_students | queries.sql: list_queries, respond; currently allocated only |
| Mentor | ?tab=sessions | Title/date/time/audience/meeting URL/agenda; schedule/cancel | mentoring_sessions | sessions.sql: list_sessions, create_session, update_session, cancel_session; owner, UTC conversion, eligible audience |
| Mentor | ?tab=progress | Student progress and assignment status totals | v_student_progress, v_assignment_status, v_active_mentor_students | progress.sql: roster_progress, own_assignment_counts (both optional class); mean normalized marks; formula confirmation pending |
| Mentor | ?tab=leaderboard | Rank/name/points/class, active roster | v_leaderboard, v_active_mentor_students | leaderboard.sql: roster_rank (optional class); filter before rank; broad peer list pending approval |
| Mentor | ?tab=notifications | Title/message/read status/date; mark read | notifications, notification_recipients | notifications.sql: notifications_list, mark_read, mark_all_read; actor own inbox |
| Mentor | ?tab=profile | Name/ID/email/avatar/education/expertise/institution/district (nullable)/city/bio/Prant/state | users, mentors, files | profile.sql: get_profile, save_profile (includes district); identity actions shared auth |
| Student | /student | Own dashboard, mentors, sessions, pending assignments/queries, notifications, progress | v_assignment_status, student_queries, v_student_progress, notification_recipients, mentors, mentoring_sessions | dashboard.sql: summary, my_mentors, upcoming_sessions |
| Student | /student/assignments ; /student/assignments/:id | Assignment title/subject/deadline/description/files/status, answer/uploads | v_assignment_status, assignments, assignment_files, submissions, submission_files, evaluations | assignments.sql: assignments_list (ID/status/subject/search), assignment_files, lock_recipient, save_submission, invalidate_previous_grade, replace_attachment_links, attach_answer; own recipient; transactions |
| Student | /student/quizzes | Quiz list, due, choices, attempt/result | quizzes, quiz_recipients, quiz_questions, quiz_options, quiz_attempts, quiz_answers | quizzes.sql: list_quizzes, questions, lock_quiz, start_attempt, record_answer, score_attempt; questions never return correct flag; one attempt |
| Student | /student/lectures ; /student/lectures/watch/:id ; /student/lectures/notes/:id | Title/subject/type/file/link/duration/content | resources, files, users, v_active_mentor_students | lectures.sql: lecture_list (ID/subject/kind/search); published and audience matched; secure file read by backend |
| Student | /student/doubts ; /student/query-details/:id ; /student/raise-query | Title, subject, question, date, derived status, response, raise form | student_queries | doubts.sql: question_list, raise_query |
| Student | /student/submissions ; /student/submission-details/:id | Submitted dates/answers/files/marks/feedback/status | submissions, v_assignment_status, submission_files, files | submissions.sql: submissions (ID/status/search), files; own row and file metadata |
| Student | /student/results | Subject/earned/available/percentage/progress | v_subject_results, v_student_progress | results.sql: subject_marks, overall_progress; marked only, no unapproved semester |
| Student | /student/notifications ; /student/notifications/:id | Inbox title/message/type/date/read; detail, mark read | notifications, notification_recipients | notifications.sql: notifications_list, mark_read, mark_all_read; own recipient |
| Student | /student/scholarship | Program cards/status/application, own award month status | scholarship_programs, scholarship_applications, v_monthly_scholarship_status | scholarship.sql: programs, my_applications, apply_if_eligible, my_months; official eligibility, actual payment not exposed |
| Student | /student/acknowledgements | Title/description/details/status/date | acknowledgements | acknowledgements.sql: acknowledgements; own read only, existing prototype |
| Student | /student/leaderboard | Points and own rank; peers pending approval | v_leaderboard, students | leaderboard.sql: my_global_rank, my_class_rank; no unauthorized peers |
| Student | /student/profile | Identity, school/class/contact/guardian/address/Prant/photo | users, students, schools, prants, files | profile.sql: profile, edit_profile; own permitted fields; institution changes admin |
| Student | /student/settings | Theme/language/notification switches, password | user_preferences, users, auth_sessions | settings.sql: settings, save; shared Authentication/profile_and_settings.sql |
| Student | /student/search | Authorized assignment/query/resource titles and IDs | v_assignment_status, student_queries, resources | search.sql: search; title-only for assignments, queries and resources; other frontend search categories not covered |
| Admin | /admin | Active accounts, allocations, assignments pending review, applications, achievements | users, mentor_assignments, assignments, v_assignment_status, scholarship_applications, achievements | dashboard.sql: summary; role gate |
| Admin | /admin/students ; /admin/mentors | Name/ID/email/status/profile/edit/deactivate/add, last login, Prant/district/city filters, student class and mentor expertise search | users, students, mentors, reference tables, v_last_login | students.sql: list_students; mentors.sql: list_mentors; both: filter_prants, filter_districts, filter_cities, edit_identity, edit_profile, deactivate, reactivate; registration transaction for new accounts; revoke sessions on deactivate |
| Admin | /admin/allocation | Link student and mentor, assigned status | mentor_assignments, users | allocation.sql: list_allocations, allocate, end_allocation; lock accounts, end not delete |
| Admin | /admin/assignments | Mentor/class/title/status/deadline/recipient/submitted counts | assignments, v_assignment_status | assignments.sql: assignment_list (mentor/status/search), assignment_tracking; inspect only |
| Admin | /admin/resources | Admin and mentor materials, type/file/status, create/edit/archive | resources, files, users | resources.sql: list (source/type/search), create, edit, archive; admin-owned edits |
| Admin | /admin/notifications ; /admin/notifications/:id | Announce title/message/audience/status; inbox/read | announcements, notifications, notification_recipients | notifications.sql: announcement_list, draft, publish, notification_event, deliver_audience, notifications_list, mark_read, mark_all_read; publish+event+recipient transaction |
| Admin | /admin/scholarships | Program, application and review status | scholarship_programs, scholarship_applications | scholarships.sql: program_list (status/search), review_applications, review_application; review not payment release |
| Admin | /admin/achievements | Achievement/certificate/title/student/date/verified status | achievements, users | achievements.sql: list (type/search), create, verify; authorized review |
| Admin | /admin/leaderboard | Cohort rank, points, Prant/class/school filters | v_leaderboard | leaderboard.sql: ranked (class/Prant/school); rank computed before pagination |
| Admin | /admin/reports | Student/mentor/assignment/scholarship/achievement summary export | students, prants, mentors, v_assignment_status, v_monthly_scholarship_status, achievements | reports.sql: student_summary, mentor_summary, assignment_summary, scholarship_summary, achievement_summary; aggregate dataset, CSV at app layer; prototype totals require verification |
| Admin | /admin/settings | Email/system alerts/maintenance; password | system_settings, users | settings.sql: get_settings, save_settings; singleton, admin gate; shared password flow |
| Scholarship | extension (no current complete route) | Cycle, official participant/class/rank, zonal/national status | vvm_cycles,vvm_participations,national_winners,zonal_winners | official_winners.sql; finance-only verified data |
| Scholarship | extension | Program entitlement, monthly amount/status, mandatory assignment deadline/submission evidence | scholarship_programs, scholarship_awards, scholarship_months, scholarship_month_assignments | awards.sql, monthly_eligibility.sql; explicit review, locked snapshots |
| Scholarship | extension | Masked bank profile verification, monthly recorded disbursement attempts/receipts | bank_details, scholarship_transactions | bank_details.sql, transactions.sql; finance only, no live transfers |
| Shared | internal service | Notification event, recipient, acknowledgement record | notifications, notification_recipients, acknowledgements | events.sql; derived authorized source; not a public endpoint |

## 2. v002 combined filters — exact parameter mapping

All selected conditions are combined with AND. Pass SQL NULL for unselected options; search may be NULL or empty. The table names refer to exact SQL clauses, not new tables. The backend must validate all options and bind all parameters. Filters never replace owner/recipient scope checks.

| Page | Named SELECT | Optional parameters | Behavior |
|---|---|---|---|
| Admin students | Admin/students.sql: list_students | status, prant_id, district, city, standard_id, search | Match all; search also school; limit/offset |
| Admin mentors | Admin/mentors.sql: list_mentors | status, prant_id, district, city, search | Search education/institution/expertise as well as name/ID/email; limit/offset |
| Mentor students | Mentor/students.sql: roster | standard_id, search | Current allocated students only; limit/offset |
| Mentor assignments | Mentor/assignments.sql: list_assignments | standard_id, status, search | Own assignments; search title/subject; limit/offset |
| Mentor quizzes | Mentor/quizzes.sql: list_quizzes | standard_id | Own quizzes |
| Mentor resources | Mentor/resources.sql: list_resources | standard_id, subject_id, kind, status, search | Own resources and published admin shared resources; global shared admin resources remain visible across classes |
| Mentor review work | Mentor/review_work.sql: review_list | standard_id, assignment_id, work_status, submission_id | Own submitted work; focused submission optional |
| Mentor progress | Mentor/progress.sql: roster_progress, own_assignment_counts | standard_id | Both roster and counts use same class filter |
| Mentor leaderboard | Mentor/leaderboard.sql: roster_rank | standard_id | Rank own roster after filtering; limit |
| Student assignments | Student/assignments.sql: assignments_list | assignment_id, work_status, subject_id, search | Own recipient rows, title/subject search |
| Student submissions | Student/submissions.sql: submissions | submission_id, work_status, search | Own submitted rows; title/subject search |
| Student lectures | Student/lectures.sql: lecture_list | resource_id, subject_id, kind, search | Published eligible resources only |
| Admin assignments | Admin/assignments.sql: assignment_list | mentor_id, status, search | Title/subject/mentor name search |
| Admin resources | Admin/resources.sql: list | source_role, type, search | Source role, type and title/subject/uploader/file search |
| Admin achievements | Admin/achievements.sql: list | type, search | Student name/title search |
| Admin scholarships | Admin/scholarships.sql: program_list | status, search | Program title/eligibility search, read only |
| Admin leaderboard | Admin/leaderboard.sql: ranked | standard_id, prant_id, school_id | Rank cohort before limit/offset |

### Cascading geographic filters

Both Admin/students.sql and Admin/mentors.sql provide:

- `filter_prants`: existing stored Prant options.
- `filter_districts`: distinct districts for optional `prant_id`.
- `filter_cities`: distinct cities for optional `prant_id` and `district`.

Reset district and city when the Prant changes; reset city when district changes. Set offset to zero when filters change. These options come from current profile data and do not assert an official district-to-Prant mapping.

### UI values and SQL values

- All / unselected → SQL NULL. Trim literal search input and bind NULL or empty text when cleared; SELECT uses literal substring matching via LOCATE.
- Assignment Pending / Overdue / Submitted / Marked → pending / overdue / under_review / marked.
- Submission Under Review / Evaluated → under_review / marked. Mentor review todo / done uses the same SQL statuses.
- Resource kind notes = notes/pdf/document; video and link are their own kind. Admin type document includes notes. Admin source_role = admin or mentor.
- Account and assignment/resource status labels map to actual lowercase SQL enum strings. Class, subject, school, Prant use numeric reference IDs.
- `mentors.district VARCHAR(100) NULL` is the only new v002 schema field. It is stored by registration, mentor profile update and admin mentor editing. Existing v001 installations use [002_mentor_district.sql](../08_Migrations/002_mentor_district.sql) once; fresh installs already contain it.

## 3. Shared file mapping

Actual file contents are intended for private object storage, not MySQL. The `files` table holds metadata: file_id, storage_key, original_name, mime_type, size_bytes, created_at, uploader_user_id.

| UI item | Database mapping | Retrieval / write |
|---|---|---|
| Notes/PDF/uploaded video | resources.file_id → files.file_id | Mentor/resources.sql or Admin/resources.sql; Student/lectures.sql eligible read |
| Written notes / external URL | resources.text_content / resources.external_url | resource create/edit and lecture_list; file_id may be NULL |
| Assignment attachment | assignments → assignment_files → files | Mentor/assignments.sql: assignment_attachment; Student/assignments.sql: assignment_files |
| Submitted attachment | submissions → submission_files → files | Student/assignments.sql: attach_answer / replace_attachment_links; Mentor/review_work.sql: review_files; Student/submissions.sql: files |
| Profile photo | users.photo_file_id → files.file_id | Authentication/profile_and_settings.sql: attach_photo; profile reads |
| Common file metadata | files | Authentication/profile_and_settings.sql: register_file |

The storage service, upload/download APIs, file inspection, authorized temporary links and cleanup on failures are backend work, not completed database functionality.

## 4. Calculations and reusable views

| UI datum | SQL source | Calculation / limitation |
|---|---|---|
| Last successful login | v_last_login | MAX(attempted_at) for successful attempts only |
| Current mentor roster | v_active_mentor_students | Active student and mentor accounts; ended_at IS NULL |
| Assignment status | v_assignment_status | Pending/overdue if no submission; under_review if submitted with no evaluation; marked if evaluated, including zero marks |
| Quiz maximum marks | v_quiz_totals | Sum question marks |
| Marked work | v_marked_items | Graded assignments and quizzes; exclude missing grades |
| Overall progress | v_student_progress | Equal-weight average per item, normalized to 10 then percentage; empty progress 0; formula sign-off pending |
| Subject results | v_subject_results | SUM earned / SUM available × 100 for marked items |
| Leaderboard | v_leaderboard | RANK by total stored points; no automatic point-award policy |
| Scholarship month display | v_monthly_scholarship_status | Recorded monthly status, amount and required/met evidence counts; no live transfer |

Dashboard/report queries aggregate these data and tables. Verify expected counts and calculations in native MySQL before declaring UI parity.

## 5. Testing status and pending integration

- Schema inventory: **47 tables, 89 FK definitions, 9 views, 47 query files, 187 named SQL statements**; static checker passed.
- Filter logic: **318 passed, 0 failed** in SQLite compatibility mode using representative on/off filter combinations, not native MySQL or exhaustive data values.
- Pending: native MySQL schema and runtime verification, full CRUD and calculation audit, actual backend authorization/transactions, performance, file access, UI binding/reset behavior and end-to-end tests.
- No wider peer leaderboard exposure, automatic points award rules, structured mentor PhD/subject filters, alumni additions or other unimplemented meeting requirements were added. Mentor expertise remains free-text. Student global search is currently title-only with a limited set of entity types.
- Scholarship extension remains database bookkeeping only; official eligibility, award duration, evidence and access policy require review. No real transactions or full bank information are included.

See [Filter_Audit_Report.md](Filter_Audit_Report.md) for regression detail and [tests/database/README.md](../../tests/database/README.md) for local testing. Future frontend changes must update this mapping, SQL, migration (if required) and test cases together.

