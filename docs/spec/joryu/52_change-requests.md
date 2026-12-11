# 52 · Change requests

- Input documents: P2 system requirements (J2 approved, A004-DEC-06), `_db/registry.yaml`
- Revision: v1.1 2026-12-11 P3 draft after independent review (PROVISIONAL until J3)
- IDs omit the `A004-` prefix inside this app's documents; registry, ADRs, tasks and commits use full IDs.

| CR | Change | Reason | Impact | Size | Status |
|---|---|---|---|---|---|
| A004-CR-004 | AC FN20-03 reworded: nothing goes to GSS or ad/analytics partners; system backup only with client-side encryption (ADR-0001 amended); AC FN12-04 added: under 13 the Remove ads row and SCR-15 are hidden (RULE-11) | Independent P3 review findings 1 and 3 | FN-12, FN-20, ADR-0001 | S | approved and applied (J3, A004-DEC-07) |
| A004-CR-001 | Add FN-22 rating prompt (Should, BR-02) using STD-SCR-09 | BR-02 (rating >= 4.5) had no FN that asks happy users to rate | FN-22, SCR-21, AC FN22-01..03 | S | approved and applied (J3, A004-DEC-07) |
| A004-CR-002 | FN-20 backup: Google Auto Backup holds text/mood DB only (25 MB cap, client-side encrypted, Android 9+); photos and voice only in the password file and device-to-device transfer; add Trash AC TR-01/02 | Platform facts found in P3: 25 MB Auto Backup quota; Keystore keys don't travel with backups; requireFlags blocks backup on Android 8.x | FN-20, AC FN20-01..03, SCR-17, SCR-19, BAT-02, ADR-0002 | M | approved and applied (J3, A004-DEC-07) |
| A004-CR-003 | FN-03 scan via ML Kit Document Scanner: no CAMERA permission; AC FN03-03 becomes 'scanner unavailable -> add photo instead' | Scanner runs in Google Play services with its own camera permission; fewer permissions for a diary app | FN-03, AC FN03-02/03, IF-MLKIT, PERM table | S | approved and applied (J3, A004-DEC-07) |
