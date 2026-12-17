# Screen Specification SCR-21 Rating prompt

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W2) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose |  |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-02 · FN-22 · UC-02 · IF-REVIEW · TBL-07 |
| Mockup | 41_mockups/SCR-21.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Save on SCR-06, eligible (AC FN22-01) | — | STD-SCR-09@1 |

| Action | Destination |
|---|---|
| Any | back to the screen the save returned to (SCR-05 or SCR-09) |

## 2. Layout
Uses STD-SCR-09@1; the system draws the sheet. Eligibility per AC FN22-01..03. Mockup: none, system UI.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR21-01 | Review sheet | system sheet | — | Play In-App Review, drawn by Google | — | IF-REVIEW | EVT-SCR21-01 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR21-01 | FN-22 | Ask for a rating at a good moment (CR-001) | Engaged users | After an eligible save | System sheet only; we never ask 'Do you like us?' first | No ratings, lower store rank | AC FN22-01 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR21-01 | Eligibility met (AC FN22-01) | IF-REVIEW | — | prev |

## 5. States
| State | Display |
|---|---|
| Last action was an error, an ad, or a mood 1–2 page | not requested (AC FN22-02) |
| Offline | not requested, retry at next eligible save (AC FN22-03) |
| Shown in the last 60 days | not requested |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|

## 8. What-ifs
Inherited

## 9. UI non-functional
Inherited

## 10. Acceptance criteria
Applies: AC-FN22-01, AC-FN22-02, AC-FN22-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None (never right after an ad).

## 10b. Consent, age, permissions
—

## 10c. Offline, devices, localization
Skipped offline.

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-22}

## 10e. Security
—

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W2 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
