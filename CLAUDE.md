# Pagebloom (A004): rules for AI sessions

- Design master: `docs/spec/joryu/_db/`. Write the store first, then the docs. After the J2 gate, every change goes through a CR.
- IDs use the `A004-` prefix. Decisions are recorded as `A004-DEC-nn`, with an ADR in `docs/adr/`.
- Package: `com.gsslabs.pagebloom`. Keep `vn_release_locked: true`, so Vietnam is never a release market.
- Diary content never goes to analytics, logs, ads or lock-screen notifications (RULE-07).
- AI never publishes, deletes, creates or changes accounts, or spends money. The Owner approves those actions.
- App text is in English and goes through ARB files. Text inside ⟦…⟧ is an internal note and never ships.

## Build handover (P5, 2026-12-12)
- Work one task at a time from `CHECKLIST.md`. Each task has a prompt in `docs/tasks/T-nnn.md`. Use branch `task/A004-T-nnn` and open a draft PR. Never merge or release.
- Read only what the task file lists: the screen specs in `docs/spec/joryu/40_screen-specs/`, `42_ad-placement-map.md` for ads, and the ADRs.
- Architecture: Flutter, local-first, no server (ADR-0001). SQLCipher database with its key wrapped by Android Keystore (ADR-0002). No ads, no analytics and no purchases for users under 13 (ADR-0003).
- Standard screens STD-SCR-nn come from gss_core and are not re-implemented. Consent, age, ads, billing and analytics also go through gss_core.
- Until the `gss_core` package exists, its code lives in `lib/core/gss/` (Owner, 2026-12-12: the package is extracted from here). That folder must not import other Pagebloom code, screens or tables; apps talk to it through `lib/core/gss/ports.dart`. Only `PrivacyService` starts the ads SDK, and every ad request is built with `MobileAdsAdapter.adRequest`. When the age, consent, ads or analytics tasks finish, tell thread G-001.
- Tests: `flutter test test/acceptance`. Every AC has a test with its ID; replace the `fail('Not implemented')` body.
- Checks, from the vendored skill scripts in `tools/joryu/` (skill gss-joryu-brain v4.11.0, see `tools/joryu/VERSION`), must stay green (CI `.github/workflows/joryu.yml` runs them all):
  - `python3 tools/joryu/validate_db.py docs/spec/joryu/_db` and `baseline.py docs/spec/joryu/_db verify` (J5 baseline; a `_db` change needs an approved CR)
  - `python3 tools/arb_sync.py --check` and `python3 tools/joryu/scan_copy.py lib/l10n`
  - `python3 tools/check_strings.py lib` (no hard-coded user text in Dart)
  - `python3 tools/joryu/gic_check.py gss-app.yaml events.yaml docs/spec/joryu/_db --code lib`
  - `flutter analyze` and `flutter test test/app`
- ARB: the master is `docs/spec/joryu/arb/app_en.arb`. Edit it there, then run `python3 tools/arb_sync.py`; it writes `lib/l10n/app_en.arb` with Dart keys (`today.greeting` -> `AppLocalizations.of(context).todayGreeting`). Generated code in `lib/l10n/gen/` is not committed.
- Flavors: `flutter run --flavor dev` (id `com.gsslabs.pagebloom.dev`) or `--flavor prod`. minSdk 26. Release signing reads the Owner's `android/key.properties`, which is never committed.
- Data: `lib/data/` (Drift on SQLCipher via `hooks.user_defines.sqlite3.source: sqlcipher`). Open the DB only with `openEncryptedDatabase` and the DEK from `SecureDataKeyStore`. After a table change: bump `schemaVersion`, add a migration step, run `dart run build_runner build -d`, then `dart run drift_dev schema dump lib/data/db/app_database.dart drift_schemas/` and `schema generate drift_schemas/ test/app/data/generated_migrations/`, and add tests from N-1 and N-2 (NFR-MIG-01). Generated `*.g.dart` files are committed. App code never calls print, debugPrint or log (RULE-07; AC FN01-03 test checks).
- `events.yaml` is a vendored copy of the GIC event catalogue; its master is `gic/events.yaml` in coltdgss/gss-core. Refresh it from there, do not edit it here. Before opening a code task, run the skill's `check_app_ready.py . --events <gss-core>/gic/events.yaml` (skill v4.28).
- Brand marks (A004-CR-012, BRM rules in /mnt/project-files/02_SHARED/brand/): the company mark and © appear only on Legal and about; app icon and splash never carry the company logo; user exports have no visible mark unless the user turns on the small app mark (RULE-12). New Dart/Kotlin/Python files start with `// © 2026 G-SS CO.,LTD` (`#` for Python). Check: `python3 tools/brand/check_copyright.py tools/brand/copyright.yaml lib test tools/brand android/app/src docs/spec/joryu/41_mockups`. Review copies of sample images: `python3 tools/brand/stamp_review.py <out> <png...>`; goldens stay clean.
- When building shows the spec is wrong, open a CR in `docs/spec/joryu/_db/cr.yaml`. Never let the code silently diverge from the spec.
