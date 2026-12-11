# Screen Specification SCR-15 Remove ads

| Item | Content |
|---|---|
| Version / date | 0.1 / 2026-12-11 (P4 wave W0) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose |  |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-04 · FN-12 · UC-10 · SVC-09 · TBL-08 |
| Mockup | 41_mockups/SCR-15.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Settings Remove ads / Unlock pack 'Remove ads instead' | — | STD-SCR-06@1 |

| Action | Destination |
|---|---|
| Purchased | back, ads gone at once (AC FN12-01) |

## 2. Layout
Uses STD-SCR-06@1. Parameters: product remove_ads_lifetime (one-time), price from Play (Money gate), benefits: 'No ads, ever' + 'Supports Pagebloom'. No deviation.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR15-01 | Tap price button | SVC-09 | MSG-E-06 | prev |

## 5. States
| State | Display |
|---|---|
| Under 13 | screen unreachable (AC FN12-04) |
| Pending | MSG-I-09 |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| removeAds.title | Remove ads | 16 | plain |
| removeAds.benefit1 | No ads, ever | 24 | plain |
| removeAds.benefit2 | Supports Pagebloom | 24 | warm |
| removeAds.buy | Remove ads for {price} | 28 | plain |

## 8. What-ifs
Inherited from STD-SCR-06

## 9. UI non-functional
Inherited

## 10. Acceptance criteria
Inherited from P2/CR for: FN-12 (see 25_acceptance-criteria / registry). Test viewpoints: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None.

## 10b. Consent, age, permissions
Hidden under 13.

## 10c. Offline, devices, localization
Needs network; offline shows MSG-E-15. ARB removeAds.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-12}; purchase events by gss_core

## 10e. Security
Purchase verified with Play Billing; token hashed in TBL-08

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|
| Q-P4-06 | Remove ads price? | Money gate (Owner); placeholder from Play |

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W0 |
