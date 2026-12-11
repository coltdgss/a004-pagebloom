# Screen Specification SCR-21 Rating prompt

| Item | Content |
|---|---|
| Version / date | 0.1 / 2026-12-11 (P4 wave W0) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose |  |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-02 · FN-22 · UC-02 · SVC-06 · TBL-07 |
| Mockup | 41_mockups/SCR-21.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Editor save, eligible | — | STD-SCR-09@1 (Play in-app review sheet) |

| Action | Destination |
|---|---|
| Any | back to SCR-05 |

## 2. Layout
Uses STD-SCR-09@1; the system draws the sheet. Eligibility per AC FN22-01..03.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR21-01 | Eligibility met (AC FN22-01) | IF-REVIEW | — | prev |

## 5. States
| State | Display |
|---|---|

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
Inherited from P2/CR for: FN-22 (see 25_acceptance-criteria / registry). Test viewpoints: display, input, events, permissions, exceptions, non-functional.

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
| 0.1 | 2026-12-11 | First draft, wave W0 |
