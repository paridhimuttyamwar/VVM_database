# Srijan – database implementation and UI mapping report (v001)

**Status: development candidate; static checks completed; MySQL execution and backend integration pending.** Date: 22 December 2026. Target MySQL 8.0.16 or later, InnoDB, utf8mb4. 47 domain tables, 9 views, 47 page/flow query files, 181 named SQL statements. No live database, API, frontend changes or payment integration.

## 1. Scope and evidence
- GitHub repository: https://github.com/shraddhasomvanshi1880-ops/VVM_project. Default branch main at inspection: `0d12e11b7c323ff74c5799476b584d1b07015f62`. Main App.tsx, store.ts, MentorPortal.tsx and package/tree inspected. Main is an older snapshot with no separate student quizzes/search/viewer or expanded mentor quiz/resources/query/session/notification tabs. No prior database folder observed.
- Newer uploaded `VVM final.zip` source: App.tsx, pages, MentorPortal.tsx, store.ts, classroom.ts, prants.ts, regions.ts, studentData.ts, adminResources.ts, portalNotifications.ts. Newer app persists demo data in browser storage; this database does not connect to it yet.
- Prior read-only live review of https://marvelous-peony-cbef7d.netlify.app covered built-in demo dashboards, public registration/login, mentor pages and generic scholarship screens. Not a new end-to-end live test. Newer uploaded source and prior live evidence define feature scope, while GitHub main is the branch base. This discrepancy requires team coordination before integration. No source or live records changed.
- Requirements: prior proposed Relational Database Design Report; 12 October MoM, written Queries Regarding Website Development (national-only flag), Document.pdf bank-details requirement and conversation notes about 18 class-wise national winners and ₹2,000/month. Other unimplemented meeting requirements excluded; see Pending Decisions.

## 2. Final table inventory and data dictionary
Each table and exact definition is recorded in [Data_Dictionary.md](Data_Dictionary.md) (all attributes, types, lengths/precision, nulls, defaults, PK/FK/UQ/CHECK and indexes). Table-purpose notes and SQL comments identify how each is used. Schema files are the single authoritative DDL.

### 01 reference and accounts (7)
- **`states`** — Reference list for the existing state dropdown.
- **`prants`** — VVM Prant selection and regional filtering.
- **`schools`** — School dropdown and school-based rank.
- **`standards`** — Class 6 to 11.
- **`subjects`** — Assignments, quizzes, resources and queries share subject labels.
- **`users`** — Common account details for Students, Mentors and Admins.
- **`files`** — Metadata for secure stored attachments and photos.

### 02 profiles and auth (7)
- **`students`** — Student-only profile.
- **`mentors`** — Mentor-only profile.
- **`terms_acceptances`** — Registration checkbox audit.
- **`login_logs`** — Sign-in activity required earlier in conversation.
- **`auth_sessions`** — Authenticated web sessions, not mentoring sessions.
- **`user_preferences`** — Student settings and user display choices.
- **`system_settings`** — Current admin settings switches.

### 03 mentor allocation (1)
- **`mentor_assignments`** — Many-to-many student-to-mentor mapping.

### 04 assignments and submissions (6)
- **`assignments`** — Mentor-created assignments/worksheets.
- **`assignment_recipients`** — Snapshot of class-based assigned students.
- **`assignment_files`** — Multiple worksheet or reference attachments.
- **`submissions`** — Student answer and submitted timestamp.
- **`submission_files`** — Multiple uploaded answer files.
- **`evaluations`** — Current marks and feedback.

### 05 quizzes (6)
- **`quizzes`** — Quiz header.
- **`quiz_recipients`** — Class-based quiz recipients.
- **`quiz_questions`** — Questions in a quiz.
- **`quiz_options`** — Four answer options, including correct choice.
- **`quiz_attempts`** — Attempt or mentor-entered score.
- **`quiz_answers`** — Selected choice for each question.

### 06 resources queries sessions (3)
- **`resources`** — Mentor and admin resource library.
- **`student_queries`** — Existing one-question / one-response workflow.
- **`mentoring_sessions`** — Upcoming mentoring sessions.

### 07 notifications achievements points (6)
- **`announcements`** — Admin’s announcement list.
- **`notifications`** — Shared event message.
- **`notification_recipients`** — Each user’s read state.
- **`acknowledgements`** — Existing student acknowledgement list prototype.
- **`achievements`** — Admin achievements and certificate records.
- **`student_points`** — Current five leaderboard categories.

### 08 scholarship (11)
- **`vvm_cycles`** — Annual competition identity.
- **`vvm_participations`** — Authoritative student competition record.
- **`national_winners`** — National winner subtype and official class rank.
- **`zonal_winners`** — Zonal winner subtype.
- **`scholarship_programs`** — Current admin scholarship cards and real program.
- **`scholarship_applications`** — Current application / admin decision screen.
- **`scholarship_awards`** — Eligibility flag / amount for verified national winner.
- **`scholarship_months`** — One monthly obligation/status per award.
- **`scholarship_month_assignments`** — Mandatory assignment evidence for monthly check.
- **`bank_details`** — Restricted beneficiary payment profile.
- **`scholarship_transactions`** — Monthly disbursement attempt and recorded receipt.

## 3. Relationships and integrity
[Editable Mermaid ER diagram](ER_Diagram.mmd) includes all FK edges; multiple edges between the same tables are deliberate for separate roles or composite keys. users to students/mentors is a 1:0..1 profile; student/mentor allocation is M:N; assignment/quiz recipients are M:N; submission/evaluation (current) and quiz attempt are 1:0..1 per recipient. Each quiz has 1:M questions and options; answer FKs tie selected option and question to same quiz. Scholarship participation links existing student/class/cycle; national and zonal winner subtypes link to participation, award to national winner and program, award to monthly records, evidence to assignments/submissions, transaction to month and beneficiary. Restrictive history retention; no uncontrolled cascades. Unique generated keys enforce one active pair and at most one current successful settlement per month. Additional two profile_role columns and composite user identity key constrain matching roles. The circular users/files photo reference is added after files exists. See dictionary for exact key pairs.

## 4. Page mapping and query reference
[UI_to_Database_Mapping.md](UI_to_Database_Mapping.md) records all public, student, mentor and admin routes in the newer snapshot, significant actions/fields, sources, and mapping to query files. [Query_Catalog.md](Query_Catalog.md) describes each actual named query, bindings, purpose and operations. See source SQL for exact join/filter and return columns; README describes validation and multi-statement transaction recipes. Authenticated actor must be derived from server session; ownership guards are defense-in-depth, not independent authorization. Shared API not implemented. No direct browser database access.

## 5. Views and calculations
| View | Purpose / formula |
|---|---|
| v_last_login | MAX successful attempted_at per known user; no success means missing/NULL in join |
| v_active_mentor_students | Active allocation and active student/mentor users, one active pair |
| v_assignment_status | One row per nonwithdrawn recipient: pending/overdue if no submission; under review if submission but no evaluation; marked if evaluation exists (zero is valid); lateness separate |
| v_quiz_totals | Sum question marks, zero if no questions; publishing requires positive total and valid options |
| v_marked_items | UNION ALL of graded assignments and scored quizzes normalized using maxima; missing marks excluded |
| v_student_progress | AVG(earned/max_marks×10), rounded to 1 decimal ×10; no marks → 0 progress, avg NULL. Source classroom.ts uses equal weight per marked item, not a completion percentage |
| v_subject_results | Sum earned and available marks, 100×earned/available, NULL for zero denominator |
| v_leaderboard | Sum five categories, default 0; RANK over descending points; ties share rank. Admin/mentor scoped ranks calculated after filtering; student own rank only pending privacy decision |
| v_monthly_scholarship_status | Monthly amount/status plus evidence required count and met count; no bank profile refs |

## 6. Scholarship lifecycle
Official VVM data establishes participation/cycle and verified winners, not self-report or portal rank. National winner rank is 1–3 per class, classes 6–11; unique rank slots permit at most 18. Zonal winner alone does not get this national scholarship. Proposed value INR 2,000 per eligible month, configure only after authorized sign-off. Create entitlement from verified national winner and matching program cycle, create one monthly record, collect mandatory assignment evidence including missing work and first submission timestamp, hold missing/late/empty months, review only complete timely evidence with verified beneficiary. Approved amount is snapshot, not a transfer. Finance authorized actor records transaction evidence only; month becomes paid only on independently confirmed settlement, month lock plus unique successful key prevents duplicate success; failed attempts retained, reversals held for reconciliation. No money transfer integration, raw account or IFSC in ordinary database, guardian/beneficiary handling pending. Restricted bank_details rows reference an approved vault/provider; finance masks details and student sees own permitted status only.

## 7. Validation, testing and implementation limitations
Static check executed successfully: 47 tables, 89 FK definitions have matching unique key types, 9 views, 47 query files / 181 named statements, bootstrap paths present. Python runtime harness compiled. The test suite includes synthetic fixtures and 32 planned runtime test cases against disposable MySQL, not production. Actual MySQL client/server unavailable in the authoring environment; SQL execution, concurrency/lock behavior, constraints, query coverage and frontend build are NOT runtime verified. The suite documents remaining integration cases. No backend already exists: authentication, secure storage, finance authority, transactional authorization and real notification delivery are application contracts not delivered APIs. Do not deploy or import actual data before verification.

## 8. Setup, evolution, scope decisions
See [database README](../README.md) for exact bootstrap and prepared parameter invocation, transaction/permission recipes and database setup, [testing README](../../tests/database/README.md) for separate test instructions, [migration README](../08_Migrations/README.md) for version 001 and future forward migrations, [changelog](Schema_and_Migration_Changelog.md) and [pending decisions](Pending_Decisions.md). No stored procedures/triggers were necessary for this proposed service-mediated design; raw DB privileges must be restricted and transaction rules tested. No 07_Testing within database; tests are in repository-root tests/database/. No empty procedure/trigger folders. In a future change, update source mapping, add migration and affected SQL, tests, diagrams, dictionary, catalogue and documentation; do not rebuild deployed DB or overwrite historical evidence.

## 9. File-by-file repository inventory
Paths relative to project root; all files are new. Schema groups execute in numeric order; query/view dependencies are documented within files; tests never enter database/.

- `database/01_Schema/01_reference_and_accounts.sql`: Ordered domain DDL, keys, constraints and comments. Run only via bootstrap.
- `database/01_Schema/02_profiles_and_auth.sql`: Ordered domain DDL, keys, constraints and comments. Run only via bootstrap.
- `database/01_Schema/03_mentor_allocation.sql`: Ordered domain DDL, keys, constraints and comments. Run only via bootstrap.
- `database/01_Schema/04_assignments_and_submissions.sql`: Ordered domain DDL, keys, constraints and comments. Run only via bootstrap.
- `database/01_Schema/05_quizzes.sql`: Ordered domain DDL, keys, constraints and comments. Run only via bootstrap.
- `database/01_Schema/06_resources_queries_sessions.sql`: Ordered domain DDL, keys, constraints and comments. Run only via bootstrap.
- `database/01_Schema/07_notifications_achievements_points.sql`: Ordered domain DDL, keys, constraints and comments. Run only via bootstrap.
- `database/01_Schema/08_scholarship.sql`: Ordered domain DDL, keys, constraints and comments. Run only via bootstrap.
- `database/02_Queries/Admin/achievements.sql`: Admin: Admin achievement/certificate records. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/allocation.sql`: Admin: Admin only, active student/mentor mapping. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/assignments.sql`: Admin: Admin read-only monitoring; no unapproved admin task workflow. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/dashboard.sql`: Admin: Admin only: aggregate portal counts. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/leaderboard.sql`: Admin: Admin authorized leaderboard; filter cohort then rank; no automatic scoring policy. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/mentors.sql`: Admin: Admin-only account/profile management; use registration inserts in a transaction; never public admin creation. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/notifications.sql`: Admin: Admin announcements and inbox. Publish with notification and recipients in one transaction. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/reports.sql`: Admin: Admin aggregate report datasets; CSV formatting at app layer. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/resources.sql`: Admin: Admin resource management and inspection; mentor-owned edits not assumed. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/scholarships.sql`: Admin: Admin overview; finance-only extended writes in Scholarship/. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/settings.sql`: Admin: Admin only system singleton; common auth file for own password. Prepared templates; do not bootstrap.
- `database/02_Queries/Admin/students.sql`: Admin: Admin-only account/profile management; use registration inserts in a transaction; never public admin creation. Prepared templates; do not bootstrap.
- `database/02_Queries/Authentication/login_and_logout.sql`: Authentication: Server authentication only; no credential comparison inside raw SQL. Forgot page is disabled in newer demo. Prepared templates; do not bootstrap.
- `database/02_Queries/Authentication/profile_and_settings.sql`: Authentication: Shared identity settings; server verifies current password before password change. Prepared templates; do not bootstrap.
- `database/02_Queries/Authentication/registration.sql`: Authentication: Register student/mentor (never public admin creation); shared reference lists and transaction steps. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/assignments.sql`: Mentor: Assignment creation/edit/close/archive with recipient snapshot and attachments. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/dashboard.sql`: Mentor: Mentor dashboard; independent scalar subqueries prevent inflated counts. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/leaderboard.sql`: Mentor: Rank within mentor roster; no unrestricted peer PII. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/notifications.sql`: Mentor: Mentor inbox and badge. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/profile.sql`: Mentor: Mentor-only fields; identity/password common auth file. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/progress.sql`: Mentor: Current mean normalized scores shown for active roster; additionally per mentor status counts. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/queries.sql`: Mentor: Mentor answers questions from allocated students only. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/quizzes.sql`: Mentor: Create quiz and questions/options/recipient snapshot within one transaction; freeze structure on first attempt. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/resources.sql`: Mentor: Own materials and published shared admin resources; create, edit, archive. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/review_work.sql`: Mentor: Read and grade own assignment submissions, not every shared student. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/sessions.sql`: Mentor: Schedule/modify/cancel mentoring sessions. Prepared templates; do not bootstrap.
- `database/02_Queries/Mentor/students.sql`: Mentor: Mentor roster; search assigned students only. Prepared templates; do not bootstrap.
- `database/02_Queries/Scholarship/awards.sql`: Scholarship: Finance-authorized admin; confirm policy before enabling writes. Prepared templates; do not bootstrap.
- `database/02_Queries/Scholarship/bank_details.sql`: Scholarship: Restricted finance access; only masked data and approved external reference; no actual bank account numbers. Prepared templates; do not bootstrap.
- `database/02_Queries/Scholarship/monthly_eligibility.sql`: Scholarship: Finance only; policy month window is explicit and must be approved. Lock award/month and relevant assignment/submission rows. Prepared templates; do not bootstrap.
- `database/02_Queries/Scholarship/official_winners.sql`: Scholarship: Finance-authorized admin only; verified official records, not portal rank. Prepared templates; do not bootstrap.
- `database/02_Queries/Scholarship/transactions.sql`: Scholarship: Recordkeeping only, no gateway or transfer. Finance role verified externally. Lock month and beneficiary; use one transaction. Prepared templates; do not bootstrap.
- `database/02_Queries/Shared/events.sql`: Internal event persistence, called by authorized service after source operation succeeds. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/acknowledgements.sql`: Student: Prototype own acknowledgement list, no new reply workflow. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/assignments.sql`: Student: Own assignment list/detail and authorized private attachment metadata. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/dashboard.sql`: Student: Own summary and allocated mentors, upcoming sessions. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/doubts.sql`: Student: Own question list/detail and raise query. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/leaderboard.sql`: Student: Personal rank default; peer visibility policy pending. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/lectures.sql`: Student: Read eligible published admin or allocated mentor resources, including private file metadata. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/notifications.sql`: Student: Own inbox and mark read. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/profile.sql`: Student: Own student profile and approved self-editable fields. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/quizzes.sql`: Student: Own quizzes and one attempt; never return correct flag to client. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/results.sql`: Student: Own subject aggregates and progress. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/scholarship.sql`: Student: Own application and award/month status, no banking identifiers. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/search.sql`: Student: Search authorized existing assignment/lecture/query content; search does not expand access. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/settings.sql`: Student: Own notification/display settings; use Authentication/profile_and_settings.sql for password/identity. Prepared templates; do not bootstrap.
- `database/02_Queries/Student/submissions.sql`: Student: Own submission history, evaluation and attachment metadata. Prepared templates; do not bootstrap.
- `database/03_Views/01_portal_views.sql`: Shared derived calculations; run after schema.
- `database/06_Seed_Data/01_reference.sql`: UI reference data only; after schema/views; review labels.
- `database/08_Migrations/README.md`: Version 001 bootstrap/migration separation and future instructions.
- `database/09_Documentation/Data_Dictionary.md`: Exact implemented schema columns and constraints plus purpose/validation.
- `database/09_Documentation/Database_Design_Report.md`: This report, actual inventory and handover.
- `database/09_Documentation/ER_Diagram.mmd`: Editable Mermaid FK relationships and cardinality diagram.
- `database/09_Documentation/Pending_Decisions.md`: Unapproved rules, scope and integration limitations.
- `database/09_Documentation/Query_Catalog.md`: Named queries by file, inputs and purposes.
- `database/09_Documentation/Schema_and_Migration_Changelog.md`: Baseline/version and future change record.
- `database/09_Documentation/UI_to_Database_Mapping.md`: Route/field/action-to-table and query matrix.
- `database/README.md`: Local setup, execution order, roles, integration or testing guide.
- `database/bootstrap.sql`: MySQL client installation order; only empty development DB.
- `tests/database/README.md`: Local setup, execution order, roles, integration or testing guide.
- `tests/database/fixtures/example.sql`: Synthetic data for disposable runtime tests only.
- `tests/database/queries/cases.json`: Runtime test specifications for queries; runner loads after fixture.
- `tests/database/run_mysql_tests.py`: Creates disposable test database, runs bootstrap/fixtures/cases, cleans up.
- `tests/database/schema/cases.json`: Runtime test specifications for schema; runner loads after fixture.
- `tests/database/schema/static_check.py`: Static DDL/FK/SQL file inventory checker; run from repository root.
- `tests/database/scholarship/cases.json`: Runtime test specifications for scholarship; runner loads after fixture.

## 10. Handover
Database-only work is intended for the separate `database` branch based on main. GitHub repository metadata reported collaborator push permission, but the integration returned HTTP 403 (Resource not accessible by integration) when creating the branch. No remote branch/commit was created; main is unmodified. The original team repository remains unchanged. The user subsequently selected a dedicated database repository: https://github.com/paridhimuttyamwar/VVM_database. This candidate is prepared for its database branch; remote commit verification is reported separately, not embedded in this document. Run the disposable MySQL suite, review the files, then create the branch and commit only database/ and tests/database/. All SQL remains a development candidate until team runtime tests and policy sign-off.
