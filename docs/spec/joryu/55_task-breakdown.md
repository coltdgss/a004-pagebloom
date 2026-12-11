# 55 · Task breakdown

- Input documents: P2–P4 (J4 approved, A004-DEC-09), 17-build-handover
- Revision: v1.0 2026-12-12 (P5 draft, generated from `_db/registry.yaml`)
- IDs omit the `A004-` prefix inside this app's documents.

Order: shared core → local data → Must screens by wave → ads and purchases → Should → release. One task = one PR on `task/A004-T-nnn`, draft PR only; AI never merges or releases.

| Task | Title | Priority | Depends on | FN | Screens | Acceptance | Area |
|---|---|---|---|---|---|---|---|
| T-001 | App scaffold, CI and copy guard | P0 | — | — | — | TC-NFR-ENV-01, TC-NFR-ENV-03 | lib/app, .github/workflows, tools/joryu |
| T-002 | gss_core: age band, consent, ads gate, billing, analytics | P0 | T-001 | FN-19 | — | AC-FN19-02 | packages/gss_core usage, lib/core/privacy |
| T-003 | Encrypted local database and repositories | P0 | T-001 | FN-01 | — | AC-FN01-03, TC-NFR-SEC-02, TC-NFR-MIG-01 | lib/data |
| T-004 | Encrypted media file store | P0 | T-003 | FN-04 | — | see notes | lib/data/media |
| T-005 | Entry gate: age check and consent | P0 | T-002 | FN-19 | SCR-02, SCR-03 | AC-FN19-01, AC-FN19-04 | lib/features/onboarding |
| T-006 | Welcome and profile | P0 | T-003, T-004, T-005 | FN-08 | SCR-04, SCR-14 | AC-FN08-01, AC-FN08-02, AC-FN08-03 | lib/features/profile |
| T-007 | App shell, navigation and brand pack | P0 | T-001 | FN-09 | — | see notes | lib/app/shell, lib/theme |
| T-008 | Today screen | P0 | T-003, T-007 | FN-09 | SCR-05 | AC-FN09-02 | lib/features/today |
| T-009 | Editor: text, mood, tags, date | P0 | T-002, T-008 | FN-01 | SCR-06 | AC-FN01-01, AC-FN01-02, TC-NFR-PER-05 | lib/features/editor |
| T-010 | Layouts and frame families | P0 | T-009 | FN-05, FN-06 | SCR-07 | AC-FN05-01, AC-FN05-02, AC-FN05-03, AC-FN06-01, AC-FN06-02, AC-FN06-03 | lib/features/templates |
| T-011 | Photos in frames | P0 | T-004, T-010 | FN-04 | — | AC-FN04-01, AC-FN04-02, AC-FN04-03 | lib/features/editor/photos |
| T-012 | Voice notes | P0 | T-004, T-009 | FN-02 | SCR-08 | AC-FN02-01, AC-FN02-02, AC-FN02-03 | lib/features/voice |
| T-013 | Paper page scan | P0 | T-011 | FN-03 | — | AC-FN03-01, AC-FN03-02, AC-FN03-03 | lib/features/scan |
| T-014 | Page view and image export | P0 | T-010 | FN-07 | SCR-09 | AC-FN07-01, AC-FN07-02 | lib/features/export |
| T-015 | History list and search | P0 | T-008 | FN-09 | SCR-10 | AC-FN09-03 | lib/features/history |
| T-016 | Mood calendar | P0 | T-009, T-015, T-020 | FN-17 | SCR-11 | AC-FN17-01, AC-FN17-02, AC-FN17-03 | lib/features/calendar |
| T-017 | Stats and streak | P0 | T-015 | FN-09 | SCR-12 | AC-FN09-01 | lib/features/stats |
| T-018 | Trash and purge job | P0 | T-009 | FN-01 | SCR-19 | AC-TR-01, AC-TR-02, AC-TR-03 | lib/features/trash |
| T-019 | App lock | P0 | T-003, T-007 | FN-10 | SCR-01 | AC-FN10-01, AC-FN10-02, AC-FN10-03 | lib/features/lock |
| T-020 | Settings and legal | P0 | T-007, T-019 | FN-19, FN-10 | SCR-13, SCR-18 | AC-FN19-03, AC-FN19-05 | lib/features/settings |
| T-021 | Daily reminder | P1 | T-020 | FN-11 | SCR-20 | AC-FN11-01, AC-FN11-02 | lib/features/reminder |
| T-022 | Home-screen widget | P1 | T-017, T-021 | FN-11 | SCR-22 | AC-FN11-03 | android/app widget, lib/features/widget |
| T-023 | Backup, restore, export, delete all | P0 | T-003, T-004, T-020 | FN-20 | SCR-17 | AC-FN20-01, AC-FN20-02, AC-FN20-03, AC-FN20-04, AC-FN20-05 | lib/features/backup |
| T-024 | Ad placements and rewarded unlock | P0 | T-002, T-010, T-014, T-015, T-017 | FN-13 | SCR-16 | AC-AD01-01, AC-AD01-02, AC-AD01-03, AC-AD02-01, AC-AD02-02, AC-AD02-03, AC-AD03-01, AC-AD03-02, AC-AD03-03, AC-AD04-01, AC-AD04-02, AC-AD04-03, AC-FN07-03, AC-FN13-01, AC-FN13-02, AC-FN13-03 | lib/features/ads |
| T-025 | Remove ads purchase | P0 | T-002, T-020, T-024 | FN-12 | SCR-15 | AC-FN12-01, AC-FN12-02, AC-FN12-03, AC-FN12-04 | lib/features/purchase |
| T-026 | Ad-free holdout cohort | P0 | T-002, T-024 | FN-21 | — | AC-FN21-01 | lib/core/experiments |
| T-027 | Rating prompt | P1 | T-009 | FN-22 | SCR-21 | AC-FN22-01, AC-FN22-02, AC-FN22-03 | lib/features/review |
| T-028 | Release hardening and store readiness | P0 | T-005, T-006, T-008, T-009, T-010, T-011, T-012, T-013, T-014, T-015, T-016, T-017, T-018, T-019, T-020, T-023, T-024, T-025, T-026 | — | — | TC-NFR-AVL-01, TC-NFR-AVL-02, TC-NFR-PER-01, TC-NFR-PER-03, TC-NFR-ENV-02 | whole app, store listing |
