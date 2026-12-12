# Screen Specification SCR-07 Layout and frame picker

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W0) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-05/06: change the look of a page without leaving it (Owner scope: frames per mode) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01, BR-04 · FN-05, FN-06, FN-13 · UC-05 · SVC-04 · TBL-05, TBL-01 |
| Mockup | 41_mockups/SCR-07.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Editor Layout | mode, current template | sheet half height |

| Action | Destination |
|---|---|
| Tap item | apply instantly, sheet stays open for more changes (EVT-SCR07-01 next = stay) |
| Tap locked pack | SCR-16 |
| Swipe down / back | SCR-06 |

## 2. Layout
Sheet: handle, title, tabs (Layouts|Frames for Personal also Stickers), grid, colour row (Personal). Page stays visible behind the sheet.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR07-01 | Sheet handle + title | header | — | "Layouts" (Work) / "Frames" (Personal) | by mode | — | — |
| ITEM-SCR07-02 | Layout grid (Work) | grid 3 cols | — | 6 layouts: Daily log, Meeting note, Checklist, Weekly plan, Project log, Blank grid | current | Template catalogue | tap → apply |
| ITEM-SCR07-03 | Frame family grid (Personal) | grid 3 cols | — | 10 families with thumbnail; locked packs show 'Ad' badge | current | Template catalogue + TBL-05 | tap → apply / → SCR-16 |
| ITEM-SCR07-04 | Colour row | 7 swatches 48 dp, label = colour name | — | page colours Paper, Blush, Sky, Sage, Sand, Lilac, Night (separate from mood colours); Custom later (A004-CR-008) | frame default | TBL-01.colour | yes |
| ITEM-SCR07-05 | Stickers tab | editor toolbar Stickers tool → sticker sheet (A004-CR-008, T-032) | — | original GSS sticker set | — | TBL-01.sticker_json | drag onto page |
| ITEM-SCR07-06 | Done bar | hint + filled button 88×48 dp | — | "Kept when you save the page" / "Done" | — | — | Done closes the sheet (CR-021, proposed) |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR07-01 | FN-05, FN-06 | Name what is being chosen | Editor users | Top of sheet | Word changes with mode so it reads naturally | Users unsure what the sheet changes | — |
| ITEM-SCR07-02 | FN-05 | Pick a work layout fast | Work mode | Sheet body | Thumbnails show structure, label under each | Owner's 6 layouts unreachable | AC FN05-01 |
| ITEM-SCR07-03 | FN-06, FN-13 | Pick a personal frame family | Personal mode | Sheet body | Large thumbnails: style is visual | Personal styles unreachable | AC FN06-01, FN13-01 |
| ITEM-SCR07-04 | FN-06 | Personal colour choice (Owner scope) | Personal mode | Under grid | Own page palette, not mood colours, so a page colour is never read as a mood | No colour personalisation | AC FN06-01 |
| ITEM-SCR07-05 | FN-06 | Decorate pages (Gen Z expressive layer) | Personal mode | Second tab of sheet | Original art only (copyright rule) | Personal pages feel flat | Sticker use per entry |
| ITEM-SCR07-06 | FN-05, FN-06 | Explicit end to the choice | Anyone picking a look | Sheet bottom | Hint says page Save keeps it: no second save | Unsure if the look is saved | Done vs swipe closes |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR07-01 | Tap item | SVC-04 | — | stay (sheet open) |
| EVT-SCR07-02 | Tap locked pack | — | — | 16 |

## 5. States
| State | Display |
|---|---|
| Loading thumbnails | placeholders ≤ 200 ms |
| Locked pack | badge 'Ad' (label 'Unlock with an ad') |
| Offline + undownloaded pack | greyed, 'Needs internet' |
| Under 13 | all packs free, no badge, no ads (RULE-11, A004-DEC-09) |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| picker.layouts | Layouts | 14 | plain |
| picker.frames | Frames | 14 | plain |
| picker.stickers | Stickers | 14 | plain |
| picker.needsInternet | Needs internet | 18 | plain |
| picker.adBadge | Ad | 4 | plain |
| layout.daily | Daily log | 14 | plain |
| layout.meeting | Meeting note | 14 | plain |
| layout.checklist | Checklist | 14 | plain |
| layout.weekly | Weekly plan | 14 | plain |
| layout.project | Project log | 14 | plain |
| layout.blank | Blank grid | 14 | plain |

## 8. What-ifs
Change layout with content → content kept, overflow into Notes (AC FN05-02) · Rapid taps → last wins · Sheet dragged during render → no crash

## 9. UI non-functional
Apply ≤ 1 s (AC FN05-01) · grid 2-3 cols at 360 dp; 200% font labels wrap

## 10. Acceptance criteria
Applies: AC-FN05-01, AC-FN05-02, AC-FN05-03, AC-FN06-01, AC-FN06-02, AC-FN06-03, AC-FN13-01, AC-FN13-02, AC-FN13-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
No ad on this sheet; 'Ad' badge only labels the rewarded path (STD-SCR-07).

## 10b. Consent, age, permissions
Under 18: rewarded is non-personalized. Under 13: packs free and no ad requests (RULE-11, A004-DEC-09).

## 10c. Offline, devices, localization
Bundled 6 layouts + 10 families offline; extra packs need network. ARB picker.*, layout.*

## 10d. Measurement (GIC)
gss_feature_use FN-05/FN-06 on apply

## 10e. Security
Template catalogue bundled and signed with the app (no remote code); FLAG_SECURE while Lock is on

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|
| Q-P4-02 | Under-13 unlock policy | Decided A004-DEC-09: packs free, no ads |

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W0 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
| 0.3 | 2026-12-12 | CR-022: frame grid 3 columns (9 of 11 tiles in view at 360x800); CR-021 (proposed): ITEM-SCR07-06 Done bar |
