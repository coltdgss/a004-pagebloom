# 56 · Release checklist

- Input documents: governance gates G2 / G-D7 / G-D30 / Release, NFR-AVL-02, 17_monetization, ADR-0001..0003
- Revision: v1.0 2026-12-12 (P5 draft)
- IDs omit the `A004-` prefix inside this app's documents.

The AI prepares each item; the Owner presses every button that publishes, spends or changes an account.

## G2 Build complete (before any store upload)
- [ ] All P0 tasks (T-001..T-020, T-023..T-026, T-028) merged by the Owner; CI green (validate_db, scan_copy, gic_check, flutter analyze, flutter test, gitleaks, OSV)
- [ ] Every acceptance test in test/acceptance passes (no `fail('Not implemented')` left for P0 tasks)
- [ ] ASSETS.md lists every font, glyph, avatar and frame with licence; no Material Icons, Cupertino or SF Symbols in release (UI-1.1)
- [ ] Legal texts LEG-004 (terms, privacy policy) bundled in SCR-18 and hosted URL ready (Owner, Q-P4-08)
- [ ] LEG-001..003 done (age gate, NPA under 18, UMP/GPC) and LEG-004..007 done: these block G2 (P-014); no waiver by the AI
- [ ] Trademark search for the name Pagebloom and the logo done (Owner, A004-DEC-01/02)
- [ ] Play Console app content declarations by the Owner: target audience 13+ (not designed for children), Contains ads = Yes, ads ID use, content rating, news/health = No
- [ ] Remove ads price set at the Money gate (Q-P4-06) and the product created in Play Console (Owner)
- [ ] AdMob app and 4 ad units created with the names in gss-app.yaml (Owner); Firebase project created (Owner)
- [ ] Data safety form filled from 57_data-safety-iarc and checked against the SDK versions in pubspec.lock
- [ ] IARC questionnaire answered from 57; expected rating Teen/12+ (PROVISIONAL)
- [ ] Release keystore stored in 2 places (Play App Signing + Owner offline copy)
- [ ] TC-NFR-PER-01 (start ≤ 2 s), TC-NFR-PER-03 (≤ 40 MB), TC-NFR-ENV-01/02, TC-NFR-MIG-01 measured and recorded
- [ ] Countries in Play Console = wave 1 only (US, CA, GB, AU, NZ, IE); Vietnam excluded (vn_release_locked: true)

## Soft launch
- [ ] Internal test track, then closed test with the Play pre-launch report clean
- [ ] Staged rollout 5% → 20% → 100%, each step only after vitals hold for 48 h (Owner presses each step)
- [ ] Holdout cohort (FN-21, T-026) active at 5% of new installs

## G-D7 / G-D30 checks (UAT: TC-BR-01..05)
| Check | Threshold | Source |
|---|---|---|
| Crash rate | < 1.09% | Android vitals |
| ANR rate | < 0.47% | Android vitals |
| D1 / D7 / D30 retention | 35% / 15% / 7% | Firebase / Command Center |
| Store rating | ≥ 4.5 | Play Console |
| Pages per active user per week | ≥ 4 | GIC entry_saved |
| D1 with ads vs holdout | ≥ holdout − 2 pts | FN-21 cohort |
| ARPDAU | set at Money gate | AdMob + Command Center |

## Incident runbooks (prepared, not yet written)
- AdMob limited for invalid traffic: pause ad units via Remote Config flag, keep app working ad-free.
- Store removal or policy warning: read the policy email, open a CR, fix, resubmit (Owner sends the appeal).
- Lost keystore: Play App Signing upload-key reset (Owner).
- Leaked API key: rotate in Firebase/AdMob (Owner), ship hotfix.
