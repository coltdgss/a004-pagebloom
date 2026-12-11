# Screen Specification SCR-02 Age check

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W3) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose |  |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-04 · FN-19 · UC-07 · SVC-12 · TBL-07 |
| Mockup | 41_mockups/SCR-02.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| First run, no store age signal | — | STD-SCR-02@1 |

| Action | Destination |
|---|---|
| Continue | SCR-03 |

## 2. Layout
Uses STD-SCR-02@1 (neutral year picker, no default, no hint of a 'right' answer). Deviation: none. Skipped when Play Age Signals returns a verified band (EVT-SCR02-01).

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR02-01 | Birth year picker | wheel picker | yes | year, current−100 … current | none selected | — | yes |
| ITEM-SCR02-02 | Continue | button 48 dp | — | "Continue", disabled until a year is picked | disabled | — | EVT-SCR02-02 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR02-01 | FN-19 | Neutral age question (STD-SCR-02) | New users without a store age signal | First run | Year only: least data needed, no default to avoid nudging | Under-13 users get personalised ads | AC FN19-01 |
| ITEM-SCR02-02 | FN-19 | Commit age band | New users | Bottom | One clear action | — | AC FN19-02 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR02-01 | Screen opened | SVC-12 | — | 03 |
| EVT-SCR02-02 | No signal; year picked | SVC-12 | — | 03 |

## 5. States
| State | Display |
|---|---|
| Signal available | screen skipped |

## 6. Input validation
Year required.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| age.title | What year were you born? | 32 | plain |
| age.continue | Continue | 12 | plain |

## 8. What-ifs
Inherited · Changing age later is not offered (STD-SCR-02); reinstall asks again

## 9. UI non-functional
Inherited

## 10. Acceptance criteria
Applies: AC-FN19-01, AC-FN19-02, AC-FN19-03, AC-FN19-04, AC-FN19-05 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None.

## 10b. Consent, age, permissions
Under 13 → RULE-11 (P-022 pending); 13–17 → non-personalised ads, analytics minimal

## 10c. Offline, devices, localization
Offline. ARB age.*

## 10d. Measurement (GIC)
gss_onboarding_step{step: age}; band only (CODE-AGE), never the year

## 10e. Security
Only the band is stored: u13, 13_15, 16_17 or 18p (CODE-AGE, AC FN19-04)

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|
| Q-P4-02 | Under-13 policy | Decided A004-DEC-09: no ads, free packs, purchases hidden |

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W3 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
