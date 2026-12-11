# Screen Specification SCR-04 Welcome: mode and profile

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W3) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-19/FN-08: start in the right mode and feel the diary is yours (BR-01 D1) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01 · FN-19, FN-08 · UC-07 · SVC-01 · TBL-06 |
| Mockup | 41_mockups/SCR-04.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| After consent (first run) | — | card 1 |

| Action | Destination |
|---|---|
| Start writing | SCR-05 |
| Skip | SCR-05 with defaults |

## 2. Layout
Uses STD-SCR-03@1 with deviation: 2 cards. Card 1 mode (Work / Personal with previews). Card 2 name + avatar row. Page dots, Skip top right, primary button bottom.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR04-01 | Mode cards | 2 selectable cards 120 dp | yes | Work / Personal, each with a mini page preview | Personal | TBL-06.main_mode | yes |
| ITEM-SCR04-02 | Name field | text 48 dp | no | max 24 chars | empty | TBL-06.display_name | yes |
| ITEM-SCR04-03 | Avatar row | horizontal list 56 dp | — | 6 system avatars + 'Use my photo' | avatar 1 | TBL-06.avatar | yes |
| ITEM-SCR04-04 | Next / Start writing | button 48 dp | — | "Next" then "Start writing" | — | — | EVT-SCR04-02 |
| ITEM-SCR04-05 | Skip | text button 48 dp | — | "Skip" | — | — | EVT-SCR04-03 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR04-01 | FN-05, FN-06 | Start in the mode that fits | New users | Card 1 | Preview shows the real difference between modes | Wrong mode, day-1 churn | AC FN19-04 |
| ITEM-SCR04-02 | FN-08 | Personal greeting | New users | Card 2 | Optional, skippable | Generic greeting | AC FN08-01 |
| ITEM-SCR04-03 | FN-08 | Feel it is yours | New users | Card 2 | Short row; full grid lives in SCR-14 | No personalisation | AC FN08-02 |
| ITEM-SCR04-04 | FN-19 | Move on | New users | Bottom | Second card ends with the core action | Users do not reach Today | NFR-PER-05 |
| ITEM-SCR04-05 | FN-19 | Respect users who want to write now | New users | Top right | Skip on both cards (STD-SCR-03 AC) | Forced onboarding, drop-off | NFR-PER-05 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR04-01 | Tap Work or Personal | SVC-01 | — | 04 |
| EVT-SCR04-02 | Tap Continue | SVC-01 | — | 05 |
| EVT-SCR04-03 | Tap Skip | SVC-01 | — | 05 |
| EVT-SCR04-04 | Tap Use my photo | SVC-01 | — | Photo Picker |

## 5. States
| State | Display |
|---|---|
| Card 1 | mode cards |
| Card 2 | name + avatars |
| Photo Picker cancelled | no change |

## 6. Input validation
Name ≤ 24 characters.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| welcome.modeTitle | How will you use Pagebloom? | 36 | warm |
| welcome.work | Work | 10 | plain |
| welcome.workSub | Quick, tidy notes | 24 | plain |
| welcome.personal | Personal | 10 | plain |
| welcome.personalSub | Colour, frames and photos | 28 | plain |
| welcome.profileTitle | Make it yours | 24 | warm |
| welcome.namePlaceholder | Your name (optional) | 24 | plain |
| welcome.next | Next | 10 | plain |
| welcome.start | Start writing | 16 | plain |
| welcome.skip | Skip | 8 | plain |

## 8. What-ifs
Back on card 2 → card 1 · Process killed → restart at card 1, nothing saved

## 9. UI non-functional
Value in < 60 s (STD-SCR-03); time to first entry median ≤ 30 s (NFR-PER-05)

## 10. Acceptance criteria
Applies: AC-FN19-01, AC-FN19-02, AC-FN19-03, AC-FN19-04, AC-FN19-05, AC-FN08-01, AC-FN08-02, AC-FN08-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None during onboarding.

## 10b. Consent, age, permissions
No permission requests here (RULE-09).

## 10c. Offline, devices, localization
Offline. ARB welcome.*

## 10d. Measurement (GIC)
gss_onboarding_step{step: mode|profile|done}

## 10e. Security
Name stays on device

## 10f. Mascot & motion
None (companion is a proposal only, GSS-12)

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W3 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
