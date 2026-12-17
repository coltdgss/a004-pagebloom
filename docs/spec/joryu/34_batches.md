# 34 · Background jobs

- Input documents: P2 system requirements (J2 approved, A004-DEC-06), `_db/registry.yaml`
- Revision: v1.1 2026-12-11 P3 draft after independent review (PROVISIONAL until J3)
- IDs omit the `A004-` prefix inside this app's documents; registry, ADRs, tasks and commits use full IDs.

| BAT | Name | Schedule / trigger | Input | Output | Does | Error / rerun |
|---|---|---|---|---|---|---|
| BAT-01 | App start jobs | Each cold start | schema_version, entitlement cache | migrated DB, refreshed entitlement/consent | DB migration (NFR-MIG-01), entitlement refresh (IF-BILLING), consent refresh (IF-UMP) | Retry next start; migration failure = keep old DB untouched, show MSG-E-09 with Export backup action |
| BAT-02 | Trash purge | Daily WorkManager periodic job, no device constraints | entry.deleted_at | rows + media files removed | Delete entries where now - deleted_at > 30 days, and their files | Idempotent; rerun next day |
| BAT-03 | Daily reminder | AlarmManager inexact at reminder_time; re-armed on BOOT_COMPLETED and TIMEZONE_CHANGED | reminder_time, today entries | notification MSG-I-05 | Post notification if no entry today (fixed text, RULE-07) | Missed alarm skipped; never stacked |
| BAT-04 | Widget refresh | On entry save; WorkManager one-off at next local midnight | entries | widget streak | Update streak count | Next save refreshes |
