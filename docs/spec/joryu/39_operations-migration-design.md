# 39 · Operations and migration

- Input documents: P2 system requirements (J2 approved, A004-DEC-06), `_db/registry.yaml`
- Revision: v1.1 2026-12-11 P3 draft after independent review (PROVISIONAL until J3)
- IDs omit the `A004-` prefix inside this app's documents; registry, ADRs, tasks and commits use full IDs.

## Operations (one person + AI)
- Monitoring: Android vitals crash < 1.09%, ANR < 0.47% (NFR-AVL-02); Crashlytics non-fatals for BAT-01..04, IF errors; AdMob policy center weekly; store reviews daily during soft launch.
- Release: staged rollout 5% -> 20% -> 100%; Remote Config only for FN-21 holdout.
- Console permissions: Owner only (Play, AdMob, Firebase); AI has none.
- Backup of the app itself: upload key + keystore in 2 places (governance).

## Migration
- DB schema_version in TBL-07; Drift step migrations tested from N-1 and N-2 (NFR-MIG-01); failure keeps old DB file and shows MSG-E-09.
- Device change: password backup file (full) or device-to-device transfer (full); Google cloud backup restores text and moods only (CR-002).
- No package change (new app).
