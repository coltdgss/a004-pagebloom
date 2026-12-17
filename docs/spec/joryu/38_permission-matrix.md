# 38 · Permissions

- Input documents: P2 system requirements (J2 approved, A004-DEC-06), `_db/registry.yaml`
- Revision: v1.1 2026-12-11 P3 draft after independent review (PROVISIONAL until J3)
- IDs omit the `A004-` prefix inside this app's documents; registry, ADRs, tasks and commits use full IDs.

Single actor (user); no roles. System permissions only:

| Permission | Needed by | When asked |
|---|---|---|
| RECORD_AUDIO | FN-02 | On first Voice tap, with MSG-I-02 explanation |
| RECEIVE_BOOT_COMPLETED | FN-11 (BAT-03) | Normal permission, no prompt |
| POST_NOTIFICATIONS | FN-11 | After user sets a reminder (STD-SCR-11), not before 2nd entry (RULE-09) |
| USE_BIOMETRIC | FN-10 | Normal permission; prompt only when Lock turned on |
| INTERNET / ACCESS_NETWORK_STATE | FN-12/13, IF-ADMOB/UMP | Normal permissions |
| com.google.android.gms.permission.AD_ID | IF-ADMOB | Declared; NPA/child flags per RULE-08/11 |
| (not requested) CAMERA, READ_MEDIA_IMAGES | FN-03/04 | ML Kit scanner + Photo Picker + camera intent need no app permission |
