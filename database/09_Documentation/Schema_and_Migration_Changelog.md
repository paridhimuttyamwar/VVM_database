# v001 — initial development baseline
22 December 2026. GitHub main baseline: 0d12e11b7c323ff74c5799476b584d1b07015f62. Newer VVM final.zip and prior deployed-site inspection inform the feature scope; no frontend modifications.
- 47 domain tables, including 11 scholarship tables, nine views (seven requested plus quiz totals and marked items), page-specific SQL, migrations guidance, standalone test suite.
- Strengthened proposed schema with composite role/profile FK, unique active allocation and successful settlement generated keys. Reference lists use current frontend strings; official approval pending. No other unimplemented meeting work.
- Status: candidate, static validation only; MySQL runtime tests pending.
Future edits: add a numbered migration, record source commit/routes and change reason; update bootstrap, ERD, affected queries, mapping, test expectations, report and install instructions. Keep applied migration immutable; do not reset installed database or remove historical records.
