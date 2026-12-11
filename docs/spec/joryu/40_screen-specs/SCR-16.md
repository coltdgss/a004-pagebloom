# Screen Specification SCR-16 Unlock frame pack

| Item | Content |
|---|---|
| Version / date | 0.1 / 2026-12-11 (P4 wave W0) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose |  |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-04 · FN-13 · UC-05 · SVC-10, SVC-04 · TBL-05 |
| Mockup | 41_mockups/SCR-16.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Picker locked pack | pack id | STD-SCR-07@1 |

| Action | Destination |
|---|---|
| Reward earned | SCR-07, pack applied |
| Remove ads instead | SCR-15 |

## 2. Layout
Uses STD-SCR-07@1. Parameters: value shown first (pack preview + 'Unlock {pack} for free'), 'Watch an ad' and 'Remove ads instead'. Deviation: none.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR16-01 | Tap Watch | SVC-10 | MSG-I-04 | 07 |
| EVT-SCR16-02 | Tap Remove ads instead | — | — | 15 |

## 5. States
| State | Display |
|---|---|
| Under 13 | never shown; pack free (P-022) |
| No fill/offline | MSG-I-04 |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| unlock.title | Unlock {pack} | 28 | inviting |
| unlock.watch | Watch an ad | 16 | plain |
| unlock.removeAds | Remove ads instead | 24 | plain |

## 8. What-ifs
Inherited

## 9. UI non-functional
Inherited

## 10. Acceptance criteria
Inherited from P2/CR for: FN-13 (see 25_acceptance-criteria / registry). Test viewpoints: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
AD-04 rewarded, user-initiated (AC-AD04-01..03).

## 10b. Consent, age, permissions
Under 18 non-personalised.

## 10c. Offline, devices, localization
Needs network. ARB unlock.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-13}

## 10e. Security
Unlock stored in TBL-05 (source rewarded)

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W0 |
