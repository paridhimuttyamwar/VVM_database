# Named query catalogue

Each entry maps directly to its implementation. Named parameters are required unless a query explicitly accepts NULL; output is SELECT result columns as defined in the SQL or affected row count/insert ID for writes. All names scoped by file. See README for transactions and access.

## 02_Queries/Admin/achievements.sql

Admin: Admin achievement/certificate records.

- **list** (SELECT): Student identifier and verification. Parameters: none.

- **create** (INSERT): Pending verification, do not generate certificates. Parameters: `achievement_date`, `actor_id`, `student_id`, `title`, `type`.

- **verify** (UPDATE): Explicit verification with actor/time. Parameters: `achievement_id`, `actor_id`.

## 02_Queries/Admin/allocation.sql

Admin: Admin only, active student/mentor mapping.

- **list_allocations** (SELECT): List links and status. Parameters: none.

- **allocate** (INSERT): Lock student and mentor accounts; require active, unique active pair. Confirm cap separately. Parameters: `actor_id`, `mentor_id`, `student_id`.

- **end_allocation** (UPDATE): Preserve academic history. Parameters: `mentor_id`, `student_id`.

## 02_Queries/Admin/assignments.sql

Admin: Admin read-only monitoring; no unapproved admin task workflow.

- **assignment_list** (SELECT): Admin filter and totals. Parameters: `mentor_id`, `status`.

- **assignment_tracking** (SELECT): Admin authorized student work metadata only. Parameters: `assignment_id`.

## 02_Queries/Admin/dashboard.sql

Admin: Admin only: aggregate portal counts.

- **summary** (SELECT): Independent counts avoid join multiplication. Parameters: none.

## 02_Queries/Admin/leaderboard.sql

Admin: Admin authorized leaderboard; filter cohort then rank; no automatic scoring policy.

- **ranked** (SELECT): Top list with bounded limit, filtered cohort ranks. Parameters: `limit`, `offset`, `prant_id`, `school_id`, `standard_id`.

## 02_Queries/Admin/mentors.sql

Admin: Admin-only account/profile management; use registration inserts in a transaction; never public admin creation.

- **list_mentors** (SELECT): Display status; search and filter, no password hash. Parameters: `limit`, `offset`, `search`, `status`.

- **edit_identity** (UPDATE): Admin role verified; target role fixed; email changes require verification. Parameters: `first_name`, `last_name`, `phone`, `target_user_id`.

- **deactivate** (UPDATE): Deactivate instead of deleting; revoke sessions and end active allocations in same transaction. Parameters: `target_user_id`.

- **reactivate** (UPDATE): Explicit admin action; do not automatically restore past allocations. Parameters: `target_user_id`.

- **edit_profile** (UPDATE): Validated admin-only institutional fields. Parameters: `city`, `education`, `expertise`, `institution`, `prant_id`, `state_id`, `target_user_id`.

## 02_Queries/Admin/notifications.sql

Admin: Admin announcements and inbox. Publish with notification and recipients in one transaction.

- **notifications_list** (SELECT): Own delivered notifications, newest first; nullable detail ID. Parameters: `actor_id`, `limit`, `notification_id`, `offset`.

- **mark_read** (UPDATE): Only own recipient row. Parameters: `actor_id`, `notification_id`.

- **mark_all_read** (UPDATE): Only own recipient rows. Parameters: `actor_id`.

- **announcement_list** (SELECT): Admin broadcast records. Parameters: none.

- **draft** (INSERT): Create draft, then publish with event. Parameters: `actor_id`, `audience`, `message`, `title`.

- **publish** (UPDATE): Lock announcement first; require one updated draft. Parameters: `announcement_id`.

- **notification_event** (INSERT): Idempotent unique event key. Parameters: `actor_id`, `announcement_id`.

- **deliver_audience** (INSERT): Insert audience snapshot after notification event; read state per recipient. Parameters: `announcement_id`.

## 02_Queries/Admin/reports.sql

Admin: Admin aggregate report datasets; CSV formatting at app layer.

- **student_summary** (SELECT): Regional/class counts only current reference data. Parameters: none.

- **mentor_summary** (SELECT): Count active allocated students per mentor. Parameters: none.

- **assignment_summary** (SELECT): Status counts each assignment. Parameters: none.

- **scholarship_summary** (SELECT): Totals by month/status, no bank details. Parameters: none.

- **achievement_summary** (SELECT): Counts by category/status. Parameters: none.

## 02_Queries/Admin/resources.sql

Admin: Admin resource management and inspection; mentor-owned edits not assumed.

- **list** (SELECT): Admin authorized list, with owner. Parameters: none.

- **create** (INSERT): Own admin resource; validate content and file ownership. Parameters: `actor_id`, `description`, `duration`, `external_url`, `file_id`, `standard_id`, `status`, `subject_id`, `text_content`, `title`, `type`.

- **edit** (UPDATE): Admin-owned resource only; validate safe status. Parameters: `actor_id`, `description`, `resource_id`, `status`, `title`.

- **archive** (UPDATE): Admin-owned content; other content review policy pending. Parameters: `actor_id`, `resource_id`.

## 02_Queries/Admin/scholarships.sql

Admin: Admin overview; finance-only extended writes in Scholarship/.

- **program_list** (SELECT): Current cards/configured programs, not demo money. Parameters: none.

- **review_applications** (SELECT): Authorized student name and application status. Parameters: none.

- **review_application** (UPDATE): Admin review only; not payment approval. Parameters: `actor_id`, `application_id`, `note`, `status`.

## 02_Queries/Admin/settings.sql

Admin: Admin only system singleton; common auth file for own password.

- **get_settings** (SELECT): Empty before first authorized configuration. Parameters: none.

- **save_settings** (INSERT): Admin role and approved state. Parameters: `actor_id`, `email_notifications`, `maintenance_mode`, `system_alerts`.

## 02_Queries/Admin/students.sql

Admin: Admin-only account/profile management; use registration inserts in a transaction; never public admin creation.

- **list_students** (SELECT): Display status; search and filter, no password hash. Parameters: `limit`, `offset`, `search`, `status`.

- **edit_identity** (UPDATE): Admin role verified; target role fixed; email changes require verification. Parameters: `first_name`, `last_name`, `phone`, `target_user_id`.

- **deactivate** (UPDATE): Deactivate instead of deleting; revoke sessions and end active allocations in same transaction. Parameters: `target_user_id`.

- **reactivate** (UPDATE): Explicit admin action; do not automatically restore past allocations. Parameters: `target_user_id`.

- **edit_profile** (UPDATE): Validated admin-only institutional fields. Parameters: `city`, `district`, `prant_id`, `school_id`, `section`, `standard_id`, `state_id`, `target_user_id`.

## 02_Queries/Authentication/login_and_logout.sql

Authentication: Server authentication only; no credential comparison inside raw SQL. Forgot page is disabled in newer demo.

- **find_account** (SELECT): Server-only result; verify password hash with modern password hashing library; generic error and rate limits. Parameters: `identifier`, `requested_role`.

- **log_attempt** (INSERT): Log success/failure without password/token; unknown account NULL. On success lock account and recheck active before creating session. Parameters: `failure_code`, `outcome`, `requested_role`, `user_id`.

- **create_session** (INSERT): Requires successful verification; log ID and user must match; insert exactly one row. Parameters: `expires_at`, `login_log_id`, `token_hash`, `user_id`.

- **authenticate_session** (SELECT): Server token hash only; never return password hash to browser. Parameters: `token_hash`.

- **logout** (UPDATE): Revoke own session. Parameters: `actor_id`, `token_hash`.

- **last_login** (SELECT): Latest successful login; NULL if never. Parameters: `actor_id`.

## 02_Queries/Authentication/profile_and_settings.sql

Authentication: Shared identity settings; server verifies current password before password change.

- **my_identity** (SELECT): Only own display data. Parameters: `actor_id`.

- **update_identity** (UPDATE): Update own permitted fields; normalize email and re-verify ownership before accepting changes. Parameters: `actor_id`, `first_name`, `last_name`, `phone`.

- **attach_photo** (UPDATE): Use file uploaded by same user; secure storage outside SQL. Parameters: `actor_id`, `file_id`.

- **preferences** (SELECT): Read own preferences. Parameters: `actor_id`.

- **save_preferences** (INSERT): Update own settings; backend validates locale/theme. Parameters: `actor_id`, `assignment_notifications`, `email_notifications`, `language`, `theme`.

- **change_password** (UPDATE): Verified old password, server-produced hash only. Revoke all sessions in same transaction. Parameters: `actor_id`, `new_password_hash`, `verified_previous_hash`.

- **revoke_all** (UPDATE): After verified password change or admin deactivation (admin gate). Parameters: `target_user_id`.

- **register_file** (INSERT): After content inspection and secure upload, store metadata only; return new ID. Parameters: `actor_id`, `mime_type`, `original_name`, `size_bytes`, `storage_key`.

## 02_Queries/Authentication/registration.sql

Authentication: Register student/mentor (never public admin creation); shared reference lists and transaction steps.

- **references_standards** (SELECT): Read class options. Parameters: none.

- **references_prants** (SELECT): Read Prant options. Parameters: none.

- **references_states** (SELECT): Read state options. Parameters: none.

- **references_schools** (SELECT): Read school options. Parameters: none.

- **resolve_school** (SELECT): Use exact normalized school and city; create only if authorized and not duplicate. Parameters: `city`, `school`.

- **create_school** (INSERT): Insert new approved school if not resolved; backend handles duplicate race. Parameters: `city`, `school`.

- **create_user** (INSERT): Public registration permits student or mentor only; hash server-side; validate fields/terms before beginning transaction. Use insert ID. Parameters: `email`, `first_name`, `last_name`, `password_hash`, `phone`, `public_id`, `role`.

- **create_student_profile** (INSERT): Use created user ID; role guard FK prevents mismatch. Parameters: `address`, `category`, `city`, `district`, `dob`, `front_region`, `gender`, `guardian_name`, `guardian_phone`, `new_user_id`, `prant_id`, `school_id`, `section`, `standard_id`, `state_id`.

- **create_mentor_profile** (INSERT): Use newly inserted mentor ID. Parameters: `bio`, `city`, `education`, `expertise`, `institution`, `new_user_id`, `prant_id`, `state_id`.

- **accept_terms** (INSERT): Same registration transaction; accepted terms version from server configuration. Parameters: `new_user_id`, `terms_version`.

- **initial_preferences** (INSERT): Create defaults in registration transaction. Parameters: `new_user_id`.

## 02_Queries/Mentor/assignments.sql

Mentor: Assignment creation/edit/close/archive with recipient snapshot and attachments.

- **list_assignments** (SELECT): Own assignment filter and counts. Parameters: `actor_id`, `limit`, `offset`, `standard_id`, `status`.

- **create_assignment** (INSERT): Return insert ID; validate future deadline positive marks; mandatory flag finance policy only, defaults false. Parameters: `actor_id`, `description`, `due_at`, `max_marks`, `standard_id`, `subject_id`, `title`.

- **snapshot_recipients** (INSERT): In same transaction as creation; only current allocated class. Parameters: `actor_id`, `assignment_id`.

- **assignment_attachment** (INSERT): Attach verified uploader-owned file in same transaction. Parameters: `actor_id`, `assignment_id`, `display_order`, `file_id`.

- **edit_assignment** (UPDATE): Lock header and reject changes to class/max/deadline when awarded evidence or grades depend on them. This template edits title/description only. Parameters: `actor_id`, `assignment_id`, `description`, `title`.

- **close_or_archive** (UPDATE): No deletion; check no pending scholarship assessment needs change. Parameters: `actor_id`, `assignment_id`, `status`.

## 02_Queries/Mentor/dashboard.sql

Mentor: Mentor dashboard; independent scalar subqueries prevent inflated counts.

- **summary** (SELECT): Counts for mentor only. Parameters: `actor_id`.

- **recent_work** (SELECT): List own pending reviews. Parameters: `actor_id`, `limit`.

## 02_Queries/Mentor/leaderboard.sql

Mentor: Rank within mentor roster; no unrestricted peer PII.

- **roster_rank** (SELECT): Cohort rank after optional class restriction; ties share rank. Parameters: `actor_id`, `limit`, `standard_id`.

## 02_Queries/Mentor/notifications.sql

Mentor: Mentor inbox and badge.

- **notifications_list** (SELECT): Own delivered notifications, newest first; nullable detail ID. Parameters: `actor_id`, `limit`, `notification_id`, `offset`.

- **mark_read** (UPDATE): Only own recipient row. Parameters: `actor_id`, `notification_id`.

- **mark_all_read** (UPDATE): Only own recipient rows. Parameters: `actor_id`.

## 02_Queries/Mentor/profile.sql

Mentor: Mentor-only fields; identity/password common auth file.

- **get_profile** (SELECT): Own mentor fields. Parameters: `actor_id`.

- **save_profile** (UPDATE): Editable own fields. Parameters: `actor_id`, `bio`, `city`, `education`, `expertise`, `institution`, `prant_id`, `state_id`.

## 02_Queries/Mentor/progress.sql

Mentor: Current mean normalized scores shown for active roster; additionally per mentor status counts.

- **roster_progress** (SELECT): Current source overall progress; assigned students only. Parameters: `actor_id`.

- **own_assignment_counts** (SELECT): Per student, current mentor assignment status. Parameters: `actor_id`.

## 02_Queries/Mentor/queries.sql

Mentor: Mentor answers questions from allocated students only.

- **list_queries** (SELECT): Current roster, one response status. Parameters: `actor_id`, `answered`.

- **respond** (UPDATE): First responder wins; do not overwrite another mentor response. Parameters: `actor_id`, `query_id`, `response`.

## 02_Queries/Mentor/quizzes.sql

Mentor: Create quiz and questions/options/recipient snapshot within one transaction; freeze structure on first attempt.

- **list_quizzes** (SELECT): Own headers with derived max marks. Parameters: `actor_id`.

- **create_quiz** (INSERT): Create header; no commit until validated options and recipient snapshot. Parameters: `actor_id`, `due_at`, `standard_id`, `subject_id`, `title`.

- **add_question** (INSERT): Owner only, freeze after attempt. Lock quiz header before mutation. Parameters: `actor_id`, `display_order`, `marks`, `quiz_id`, `text`.

- **add_option** (INSERT): Owner only; lock header before mutation. Return insert ID as needed. Parameters: `actor_id`, `display_order`, `is_correct`, `question_id`, `text`.

- **invalid_questions** (SELECT): Must be no invalid rows AND at least one question before commit. Parameters: `actor_id`, `quiz_id`.

- **snapshot_quiz_recipients** (INSERT): Same creation transaction, no later silent backfill. Parameters: `actor_id`, `quiz_id`.

- **review_scores** (SELECT): Own quiz roster with nullable marks. Parameters: `actor_id`, `quiz_id`.

- **record_manual_score** (INSERT): Lock quiz header and attempt; no overwrite of automatic answers. Bound score, validate one affected row. Parameters: `actor_id`, `marks`, `quiz_id`, `student_id`.

- **edit_manual_score** (UPDATE): Manual attempts only; missing mark represented by NULL, not zero. Parameters: `actor_id`, `marks`, `quiz_id`, `student_id`.

- **archive_quiz** (UPDATE): Preserve attempts. Parameters: `actor_id`, `quiz_id`, `status`.

## 02_Queries/Mentor/resources.sql

Mentor: Own materials and published shared admin resources; create, edit, archive.

- **list_resources** (SELECT): Own materials plus published admin resources; no hidden storage keys. Parameters: `actor_id`.

- **create_resource** (INSERT): Require valid content and own verified file if provided; class required mentor. Parameters: `actor_id`, `description`, `duration`, `external_url`, `file_id`, `standard_id`, `status`, `subject_id`, `text_content`, `title`, `type`.

- **edit_resource** (UPDATE): Own resource; use server-validated link/file/content; no replacement of another uploader file. Parameters: `actor_id`, `description`, `resource_id`, `status`, `title`.

- **archive_resource** (UPDATE): Owner and retain history. Parameters: `actor_id`, `resource_id`.

## 02_Queries/Mentor/review_work.sql

Mentor: Read and grade own assignment submissions, not every shared student.

- **review_list** (SELECT): Select only owner work. Parameters: `actor_id`.

- **review_files** (SELECT): Metadata only; backend authorizes private object download. Parameters: `actor_id`, `submission_id`.

- **lock_submission** (SELECT): Lock same assignment/submission rows before grading/resubmission. Parameters: `actor_id`, `submission_id`.

- **grade** (INSERT): Zero valid; one row per submission. Upsert after owner/lock/mark checks. Parameters: `actor_id`, `feedback`, `marks`, `submission_id`.

- **clear_marks** (DELETE): Owner only; explicit action makes work ungraded, not zero. Parameters: `actor_id`, `submission_id`.

## 02_Queries/Mentor/sessions.sql

Mentor: Schedule/modify/cancel mentoring sessions.

- **list_sessions** (SELECT): Mentor owner. Parameters: `actor_id`.

- **create_session** (INSERT): Validate URL and UTC conversion; nullable class means entire roster. Parameters: `actor_id`, `agenda`, `meeting_url`, `standard_id`, `starts_at`, `title`.

- **update_session** (UPDATE): Owner only, scheduled only. Parameters: `actor_id`, `agenda`, `meeting_url`, `session_id`, `standard_id`, `starts_at`, `title`.

- **cancel_session** (UPDATE): Preserve record. Parameters: `actor_id`, `session_id`.

## 02_Queries/Mentor/students.sql

Mentor: Mentor roster; search assigned students only.

- **roster** (SELECT): Nullable standard/filter, bounded limit/offset. Parameters: `actor_id`, `limit`, `offset`, `search`, `standard_id`.

## 02_Queries/Scholarship/awards.sql

Scholarship: Finance-authorized admin; confirm policy before enabling writes.

- **configure_program** (INSERT): Approved rules, no automatic transfer; real program INR 2000 per month per MoM baseline, not seeded. Parameters: `cycle_id`, `deadline`, `eligibility_text`, `monthly_amount`, `program_code`, `title`.

- **authorize_award** (INSERT): Require approved policy and verified official winner in same cycle; lock winner/program before insert. Parameters: `actor_id`, `ends_on`, `participation_id`, `program_id`, `starts_on`.

- **list_awards** (SELECT): Finance authorized; no bank references. Parameters: `program_id`.

- **hold_award** (UPDATE): Explicit authorized hold, preserves history. Parameters: `award_id`.

## 02_Queries/Scholarship/bank_details.sql

Scholarship: Restricted finance access; only masked data and approved external reference; no actual bank account numbers.

- **create_profile** (INSERT): Secure vault already provisioned through approved process; do not write real data in fixtures. Parameters: `bank_name`, `last4`, `masked_name`, `opaque_ref`, `student_id`.

- **verify_profile** (UPDATE): Verify via approved process and explicit finance authorization. Parameters: `actor_id`, `bank_detail_id`.

- **revoke_profile** (UPDATE): Preserve historic references. Parameters: `bank_detail_id`.

- **masked_profiles** (SELECT): Only masked display, no vault reference. Parameters: `student_id`.

## 02_Queries/Scholarship/monthly_eligibility.sql

Scholarship: Finance only; policy month window is explicit and must be approved. Lock award/month and relevant assignment/submission rows.

- **create_month** (INSERT): One month per award; period_start first day; ensure overlap with entitlement period. Parameters: `award_id`, `period_start`.

- **lock_month** (SELECT): Require one row and pending/held for assessment; paid/approved evidence immutable via query workflow. Parameters: `month_id`.

- **clear_pending_evidence** (DELETE): Only while pending/held; within locked assessment transaction. Parameters: `month_id`.

- **snapshot_required_work** (INSERT): Provisional rule due dates within approved UTC month interval, explicit required flag and student recipient. Capture all required rows including missing submissions. Parameters: `month_id`, `window_end_utc`, `window_start_utc`.

- **assess_hold** (UPDATE): Pending review if missing/late or empty; reason documented; no automatic approval. Parameters: `actor_id`, `month_id`, `reason`.

- **review_approve** (UPDATE): Explicit authorized review, nonempty all-met evidence, verified eligible award + verified beneficiary; validate complete window and sources under lock before calling. Parameters: `actor_id`, `month_id`.

- **status** (SELECT): Finance review list. Parameters: `period_start`.

- **flag_required_assignment** (UPDATE): Finance/admin only: explicit authorized mandatory decision; reject after approved evidence exists. Parameters: `assignment_id`, `required`.

## 02_Queries/Scholarship/official_winners.sql

Scholarship: Finance-authorized admin only; verified official records, not portal rank.

- **create_cycle** (INSERT): Official cycle only. Parameters: `ends_on`, `starts_on`, `year_label`.

- **record_participation** (INSERT): Verify supplied official source before setting verified; no self-reported eligibility. Parameters: `actor_id`, `cycle_id`, `national_participant`, `official_reference`, `standard_id`, `student_id`.

- **national_winner** (INSERT): Official verified participant, unique class top three; lock participation. Parameters: `declared_on`, `participation_id`, `rank`.

- **zonal_winner** (INSERT): Official verified participation, separate zone. Parameters: `declared_on`, `participation_id`, `zonal_rank`, `zone_code`.

- **winner_list** (SELECT): Official categories independent of leaderboard. Parameters: `cycle_id`.

## 02_Queries/Scholarship/transactions.sql

Scholarship: Recordkeeping only, no gateway or transfer. Finance role verified externally. Lock month and beneficiary; use one transaction.

- **lock_approved_month** (SELECT): Lock month, ensure approved and unambiguous; reject if reversed history requires reconciliation. Parameters: `month_id`.

- **lock_beneficiary** (SELECT): Verify beneficiary belongs to award student, verified and nonrevoked; lock row. Parameters: `bank_detail_id`, `month_id`.

- **record_attempt** (INSERT): Only actual bookkeeping event; unique idempotency key; no pending/processing duplicate, stop on unresolved reversal. Parameters: `actor_id`, `bank_detail_id`, `idempotency_key`, `month_id`.

- **record_failure** (UPDATE): Verified failure; preserve attempt; allowed retry only with new unique idempotency key. Parameters: `failure_reason`, `month_id`, `transaction_id`.

- **record_verified_settlement** (UPDATE): Only independent confirmed settlement evidence, not a transfer. Same locked month transaction; require unique external reference and exact amount. Parameters: `external_reference`, `month_id`, `transaction_id`, `verified_amount`, `verified_currency`, `verified_settled_at`.

- **mark_month_paid** (UPDATE): Only after one settlement row updated; verify exactly one update then commit. Parameters: `month_id`.

- **record_reversal** (UPDATE): Independent verified reversal; preserve original reference and settlement date. Lock month (paid), execute next hold statement in same transaction; replacement payment disabled pending reconciliation. Parameters: `month_id`, `reversal_evidence_summary`, `transaction_id`.

- **hold_reversed_month** (UPDATE): After one verified reversal, payment updates stay blocked until approved reconciliation policy. Parameters: `actor_id`, `month_id`.

- **transaction_history** (SELECT): Finance actor only; no raw bank data. Parameters: `month_id`.

## 02_Queries/Shared/events.sql

Internal event persistence, called by authorized service after source operation succeeds.

- **event_create** (INSERT): Server constructs deterministic event key and safe internal route; same transaction as business operation. Parameters: `actor_id`, `event_key`, `message`, `route`, `title`, `type`.

- **event_recipient** (INSERT): Backend derives authorized recipient from the source event and checks active status; repeat for each recipient. Parameters: `notification_id`, `recipient_id`.

- **acknowledgement_from_submission** (INSERT): Internal workflow only; source submission determines student, no arbitrary student ID. Parameters: `description`, `details`, `submission_id`, `title`.

- **acknowledgement_from_query** (INSERT): Internal workflow only; answered query determines student. Parameters: `description`, `details`, `query_id`, `title`.

## 02_Queries/Student/acknowledgements.sql

Student: Prototype own acknowledgement list, no new reply workflow.

- **acknowledgements** (SELECT): Only own rows. Parameters: `actor_id`.

## 02_Queries/Student/assignments.sql

Student: Own assignment list/detail and authorized private attachment metadata.

- **assignments_list** (SELECT): Optional assignment ID, status and subject filters. Parameters: `actor_id`, `assignment_id`, `work_status`.

- **assignment_files** (SELECT): Only recipient; backend signs on authorized read. Parameters: `actor_id`, `assignment_id`.

- **lock_recipient** (SELECT): Lock recipient and header against edit; require active assignment and backend deadline policy. Lock existing submission in same transaction. Parameters: `actor_id`, `assignment_id`.

- **save_submission** (INSERT): Insert or update after guard; require text or verified attachment; first timestamp preserved. Parameters: `actor_id`, `answer`, `assignment_id`.

- **invalidate_previous_grade** (DELETE): Same successful resubmission transaction; preserve approved scholarship evidence separately. Parameters: `actor_id`, `assignment_id`.

- **replace_attachment_links** (DELETE): Only after guard; remove links, not stored files. Roll back if no content remains. Parameters: `actor_id`, `assignment_id`.

- **attach_answer** (INSERT): After private file validation, only own file and submission. Parameters: `actor_id`, `assignment_id`, `display_order`, `file_id`.

## 02_Queries/Student/dashboard.sql

Student: Own summary and allocated mentors, upcoming sessions.

- **summary** (SELECT): Student counts and marks not demo data. Parameters: `actor_id`.

- **my_mentors** (SELECT): Names and expertise, no private contact fields. Parameters: `actor_id`.

- **upcoming_sessions** (SELECT): Active allocated mentor, correct audience class. Parameters: `actor_id`.

## 02_Queries/Student/doubts.sql

Student: Own question list/detail and raise query.

- **question_list** (SELECT): Derived pending/answered status. Parameters: `actor_id`, `query_id`.

- **raise_query** (INSERT): Validate text and server-generated unique ID. Parameters: `actor_id`, `description`, `query_code`, `subject_id`, `title`.

## 02_Queries/Student/leaderboard.sql

Student: Personal rank default; peer visibility policy pending.

- **my_global_rank** (SELECT): Own rank only; no peer PII. Parameters: `actor_id`.

- **my_class_rank** (SELECT): Rank in own class; compute rank before filtering self. Parameters: `actor_id`.

## 02_Queries/Student/lectures.sql

Student: Read eligible published admin or allocated mentor resources, including private file metadata.

- **lecture_list** (SELECT): Class-specific or global admin; optional detail. Parameters: `actor_id`, `resource_id`.

## 02_Queries/Student/notifications.sql

Student: Own inbox and mark read.

- **notifications_list** (SELECT): Own delivered notifications, newest first; nullable detail ID. Parameters: `actor_id`, `limit`, `notification_id`, `offset`.

- **mark_read** (UPDATE): Only own recipient row. Parameters: `actor_id`, `notification_id`.

- **mark_all_read** (UPDATE): Only own recipient rows. Parameters: `actor_id`.

## 02_Queries/Student/profile.sql

Student: Own student profile and approved self-editable fields.

- **profile** (SELECT): Own profile with reference labels. Parameters: `actor_id`.

- **edit_profile** (UPDATE): No change to official winner, class or allocation; admin verifies institutional changes. Parameters: `actor_id`, `address`, `city`, `dob`, `gender`, `guardian_name`, `guardian_phone`.

## 02_Queries/Student/quizzes.sql

Student: Own quizzes and one attempt; never return correct flag to client.

- **list_quizzes** (SELECT): Eligible recipient only, nullable score. Parameters: `actor_id`.

- **questions** (SELECT): No answer key. Parameters: `actor_id`, `quiz_id`.

- **lock_quiz** (SELECT): Lock header and recipient; reject expired; ensure question set valid; same transaction. Parameters: `actor_id`, `quiz_id`.

- **start_attempt** (INSERT): Unique recipient prevents repeat; do not commit until scoring. Parameters: `actor_id`, `quiz_id`.

- **record_answer** (INSERT): For each answered question, backend uses inserted attempt ID; composite FKs validate option. Parameters: `actor_id`, `attempt_id`, `option_id`, `question_id`.

- **score_attempt** (UPDATE): Server calculates; blanks zero. Finalize in same transaction; fail if no row. Parameters: `actor_id`, `attempt_id`.

## 02_Queries/Student/results.sql

Student: Own subject aggregates and progress.

- **subject_marks** (SELECT): Marked-only weighted earned/available percent, not semester marks. Parameters: `actor_id`.

- **overall_progress** (SELECT): Equal weight normalized marked item average. Parameters: `actor_id`.

## 02_Queries/Student/scholarship.sql

Student: Own application and award/month status, no banking identifiers.

- **programs** (SELECT): Only configured open programs; no assumed eligibility. Parameters: none.

- **my_applications** (SELECT): Own application status. Parameters: `actor_id`.

- **apply_if_eligible** (INSERT): Only if program accepts applications per approved policy; verified winner for national program, deny others absent policy. Parameters: `actor_id`, `program_id`.

- **my_months** (SELECT): Own approved/held/paid status; no bank or settlement details. Parameters: `actor_id`.

## 02_Queries/Student/search.sql

Student: Search authorized existing assignment/lecture/query content; search does not expand access.

- **search** (SELECT): Return minimal labels and stable IDs; bind literal search parameter. Results capped. Parameters: `actor_id`, `limit`, `search`.

## 02_Queries/Student/settings.sql

Student: Own notification/display settings; use Authentication/profile_and_settings.sql for password/identity.

- **settings** (SELECT): Own preferences. Parameters: `actor_id`.

- **save** (UPDATE): Own existing preferences. Parameters: `actor_id`, `assignment_notifications`, `email_notifications`, `language`, `theme`.

## 02_Queries/Student/submissions.sql

Student: Own submission history, evaluation and attachment metadata.

- **submissions** (SELECT): Optional submission detail ID; missing grade is NULL. Parameters: `actor_id`, `submission_id`.

- **files** (SELECT): Own submission attachments. Parameters: `actor_id`, `submission_id`.
