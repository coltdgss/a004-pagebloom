# Screen Specification SCR-18 Legal and about

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W2) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose |  |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-04 · FN-19 · UC-10 · — · — |
| Mockup | 41_mockups/SCR-18.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Settings Legal | — | STD-SCR-05@1 |

| Action | Destination |
|---|---|
| Back | SCR-13 |

## 2. Layout
Uses STD-SCR-05@1: Terms, Privacy, Licences, Contact, Version; bundled copies offline. No deviation. Mockup: none, standard screen.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR18-01 | Legal rows | 4 rows 48 dp | — | Terms · Privacy policy · Licences · Contact | — | bundled HTML/text | EVT-SCR18-01 |
| ITEM-SCR18-02 | Version | text | — | "Version {version}" | — | package info | no |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR18-01 | FN-19 | Reach required legal texts offline | All users | List | Bundled copies: work offline, no WebView JS | Store policy breach; users cannot read terms | Q-P4-08 |
| ITEM-SCR18-02 | FN-19 | Support: know the build | All users | Bottom | Plain caption | Support cannot identify builds | — |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR18-01 | Tap a legal row | — | — | text view |

## 5. States
| State | Display |
|---|---|

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| legal.title | Legal and about | 20 | plain |
| legal.terms | Terms of use | 20 | plain |
| legal.privacy | Privacy policy | 20 | plain |
| legal.licences | Licences | 16 | plain |
| legal.contact | Contact | 12 | plain |

## 8. What-ifs
Inherited

## 9. UI non-functional
Inherited

## 10. Acceptance criteria
Applies: AC-FN19-01, AC-FN19-02, AC-FN19-03, AC-FN19-04, AC-FN19-05 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None.

## 10b. Consent, age, permissions
—

## 10c. Offline, devices, localization
Bundled. ARB legal.*

## 10d. Measurement (GIC)
none

## 10e. Security
No WebView JS

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|
| Q-P4-08 | Legal texts (LEG-004) are company-level and not written yet | Block release (G2), not J4 |

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W2 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
