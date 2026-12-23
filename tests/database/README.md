# Srijan database tests — isolated from implementation

Run static checks from the repository root:
```sh
python tests/database/schema/static_check.py
```
Static test verifies inventory, compatible unique FK references, named query files and bootstrap paths. It is not a full SQL syntax parser and does not prove MySQL behavior or security.

Runtime tests need MySQL 8.0.16+ client/server and an isolated test server account permitted to create and drop disposable databases. Configure an approved MySQL login path locally through `mysql_config_editor` (ask your DB administrator for host/user and enter password interactively; do not put credentials in Git). Run:
```sh
python tests/database/run_mysql_tests.py --login-path YOUR_TEST_LOGIN_PATH
```
The runner creates a random `srijan_test_...` database, installs the exact ordered bootstrap files, loads synthetic fixtures, runs positive and negative cases, then drops only that random database. Never use a production server. Tests use fixed fictional parameter values from JSON; the runner is NOT a production query binder. Expected-failure cases check nonzero MySQL exit; inspect unexpected errors and strengthen specific error code assertions before release.

## Status
Static check passed in authoring environment. No MySQL server/client was available, so the runtime suite has **not been executed**. Python runner compiled successfully. Runtime tests cover key/FK failures, role mismatch, quiz integrity, progress calculations, scope examples, tie ranks, basic scholarship hold/beneficiary/duplicate attempt and unique successful-month safeguards.

Remaining backend/integration cases: real authorization and server-role enforcement, authentication hash verification/rate limiting, failed registration rollback, file ACL checks and object storage, publish transaction validation, resubmission/evaluation race and max score rules, concurrent settlement under lock, payment reversal/retry reconciliation, revoked/missing beneficiary, full 18-slot cycle capacity, application review gating, invalid month windows, no required work hold, end-to-end page operations and migration testing with real MySQL. No claim these are implemented or passed. Validate with team before using any production data.

## Filter regression matrix (v002)
Run `python tests/database/filter_matrix.py` for the logic-only SQLite compatibility check: 318 passed, 0 failed in authoring environment. Run `python tests/database/filter_matrix.py --login-path YOUR_TEST_LOGIN_PATH` on an approved isolated MySQL server for native verification of the same cases. Native MySQL and full smoke suite have not been run. See database/09_Documentation/Filter_Audit_Report.md.
