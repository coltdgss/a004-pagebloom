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
- Tests: `flutter test test/acceptance`. Every AC has a test with its ID; replace the `fail('Not implemented')` body.
- Checks, from the vendored skill scripts in `tools/joryu/` (skill gss-joryu-brain v4.10.1), must stay green:
  - `validate_db.py docs/spec/joryu/_db`
  - `scan_copy.py`
  - `gic_check.py gss-app.yaml`
- When building shows the spec is wrong, open a CR in `docs/spec/joryu/_db/cr.yaml`. Never let the code silently diverge from the spec.
