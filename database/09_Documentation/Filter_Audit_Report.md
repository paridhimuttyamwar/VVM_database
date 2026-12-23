# v002 — filter audit and regression results
23 December 2026. Compared the December frontend source snapshot with the database branch at cf6aa83316715c521318a0bfe754cbba4cba15f0. No frontend or real database was changed.

## What was fixed
| Page | Combined SQL parameters |
|---|---|
| Admin students | status, prant_id, district, city, standard_id, search (includes school) |
| Admin mentors | status, prant_id, district, city, search (includes expertise/education/institution) |
| Mentor students | standard_id, search |
| Mentor assignments | standard_id, status, search |
| Mentor quizzes | standard_id |
| Mentor resources | standard_id, subject_id, kind, status, search |
| Mentor review work | standard_id, assignment_id, work_status, submission_id |
| Mentor progress | standard_id on roster and counts |
| Student assignments | assignment_id, work_status, subject_id, search |
| Student submissions | submission_id, work_status, search |
| Student lectures | resource_id, subject_id, kind, search |
| Admin assignments | mentor_id, status, search |
| Admin resources | source_role, type, search |
| Admin achievements | type, search |
| Admin scholarship program list | status, search (read-only) |
| Admin leaderboard | existing standard_id, prant_id, school_id; verified representative combinations and ranks |
| Mentor leaderboard | existing roster-only class filter; verified representative combinations |

Added role-specific Prant/district/city option queries. Mentor district was absent; added nullable VARCHAR(100) to mentors and to profile creation/edit templates. Fresh installs include it; existing v001 databases use 002_mentor_district.sql once. No new tables or payment changes. Existing unknown districts stay NULL.

## Backend binding contract
- Bind every named parameter. Map “All”/unselected to SQL NULL, not the literal string “All”; trim search, bind NULL or empty string when cleared. Search uses literal substring matching (LOCATE), not wildcard interpretation.
- Map IDs from reference dropdowns to their numeric IDs; validate known classes/IDs, supported enum values, and pagination. Invalid inputs should return a validation error rather than expand scope. Use prepared bindings and server-provided actor ID.
- Map student assignments Pending/Overdue/Submitted/Marked to pending/overdue/under_review/marked; submission Under Review/Evaluated to under_review/marked; mentor review todo/done likewise. For type chips, use kind=notes (notes/pdf/document), video or link. Admin type=document includes notes; source_role=admin or mentor. Map capitalized UI labels to SQL enums, e.g. Active -> active.
- Keep mentor owner/student recipient restrictions independent of optional filters. Published global admin resources remain visible under a class filter; class-specific resources match the selected class. Shared drafts do not appear in the mentor/student library.
- When Prant changes reset district and city; when district changes reset city. Reset page offset on filter changes. Dropdown queries return existing stored values, not an official geographical hierarchy.
- Limit/offset queries order before slicing, with ID tie-breakers. Leaderboard cohort rank is computed before pagination; ties share rank. Broad peer visibility remains pending permission approval.

## Executed tests
- Static checker PASS: 47 tables, 89 foreign keys, 9 views, 47 query files, 187 named statements.
- Filter matrix: 318 passed, 0 failed in SQLite compatibility mode using actual SELECT templates, actual adapted views, synthetic records, named parameter binding and independently specified expected record IDs. Exhaustive on/off subsets of one representative value per supported parameter (not every possible database value), alternate status/type values, clearing search, no-match cases, literal %, pagination, rank ties, role/owner/recipient scope, cascading options. Native SQL syntax/DDL, collation, MySQL constraints, transactions and query performance are **not** proved by this check.
- MySQL client/server unavailable here. Native MySQL mode and existing schema/smoke suite still require execution on a disposable server. Run from repo root:
  - python tests/database/filter_matrix.py
  - python tests/database/filter_matrix.py --login-path YOUR_TEST_LOGIN_PATH
  - python tests/database/run_mysql_tests.py --login-path YOUR_TEST_LOGIN_PATH
- No frontend connection exists; actual UI reset behavior, dropdown labels, every CRUD operation, file access, auth, transactions, report/summary calculation definitions, performance and end-to-end authorization not certified. Original planned scope excluded structured subject/PhD filters, expanded leaderboards and other unimplemented meeting requirements; no broader peer visibility was introduced. Global student search is still limited to existing title query. No real student or financial records used.
