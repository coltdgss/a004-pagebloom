# Screen Specification SCR-22 Home-screen widget

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W1) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-11 one-tap start of today's page from the home screen (BR-01) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01 · FN-11 · UC-09 · SVC-08, SVC-06 · TBL-01 |
| Mockup | 41_mockups/SCR-22.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Home screen | — | 2×1 widget |

| Action | Destination |
|---|---|
| + | SCR-01 if Lock on, else SCR-06 |

## 2. Layout
2×1: streak count left, + button right. App colours, follows dark mode.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR22-01 | Streak count | text | — | "4-day streak" or "Start today" (ICU plural; streak rule as SCR-12 ITEM-04, SK-010) | — | SVC-06 (BAT-04) | — |
| ITEM-SCR22-02 | + button | button 48 dp | — | + (label "New page") | — | — | EVT-SCR22-01 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR22-01 | FN-11 | Daily cue on the home screen | Widget users | Widget left | Number only, never entry text (RULE-07) | No reason to tap | AC FN11-03 |
| ITEM-SCR22-02 | FN-11 | Start a page in one tap | Widget users | Widget right | Same + as Today for recognition | Widget has no action | Widget taps per DAU |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR22-01 | Tap + | — | — | 01/06 |

## 5. States
| State | Display |
|---|---|
| No entries | 'Start today' |
| Lock on | same content (no entry text ever) |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| widget.streak | {count, plural, =1{1-day streak} other{{count}-day streak}} | 20 | encouraging |
| widget.start | Start today | 14 | inviting |
| widget.newPage | New page | 12 | plain |

## 8. What-ifs
App data cleared → widget shows 'Start today' · Device reboot → BAT-04 refresh

## 9. UI non-functional
Widget update only on save and midnight (battery)

## 10. Acceptance criteria
Applies: AC-FN11-01, AC-FN11-02, AC-FN11-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None (Play policy: no ads in widgets).

## 10b. Consent, age, permissions
No effect.

## 10c. Offline, devices, localization
Offline. ARB widget.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-11} on tap

## 10e. Security
Shows a number only (RULE-07)

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W1 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
