# Screen Specification SCR-19 Trash

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W1) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | Recover pages deleted by mistake for 30 days (A004-DEC-05) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-02 · FN-01 · UC-02 · SVC-02 · TBL-01, TBL-02 |
| Mockup | 41_mockups/SCR-19.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Settings > Trash | — | list |

| Action | Destination |
|---|---|
| Back | SCR-13 |

## 2. Layout
Header: back, title 'Trash' · List of deleted pages with days left · Footer note: 'Pages are deleted for good after 30 days.'

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR19-01 | Trash list | list | — | page cards + "{n} days left" | — | REPO-ENTRY-R deleted | — |
| ITEM-SCR19-02 | Restore | text button 48 dp | — | "Restore" | — | — | EVT-SCR19-01 |
| ITEM-SCR19-03 | Delete now | text button 48 dp | — | "Delete now" + confirm MSG-W-05 | — | — | EVT-SCR19-02 |
| ITEM-SCR19-04 | Empty state | text | — | "Trash is empty" | — | — | — |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR19-01 | FN-01 | See what can be recovered | Users who deleted | Main | Days-left makes the 30-day rule visible | Users don't know pages expire | AC TR-02 |
| ITEM-SCR19-02 | FN-01 | Undo a delete | Users | On each card | One tap, no confirm (safe action) | Mistakes permanent | AC TR-02 |
| ITEM-SCR19-03 | FN-01 | User control over own data | Users | On each card | Confirm because it can't be undone | Data kept against the user's will | AC TR-03 |
| ITEM-SCR19-04 | FN-01 | Explain an empty list | Users | Main | Plain | Looks broken | — |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR19-01 | Tap Restore | SVC-02 | — | — |
| EVT-SCR19-02 | Tap Delete now + confirm | SVC-02 | MSG-W-05 | — |

## 5. States
| State | Display |
|---|---|
| Empty | ITEM-04 |
| With data | oldest deletion first |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| trash.title | Trash | 12 | plain |
| trash.daysLeft | {days, plural, =1{1 day left} other{{days} days left}} | 16 | neutral |
| trash.restore | Restore | 10 | plain |
| trash.deleteNow | Delete now | 12 | plain |
| trash.empty | Trash is empty | 20 | plain |
| trash.footer | Pages are deleted for good after 30 days. | 48 | neutral |

## 8. What-ifs
Restore when the original date has new pages → both kept · Purge runs while screen open → list refreshes

## 9. UI non-functional
—

## 10. Acceptance criteria
Applies: AC-FN01-01, AC-FN01-02, AC-FN01-03, AC-TR-01, AC-TR-02, AC-TR-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None.

## 10b. Consent, age, permissions
No effect.

## 10c. Offline, devices, localization
Fully offline. ARB trash.*

## 10d. Measurement (GIC)
none (not a Must FN measure point)

## 10e. Security
Delete now removes DB rows and media files immediately

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W1 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
