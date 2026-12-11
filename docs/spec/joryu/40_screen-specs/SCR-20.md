# Screen Specification SCR-20 Reminder permission pre-prompt

| Item | Content |
|---|---|
| Version / date | 0.1 / 2026-12-11 (P4 wave W0) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose |  |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01 · FN-11 · UC-09 · SVC-08 · TBL-07 |
| Mockup | 41_mockups/SCR-20.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Settings Reminder after a time is picked | — | STD-SCR-11@1 |

| Action | Destination |
|---|---|
| Allow | system prompt |
| Not now | back, reminder off |

## 2. Layout
Uses STD-SCR-11@1. Parameters: 'Get a gentle nudge at {time}'. No deviation.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|

## 5. States
| State | Display |
|---|---|

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| notif.title | Get a gentle nudge at {time} | 40 | warm |
| notif.allow | Allow | 10 | plain |
| notif.notNow | Not now | 10 | plain |

## 8. What-ifs
Inherited

## 9. UI non-functional
Inherited

## 10. Acceptance criteria
Inherited from P2/CR for: FN-11 (see 25_acceptance-criteria / registry). Test viewpoints: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None.

## 10b. Consent, age, permissions
POST_NOTIFICATIONS asked only here (RULE-09).

## 10c. Offline, devices, localization
Offline. ARB notif.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-11}

## 10e. Security
Notification text fixed, no entry content

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W0 |
