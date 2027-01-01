# A004 · T-028 release readiness (2026-12-13)

What the AI checked in CI, and what still needs a phone, Play Console or the Owner. Nothing here publishes anything.

## Done in code and CI
| Check | How | Result |
|---|---|---|
| TC-NFR-AVL-01 offline | `test/acceptance/a004_nfr_avl01_test.dart`: no network code outside `lib/core/gss/adapters`; write, save, open and share a page with every HTTP connection blocked | pass |
| TC-NFR-ENV-02 (CI part) | `test/acceptance/a004_nfr_env02_test.dart`: tap targets ≥ 48 dp and labelled tap targets on Today, Editor, History, Stats, Page view, Settings; text contrast AA on Today, History, Page view; no overflow at 200% text on all six | pass after 2 fixes: Stats mood bars read as one node per mood word ("Great, 4"); the Editor's empty-page tap area is hidden from screen readers (they reach the text field directly) |
| NFR-ENV-03 copy | scan_copy, check_strings, ARB sync | pass |
| Licences | ASSETS.md updated (Dreamy pack, legal texts); no Material Icons or Cupertino icons in `lib/` | pass |
| Full suites | `flutter analyze`, `flutter test test/app`, `flutter test test/acceptance` | see PR |

## Needs a real phone (Owner or the device session)
| Check | Target | How |
|---|---|---|
| TC-NFR-PER-01 cold start | median of 10 ≤ 2 s on a 2 GB phone | `flutter run --profile --flavor prod --trace-startup`, read `start_up_info.json` (timeToFirstFrameMicros) |
| TC-NFR-ENV-02 rest | TalkBack pass, Accessibility Scanner on every screen | Contrast on the Editor (mood chips, toolbar), Stats (mood bars) and Settings (switch rows) was not measurable by Flutter's pixel heuristic: check those three with the Scanner |
| TC-NFR-ENV-01 | Android 8.0 emulator, 360×640 dp | smoke run |
| TC-NFR-MIG-01 | N-2/N-1 → N | migration tests exist in `test/app/data`; device upgrade run before release |
| Airplane mode | every Must flow | manual pass on the reference phone |

## Needs Play Console (Owner presses the buttons)
| Check | Target |
|---|---|
| TC-NFR-PER-03 download size | ≤ 40 MB (Play Console > App size after the first AAB upload) |
| TC-NFR-AVL-02 vitals | crash < 1.09%, ANR < 0.47% in the pre-launch report and soft launch |
| Data safety | from `docs/spec/joryu/57_data-safety-iarc.md`, plus "Purchase history" (CR-026) |
| IARC | from 57; expected Teen/12+ |

## Owner tasks before G2 (unchanged list, status 13/12)
- AdMob app + 4 ad units (names in gss-app.yaml) and the sticker unit; pass the app ID with `-PadmobAppId`.
- Product `remove_ads_lifetime` in Play Console and its price (Money gate, Q-P4-06).
- Firebase project (Analytics, Crashlytics, Remote Config `ad_holdout_share`).
- LEG-004 texts reviewed by a lawyer, then `legalTextsReviewed = true`, and a public privacy policy URL.
- US states message on in AdMob Privacy & messaging.
- Trademark search for Pagebloom; default branch to main; merge the stacked PRs in order.
