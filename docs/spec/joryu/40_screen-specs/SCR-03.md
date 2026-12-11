# Screen Specification SCR-03 Privacy consent

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W3) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose |  |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-04 · FN-19 · UC-07 · SVC-12 · TBL-07 |
| Mockup | 41_mockups/SCR-03.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| After age check | age band | STD-SCR-01@1 |
| Settings Privacy options | — | UMP privacy options form |

| Action | Destination |
|---|---|
| Form closed | SCR-04 or back |

## 2. Layout
Uses STD-SCR-01@1: the Google UMP form is drawn by the SDK; nothing of our own. Outside consent regions the step is skipped. Mockup: none, system UI.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR03-01 | Consent form | system UMP form | — | Google UMP form for EEA/UK/CH; nothing elsewhere | — | IF-UMP | SDK |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR03-01 | FN-19 | Lawful ad consent | Users in consent regions | After age check | Certified CMP form, not our own | Ads blocked or unlawful in EEA | AC FN19-03 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR03-01 | UMP form closed or not required | SVC-12 | — | 04 |

## 5. States
| State | Display |
|---|---|
| Not required | skipped |
| Form failed to load | no ad requests until canRequestAds() is true; retry at next start (AC FN19-01) |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|

## 8. What-ifs
Offline on first run → skip, ads stay off until consent can be gathered

## 9. UI non-functional
Inherited

## 10. Acceptance criteria
Applies: AC-FN19-01, AC-FN19-02, AC-FN19-03, AC-FN19-04, AC-FN19-05 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
Ads load only after canRequestAds() is true.

## 10b. Consent, age, permissions
UMP; under 13 → no form; ad behaviour per RULE-11 as amended by CR-005 (pending Owner)

## 10c. Offline, devices, localization
Skipped offline.

## 10d. Measurement (GIC)
gss_onboarding_step{step: consent}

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
| 0.1 | 2026-12-11 | First draft, wave W3 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
