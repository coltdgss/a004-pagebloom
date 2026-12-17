# 33 · Interfaces (SDK)

- Input documents: P2 system requirements (J2 approved, A004-DEC-06), `_db/registry.yaml`
- Revision: v1.1 2026-12-11 P3 draft after independent review (PROVISIONAL until J3)
- IDs omit the `A004-` prefix inside this app's documents; registry, ADRs, tasks and commits use full IDs.

| IF | Counterpart | Direction / timing | Sync | Offline / error / retry | Monitoring |
|---|---|---|---|---|---|
| IF-UMP | Google UMP | out: consent request, first run + Privacy options | async | use stored state; no ads until consent known | Crashlytics non-fatal |
| IF-AGE | Play age signals | in: age range, first run + weekly | async | treat as under 18 until known (NEEDS-CONFIRMATION: API availability per market) | non-fatal |
| IF-ADMOB | AdMob + mediation | out: ad requests per AD-01..04 | async | no fill/offline: collapse slot, never block UI | fill_by_placement |
| IF-BILLING | Play Billing | in/out: purchase, acknowledge, restore | async | error: state unchanged, MSG-E-06; retry at next start (BAT-01) | purchase events |
| IF-CRASH | Crashlytics | out: crash reports, no content | async | queued until online | Firebase console |
| IF-ANALYTICS | Firebase Analytics | out: gss_* events only, off under 13 | async | queued | G-001 |
| IF-MLKIT | ML Kit Document Scanner (Play services) | in: scanned image | async (system UI) | unavailable -> MSG-E-04, photo instead (CR-003) | non-fatal |
| IF-BACKUP | Android Auto Backup / D2D | system | system | DB only to cloud (25 MB, client-side encrypted); media D2D only (CR-002) | — |
| IF-SHARE | Share sheet | out: PNG / backup file | sync | user cancel = no-op | — |
| IF-RC | Firebase Remote Config (FN-21, new) | in: holdout cohort flag | async | default: not in holdout | NEEDS-CONFIRMATION (data row) |
