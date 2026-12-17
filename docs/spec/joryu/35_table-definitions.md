# 35 · Tables

- Input documents: P2 system requirements (J2 approved, A004-DEC-06), `_db/registry.yaml`
- Revision: v1.1 2026-12-11 P3 draft after independent review (PROVISIONAL until J3)
- IDs omit the `A004-` prefix inside this app's documents; registry, ADRs, tasks and commits use full IDs.

Storage: Drift on SQLCipher (AES-256), key in Android Keystore (ADR-0002). Media as AES-GCM files.

| TBL | Name | Columns | Indexes | Storage | Retention |
|---|---|---|---|---|---|
| TBL-01 | entry | id TEXT PK (UUIDv7), created_at, local_date, mode CODE-MODE, mood INT 1-5, body TEXT (plain text of the blocks), layout_id, frame_id, colour, sticker_json (sticker layer), blocks_json NULL (schema v2, CR-016), branch_id NULL FK branch.id ON DELETE SET NULL (schema v3, CR-020), title NULL (schema v4, CR-029), stamped_at_ms NULL INT (schema v4, CR-029), deleted_at NULL, updated_at | idx(local_date), idx(deleted_at) | DB (SQLCipher) | Trash 30 days then purge |
| TBL-02 | media_item | id PK, entry_id FK, kind CODE-MEDIA, file_name, duration_ms, bytes, slot | idx(entry_id) | DB | With entry |
| TBL-03 | tag | id PK, name UNIQUE | unique(name) | DB | Hidden when unused |
| TBL-04 | entry_tag | entry_id, tag_id PK(both) | idx(tag_id) | DB | With entry |
| TBL-05 | template_state | template_id PK, pack_id, unlocked_at, source CODE-UNLOCK | — | DB | Until uninstall |
| TBL-06 | profile | id=1, display_name, avatar_kind CODE-AVATAR, avatar_ref, main_mode | — | DB | Until uninstall |
| TBL-07 | settings | key PK, value (lock_enabled, pin_hash, pin_fail_count, lockout_until, reminder_time, age_group, consent_state, us_opt_out, holdout_cohort, ad_last_interstitial_at, ad_interstitials_today, schema_version) | — | DB | Until uninstall |
| TBL-08 | entitlement | sku PK, state, purchase_token_hash, verified_at | — | DB | Re-checked with Play on start |
| TBL-09 | branch | id TEXT PK (UUIDv7), name TEXT 1-40 chars (user content, RULE-07), colour NULL (page colour id), parent_id NULL FK branch.id ON DELETE SET NULL (two levels), sort INT, created_at | PK only | DB (SQLCipher) | Until the user deletes it (pages stay, CR-020) |
| TBL-FILE-01 | media files | encrypted blobs | — | files/media | with entry |
