# Screen Specification SCR-11 Calendar month

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W1) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-17 see moods across the month at a glance (DEC-03) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01 · FN-17 · UC-06 · SVC-06 · TBL-01 |
| Mockup | 41_mockups/SCR-11.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| History Calendar segment | month | current month |

| Action | Destination |
|---|---|
| Day with pages | day sheet → SCR-09 |
| Day without pages (past or today) | SCR-06 with that date |

## 2. Layout
Header: segment (shared with History), month title, arrows · Content: grid, legend · Sheet: day actions. No ads.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR11-01 | Month header | title + arrows 48 dp | — | "December 2026", prev/next | current month | — | tap arrows |
| ITEM-SCR11-02 | Day grid | 7×6 grid | — | day number; mood colour fill + word on tap; today ring; level symbol 1–5 on each cell when Settings > Accessibility > Mood symbols is on (or system high contrast) | — | SVC-06 calendar (RULE-03) | tap → day |
| ITEM-SCR11-03 | Legend | 5 labelled dots | — | mood words for current mode | — | CODE-MOOD | — |
| ITEM-SCR11-04 | Day sheet | bottom sheet | — | pages of that day or "Write for this day" | — | REPO-ENTRY-R | tap → SCR-09 / SCR-06 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR11-01 | FN-17 | Move between months | All users | Top | Arrows + swipe | Only one month visible | — |
| ITEM-SCR11-02 | FN-17 | See moods across the month | All users | Main | Colour fill + text on tap (never colour alone) | Mood pattern invisible | AC FN17-01 |
| ITEM-SCR11-03 | FN-17 | Read the colours | All users | Under grid | Legend uses words, not just colours (AA) | Colours meaningless to new users | AC FN17-03 |
| ITEM-SCR11-04 | FN-17 | Act on a chosen day | All users | After tap on a day | Sheet keeps month in view | Calendar is read-only decoration | AC FN17-02 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR11-01 | Tap day | — | — | 09/06 |
| EVT-SCR11-02 | Tap arrow or swipe | — | — | — |

## 5. States
| State | Display |
|---|---|
| Empty month | grid with no fills, legend still shown |
| Future days | disabled, 40% opacity |
| Today | ring |

## 6. Input validation
Cannot write for a future date.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| calendar.writeForDay | Write for this day | 24 | inviting |
| calendar.prevMonth | Previous month | 20 | plain |
| calendar.nextMonth | Next month | 20 | plain |

## 8. What-ifs
Several pages in a day → highest mood colour (RULE-03), sheet lists all · Time zone change → local_date kept as written

## 9. UI non-functional
Month render ≤ 200 ms; TalkBack reads 'December 11, Good, 2 pages'

## 10. Acceptance criteria
Applies: AC-FN17-01, AC-FN17-02, AC-FN17-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None (keeps the mood overview calm).

## 10b. Consent, age, permissions
No effect.

## 10c. Offline, devices, localization
Fully offline. ARB calendar.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-17}

## 10e. Security
FLAG_SECURE while Lock is on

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
