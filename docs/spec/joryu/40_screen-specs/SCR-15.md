# Screen Specification SCR-15 Remove ads

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W2) |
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
Uses STD-SCR-06@1. Parameters: product remove_ads_lifetime (one-time), price from Play (Money gate), benefits: 'No ads, ever' + 'Supports Pagebloom'. No deviation. Mockup: none, standard screen (STD-SCR-06 sample).

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR15-01 | Benefits | 2 lines with glyphs | — | "No ads, ever" · "Supports Pagebloom" | — | — | no |
| ITEM-SCR15-02 | Buy button | button 48 dp | — | "Remove ads for {price}", price from Play | — | IF-BILLING | EVT-SCR15-01 |
| ITEM-SCR15-03 | Close | icon button 48 dp | — | close glyph, label "Close" | — | — | back |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR15-01 | FN-12 | Say exactly what is bought | Users 13+ without purchase | Top | Two short facts, no dark patterns (STD-SCR-06) | Users unsure what they pay for | AC FN12-01 |
| ITEM-SCR15-02 | FN-12 | Start the one-time purchase | Users 13+ without purchase | Bottom | Price inside the button: no surprise at checkout | No purchase path | AC FN12-01, FN12-02 |
| ITEM-SCR15-03 | FN-12 | Leave without buying | All visitors | Top left | Always visible: no forced upsell | Feels like a trap | — |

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
Applies: AC-FN12-01, AC-FN12-02, AC-FN12-03, AC-FN12-04 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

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
| 0.1 | 2026-12-11 | First draft, wave W2 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
