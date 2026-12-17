# Screen Specification SCR-14 Profile and avatar

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W2) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-08 personal profile with own or system avatar (Owner scope) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01 · FN-08 · UC-01 · SVC-01 · TBL-06, FILE-01 |
| Mockup | 41_mockups/SCR-14.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Settings profile card / Today avatar | — | edit |

| Action | Destination |
|---|---|
| Save | back |
| Back with unsaved changes | MSG-W-08 confirm |

## 2. Layout
Avatar large preview, avatar grid with family tabs, 'Use my photo', name field, main mode, Save.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR14-01 | Avatar picker | grid + photo button | — | system avatar families (6 × 4) + "Use my photo" | current | TBL-06 | yes |
| ITEM-SCR14-02 | Name field | text 48 dp | no | max 24 chars, emoji allowed | empty | TBL-06.display_name | yes |
| ITEM-SCR14-03 | Main mode | segmented 2 | — | Work \| Personal | current | TBL-06.main_mode | yes |
| ITEM-SCR14-04 | Save | button 48 dp | — | "Save" | — | — | EVT-SCR14-02 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR14-01 | FN-08 | Choose how you appear | All users | Top | Original GSS avatars (Canva-made, licence logged in ASSETS.md); own photo via Photo Picker | No personalisation | AC FN08-02 |
| ITEM-SCR14-02 | FN-08 | Greeting name | All users | Under avatar | Optional; app works with no name | Generic greeting | AC FN08-01 |
| ITEM-SCR14-03 | FN-05, FN-06 | Default mode for new pages | All users | Under name | Same control as Today | Users re-pick mode each time | — |
| ITEM-SCR14-04 | FN-08 | Commit profile | All users | Bottom | Explicit save | Edits lost | AC FN08-01 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR14-01 | Tap avatar | SVC-01 | — | — |
| EVT-SCR14-02 | Tap Save | SVC-01 | — | prev |
| EVT-SCR14-03 | Back with changes | — | MSG-W-08 | prev |

## 5. States
| State | Display |
|---|---|
| Own photo set | shows photo, 'Remove photo' link |
| Photo Picker cancelled | no change |

## 6. Input validation
Name ≤ 24 characters (counter at 20).

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| profile.title | Profile | 12 | plain |
| profile.usePhoto | Use my photo | 16 | plain |
| profile.removePhoto | Remove photo | 16 | plain |
| profile.name | Your name | 16 | plain |
| profile.mainMode | Start new pages in | 24 | plain |
| profile.save | Save | 8 | plain |

## 8. What-ifs
Large photo → cropped to 512 px square, ≤ 300 KB, encrypted

## 9. UI non-functional
Avatar grid lazy-loads; all avatars bundled (offline)

## 10. Acceptance criteria
Applies: AC-FN08-01, AC-FN08-02, AC-FN08-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None.

## 10b. Consent, age, permissions
No permission (Photo Picker).

## 10c. Offline, devices, localization
Fully offline. ARB profile.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-08}

## 10e. Security
Own photo never leaves device; excluded from Work exports (AC FN08-03)

## 10f. Mascot & motion
Avatars are not a mascot (no states, no animation)

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|
| Q-P4-05 | System avatar families: how many at launch? | 6 families × 4 = 24, made with Canva per Owner; licence logged |

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W2 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
