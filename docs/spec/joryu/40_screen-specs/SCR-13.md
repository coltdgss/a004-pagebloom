# Screen Specification SCR-13 Settings

| Item | Content |
|---|---|
| Version / date | 0.1 / 2026-12-11 (P4 wave W0) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | User control over lock, reminder, privacy, purchases, backup (STD-SCR-04 + FN-10/11/12/19/20) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-02, BR-04 · FN-10, FN-11, FN-12, FN-19, FN-20 · UC-08, UC-09, UC-10 · SVC-07, SVC-08, SVC-09, SVC-12 · TBL-06, TBL-07, TBL-08 |
| Mockup | 41_mockups/SCR-13.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Tab Settings | — | list |

| Action | Destination |
|---|---|
| Profile card | SCR-14 |
| Lock | SCR-01 setup |
| Reminder | SCR-20 then time picker |
| Backup | SCR-17 |
| Trash | SCR-19 |
| Remove ads | SCR-15 (hidden under 13) |
| Privacy options | SCR-03 (UMP form) |
| Legal | SCR-18 |

## 2. Layout
Uses STD-SCR-04@1 (theme, language, notifications, privacy options, legal, restore purchases, version). Deviation: profile card on top; groups Privacy (Lock, Privacy options, Do not sell or share – US/GPC only), Habits (Reminder), Data (Backup, Trash), Purchases (Remove ads, Restore), About (Legal, Version).

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR13-01 | Profile card | card 72 dp | — | avatar + name + mode | — | TBL-06 | tap → SCR-14 |
| ITEM-SCR13-02 | Lock row | switch row 56 dp | — | "App lock" + PIN/biometric setup | off | TBL-07.lock_enabled | yes |
| ITEM-SCR13-03 | Reminder row | row + time | — | "Daily reminder" + time | off | TBL-07.reminder_time | yes → time picker → SCR-20 |
| ITEM-SCR13-04 | Backup row | row | — | "Backup and restore" + last backup date | — | — | → SCR-17 |
| ITEM-SCR13-05 | Trash row | row | — | "Trash" + count | — | REPO-ENTRY-R | → SCR-19 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR13-01 | FN-08 | Settings doubles as 'Me' (deviation) | All users | Top of Settings | Card on top saves a 5th tab (P-017) | Profile hard to find | Profile edits per WAU |
| ITEM-SCR13-02 | FN-10 | Turn privacy lock on/off | All users | Privacy group | Switch: binary setting | Lock unreachable | AC FN10-01 |
| ITEM-SCR13-03 | FN-11 | Habit support | All users | Habits group | Time shown in the row | No reminder | AC FN11-01 |
| ITEM-SCR13-04 | FN-20 | Protect data on phone change | All users | Data group | Date shows backup freshness | Data loss on device change | AC FN20-01 |
| ITEM-SCR13-05 | FN-01 | Reach deleted pages | All users | Data group | Count hints there is something to recover | Trash unreachable | AC TR-02 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR13-01 | Switch Lock | SVC-07 | — | 01 setup |
| EVT-SCR13-02 | Pick time | SVC-08 | — | 20 |
| EVT-SCR13-03 | Tap Privacy options | SVC-12 | — | 03 |
| EVT-SCR13-04 | Tap Restore | SVC-09 | MSG-I-03 | — |
| EVT-SCR13-05 | Toggle (US or GPC) | SVC-12 | MSG-I-06 | — |
| EVT-SCR13-06 | Tap Remove ads row (hidden for under 13) | — | — | 15 |
| EVT-SCR13-07 | Notification permission denied | SVC-08 | MSG-I-07 | system settings |

## 5. States
| State | Display |
|---|---|
| Remove ads owned | row shows 'Ads removed' check |
| Under 13 | Purchases group hidden |
| Not US and no GPC | Do not sell row hidden |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| settings.appLock | App lock | 16 | plain |
| settings.reminder | Daily reminder | 20 | plain |
| settings.backup | Backup and restore | 24 | plain |
| settings.trash | Trash | 10 | plain |
| settings.removeAds | Remove ads | 16 | plain |
| settings.adsRemoved | Ads removed | 16 | plain |
| settings.restore | Restore purchases | 24 | plain |
| settings.privacyOptions | Privacy options | 20 | plain |
| settings.doNotSell | Do not sell or share my info | 32 | plain |
| settings.legal | Legal and about | 20 | plain |

## 8. What-ifs
Restore purchases offline → MSG-I-04-like 'Try again when online' (MSG-E-15) · Lock turned off → asks PIN/biometric first

## 9. UI non-functional
All rows ≥ 56 dp; TalkBack reads switch state

## 10. Acceptance criteria
Inherited from P2/CR for: FN-10, FN-11, FN-12, FN-19, FN-20 (see 25_acceptance-criteria / registry). Test viewpoints: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None.

## 10b. Consent, age, permissions
Privacy options always reachable (≤ 2 taps, STD-SCR-01 AC); Do not sell shown for US/GPC (AC FN19-05).

## 10c. Offline, devices, localization
All except Restore purchases and Privacy options form. ARB settings.*

## 10d. Measurement (GIC)
gss_feature_use FN-10/FN-11/FN-20 on change

## 10e. Security
Turning Lock off requires current PIN/biometric

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W0 |
