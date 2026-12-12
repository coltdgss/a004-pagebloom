# Screen Specification SCR-12 Stats

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W1) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-09 show 7 / 30-day mood trends and streak (BR-01 retention hook) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01, BR-03 · FN-09 · UC-06 · SVC-06, SVC-10 · TBL-01 |
| Mockup | 41_mockups/SCR-12.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Tab Stats | — | 7 days |

| Action | Destination |
|---|---|
| Tab bar | other tabs |

## 2. Layout
Header: range switch · Cards: mood distribution, pages per week, best streak · Banner in scroll · Footer: tab bar.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR12-01 | Range switch | segmented 2 | — | 7 days \| 30 days | 7 days | — | yes |
| ITEM-SCR12-02 | Mood distribution | horizontal bars | — | 5 bars with word + count | — | SVC-06 | no |
| ITEM-SCR12-03 | Pages per week | column chart | — | weeks on x, pages on y | — | SVC-06 | no |
| ITEM-SCR12-04 | Best streak | stat tile | — | "Best streak: 12 days" (ICU plural); streak = consecutive days with ≥ 1 page, 1 missed day allowed per 7 days (SK-010) | — | SVC-06 | no |
| ITEM-SCR12-05 | Banner slot | adaptive banner 50 dp | — | inside scroll under cards | hidden <3 entries | IF-ADMOB | — |
| ITEM-SCR12-06 | Not-enough-data hint | text | — | "Write 3 pages to see your trends." | shown <3 entries | — | — |
| ITEM-SCR12-07 | Insights list | card list | — | "Patterns": every current insight with Why links | "Write a few more pages to see patterns." | SVC-14 | no |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR12-01 | FN-09 | Short vs month trend | All users | Top | Two ranges only (MVP) | One fixed view | Range switch use |
| ITEM-SCR12-02 | FN-09 | See how the period felt | All users | Card 1 | Bars with words, no scores or judgements | No feedback loop | AC FN09-02 |
| ITEM-SCR12-03 | FN-09, BR-03 | Show writing habit (BR-03 ≥ 4/week) | All users | Card 2 | Simple columns | BR-03 invisible to the user | — |
| ITEM-SCR12-04 | FN-09 | Celebrate consistency | All users | Card 3 | Single number, positive framing | Less motivation | D7 retention |
| ITEM-SCR12-05 | BR-04 | Ad revenue on a low-intensity screen (SK-008) | Users without Remove ads, 13+ | Under charts | In-scroll, never sticky (space budget) | No inventory here | AC-AD02-01..03 |
| ITEM-SCR12-06 | FN-09 | Explain empty charts | New users | Instead of charts | Concrete number, no guilt | Empty charts look broken | — |
| ITEM-SCR12-07 | FN-23 | One place for every pattern | Users who open Stats | Under the charts | Same card as Today, no daily limit | Patterns only one a day | AC FN23-03 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR12-01 | Tap 7 / 30 days | SVC-06 | — | — |

## 5. States
| State | Display |
|---|---|
| < 3 entries | ITEM-06 hint, no charts, no banner |
| With data | 3 cards + banner |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| stats.7days | 7 days | 10 | plain |
| stats.30days | 30 days | 10 | plain |
| stats.moods | Your moods | 20 | plain |
| stats.pagesPerWeek | Pages per week | 20 | plain |
| stats.bestStreak | {count, plural, =1{Best streak: 1 day} other{Best streak: {count} days}} | 28 | encouraging |
| stats.notEnough | Write 3 pages to see your trends. | 40 | encouraging |
| stats.insightsTitle | Patterns | 20 | plain |
| stats.insightsEmpty | Write a few more pages to see patterns. | 60 | warm |

## 8. What-ifs
Mode mixing → stats count both modes on the same 1-5 scale (RULE-01) · Range with no entries → zero bars

## 9. UI non-functional
Compute ≤ 200 ms for 2,000 entries; charts have text alternatives for TalkBack

## 10. Acceptance criteria
Applies: AC-FN09-01, AC-FN09-02, AC-FN09-03, AD-02 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
AD-02 banner 50 dp inside scroll under the cards; none if < 3 entries (AC-AD02-01..03).

## 10b. Consent, age, permissions
Under 18 non-personalised; under 13 none.

## 10c. Offline, devices, localization
Charts offline; banner collapses. ARB stats.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-09}

## 10e. Security
Stats computed on device only; never sent to analytics (DEC-05)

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
| 0.3 | 2026-12-12 | CR-013: insights list |
