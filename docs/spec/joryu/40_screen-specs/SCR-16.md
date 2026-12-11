# Screen Specification SCR-16 Unlock frame pack

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W2) |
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
Uses STD-SCR-07@1. Parameters: value shown first (pack preview + 'Unlock {pack} for free'), 'Watch an ad' and 'Remove ads instead'. Deviation: none. Mockup: none, standard screen (STD-SCR-07 sample).

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR16-01 | Pack preview | 3 frame thumbnails | — | frames of the locked pack | — | TBL-05 / bundled assets | no |
| ITEM-SCR16-02 | Watch an ad | button 48 dp | — | "Watch an ad" | — | IF-ADMOB AD-04 | EVT-SCR16-01 |
| ITEM-SCR16-03 | Remove ads instead | text button 48 dp | — | "Remove ads instead", hidden under 13 | shown | — | EVT-SCR16-02 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR16-01 | FN-13 | Show value before asking (STD-SCR-07) | Users who tapped a locked pack | Top | Real frames, not a promo image | Users watch an ad blind | AC FN13-01 |
| ITEM-SCR16-02 | FN-13 | Free unlock by choice | Users 13+ | Primary | User-initiated rewarded only (RULE-06) | No free path to packs | AC FN13-01, FN13-02 |
| ITEM-SCR16-03 | FN-12 | Paid alternative | Users 13+ | Under primary | Secondary style: not pushed | No paid alternative | AC FN12-04 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR16-01 | Tap Watch | SVC-10 | MSG-I-04 | 07 |
| EVT-SCR16-02 | Tap Remove ads instead | — | — | 15 |

## 5. States
| State | Display |
|---|---|
| Under 13 | never shown; pack free per P-022 / CR-005 (pending Owner) |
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
Applies: AC-FN13-01, AC-FN13-02, AC-FN13-03, AD-04 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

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
| 0.1 | 2026-12-11 | First draft, wave W2 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
