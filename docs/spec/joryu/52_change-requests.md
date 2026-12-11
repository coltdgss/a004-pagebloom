# 52 · Change requests

- Input documents: P2 (J2, A004-DEC-06), P3 (J3, A004-DEC-07), P4 (J4, A004-DEC-09), `_db/cr.yaml`
- Revision: v1.3 2026-12-12 (generated from `_db/cr.yaml`)
- IDs omit the `A004-` prefix inside this app's documents; registry, ADRs, tasks and commits use full IDs.

| CR | Change | Reason | Impact | Size | Status |
|---|---|---|---|---|---|
| A004-CR-001 | Add FN-22 rating prompt (Should, BR-02) using STD-SCR-09 | BR-02 (rating >= 4.5) had no FN that asks happy users to rate | FN-22, SCR-21, AC FN22-01..03 | S | approved-applied (Owner 2026-12-11 (J3 card)) |
| A004-CR-002 | FN-20 backup: Google Auto Backup holds text/mood DB only (25 MB cap, client-side encrypted, Android 9+); photos and voice only in the password file and device-to-device transfer; add Trash AC TR-01/02 | Platform facts found in P3: 25 MB Auto Backup quota; Keystore keys don't travel with backups; requireFlags blocks backup on Android 8.x | FN-20, AC FN20-01..03, SCR-17, SCR-19, BAT-02, ADR-0002 | M | approved-applied (Owner 2026-12-11 (J3 card)) |
| A004-CR-003 | FN-03 scan via ML Kit Document Scanner: no CAMERA permission; AC FN03-03 becomes 'scanner unavailable -> add photo instead' | Scanner runs in Google Play services with its own camera permission; fewer permissions for a diary app | FN-03, AC FN03-02/03, IF-MLKIT, PERM table | S | approved-applied (Owner 2026-12-11 (J3 card)) |
| A004-CR-004 | AC FN20-03 reworded: nothing goes to GSS or ad/analytics partners; system backup only with client-side encryption (ADR-0001 amended); AC FN12-04 added: under 13 the Remove ads row and SCR-15 are hidden (RULE-11) | Independent P3 review findings 1 and 3 | FN-12, FN-20, ADR-0001 | S | approved-applied (Owner 2026-12-11 (J3 card)) |
| A004-CR-005 | RULE-11 + AC FN13-03: under 13 gets no ads at all and free packs (P-022); AC FN02-01 reworded to 'hold the record button in the voice panel'; AC FN01-02 quotes MSG-V-01 'Pick a mood to save.'; RULE-05 clarified to the shared page's mood (P-021) | P4 W0 independent review findings 1, 2, 7, 11 | RULE-05, RULE-11, AC FN13-03, AC FN02-01, AC FN01-02, SCR-07, SCR-09, AD-03, AD-04 | S | approved-applied (A004-DEC-09) |
| A004-CR-006 | EVT-SCR19-02 uses MSG-W-05 (was MSG-W-03); EVT-SCR13-05 'Do not sell' moves inside the Privacy options form (AC FN19-05); EVT-SCR13-02 order is time picker then SCR-20; EVT-SCR04-01 measure corrected; new AC TR-03, FN20-04, FN20-05 (export as text; planned as FN20-03, renumbered because CR-004 already uses that ID) for STD-SCR-10 rows shown in SCR-17. | AI (independent review) | SCR-13, SCR-17, SCR-19, SCR-04 specs; 3 AC; no table or SDK change | S | approved-applied (A004-DEC-09) |
