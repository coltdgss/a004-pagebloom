# 32 · Services and repositories

- Input documents: P2 system requirements (J2 approved, A004-DEC-06), `_db/registry.yaml`
- Revision: v1.1 2026-12-11 P3 draft after independent review (PROVISIONAL until J3)
- IDs omit the `A004-` prefix inside this app's documents; registry, ADRs, tasks and commits use full IDs.

Granularity: SVC per use case; REPO per aggregate, read/write split; BFF N/A.

| SVC | Name | Does | Repositories |
|---|---|---|---|
| SVC-01 | OnboardingService | age, consent hand-off, mode, profile | REPO-PROFILE-R, REPO-PROFILE-W, REPO-SETTINGS-W |
| SVC-02 | EntryService | create, update, delete to trash, restore, purge | REPO-ENTRY-R, REPO-ENTRY-W |
| SVC-03 | MediaService | record voice, import photo (compress <= 300 KB), scan via IF-MLKIT, encrypt files | REPO-ENTRY-W |
| SVC-04 | TemplateService | list layouts/frames by mode, apply, unlock state | REPO-TEMPLATE-R, REPO-TEMPLATE-W |
| SVC-05 | ExportService | render page to PNG 1080 px, hand to share sheet, delete temp file after share, notify AdService with last entry mood | REPO-ENTRY-R |
| SVC-06 | InsightService | streak (RULE-02), stats 7/30, calendar colours (RULE-03), search, rating eligibility (FN-22) | REPO-ENTRY-R |
| SVC-07 | LockService | PIN hash (Argon2id), lockout counter (30 s after 5 wrong, doubling), biometric via BiometricPrompt, relock 60 s, FLAG_SECURE while Lock is on (AC FN10-03) | REPO-SETTINGS-R, REPO-SETTINGS-W |
| SVC-08 | ReminderService | schedule daily reminder (re-armed on boot and time-zone change), update widget | REPO-SETTINGS-R, REPO-ENTRY-R |
| SVC-09 | PurchaseService | buy/restore remove_ads_lifetime via IF-BILLING, cache entitlement; hidden when age_group=u13 (RULE-11) | REPO-ENTITLEMENT-R, REPO-ENTITLEMENT-W, REPO-SETTINGS-R |
| SVC-10 | AdService (gss_core) | load/show per RULE-04..06; ExportService passes last entry mood (no interstitial after mood 1-2); caps 1/5 min and 3/day in ad_frequency; NPA/child flags; holdout FN-21 | REPO-ENTITLEMENT-R, REPO-SETTINGS-R, REPO-SETTINGS-W |
| SVC-11 | BackupService | password export/import of TBL-01..08 + media (AES-GCM, Argon2id m=64 MiB t=3 p=1, password >= 8 chars); import replaces after confirm; consent, age, holdout, PIN never restored (asked again); temp files deleted after share | REPO-ENTRY-R, REPO-ENTRY-W, REPO-PROFILE-R, REPO-PROFILE-W, REPO-TEMPLATE-R, REPO-TEMPLATE-W, REPO-SETTINGS-R, REPO-SETTINGS-W |
| SVC-12 | PrivacyService (gss_core) | age group (store signal, else birth year), UMP, GPC/Do-not-sell; ads and analytics SDKs start only after age + consent known (analytics consent mode default denied) | REPO-SETTINGS-R, REPO-SETTINGS-W |
| SVC-13 | AnalyticsService (gss_core) | gss_* events, no content (RULE-07), off under 13; Crashlytics: no custom keys with content, exception messages scrubbed of SQL, paths and user text | REPO-SETTINGS-R |
| SVC-15 | TreeService (CR-020) | Builds the History tree (branches, then Year > Month > Day > pages, newest first) and moves pages between branches; branch names are user content (RULE-07) | REPO-BRANCH, REPO-ENTRY-R |

| REPO | Scope | Tables |
|---|---|---|
| REPO-ENTRY-R | Entry aggregate read (entry, media_item, tag, entry_tag) | TBL-01,TBL-02,TBL-03,TBL-04 |
| REPO-ENTRY-W | Entry aggregate write | TBL-01,TBL-02,TBL-03,TBL-04,FILE-01 |
| REPO-TEMPLATE-R | Template catalogue (bundled JSON) + unlock state | TBL-05 |
| REPO-TEMPLATE-W | Unlock state write | TBL-05 |
| REPO-PROFILE-R | Profile read | TBL-06 |
| REPO-PROFILE-W | Profile write | TBL-06,FILE-01 |
| REPO-SETTINGS-R | Settings read | TBL-07 |
| REPO-SETTINGS-W | Settings write | TBL-07 |
| REPO-ENTITLEMENT-R | Entitlement cache read | TBL-08 |
| REPO-ENTITLEMENT-W | Entitlement cache write | TBL-08 |
| REPO-BRANCH | Branch read and write, entry.branch_id (CR-020) | TBL-09, TBL-01 |
