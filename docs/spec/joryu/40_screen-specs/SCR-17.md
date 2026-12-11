# Screen Specification SCR-17 Backup and restore

| Item | Content |
|---|---|
| Version / date | 0.1 / 2026-12-11 (P4 wave W0) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | Deviation of STD-SCR-10: portable password backup (FN-20, CR-002) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-02 · FN-20 · UC-10 · SVC-11 · TBL-01..08, FILE-01 |
| Mockup | 41_mockups/SCR-17.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Settings Backup | — | STD-SCR-10@1 + deviation |

| Action | Destination |
|---|---|
| Export | share sheet with .pbk file |
| Import | file picker → confirm → SCR-05 |

## 2. Layout
Uses STD-SCR-10@1 (export in open format, delete all). Deviation: Google backup status, password-protected file export/import (ADR-0002).

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR17-01 | Google backup status | status row | — | "Google backup: text and moods, last {date}" or "Off on this phone" | — | system BackupManager | no |
| ITEM-SCR17-02 | Export file | button 48 dp | — | "Export backup file" → password dialog (≥ 8 chars, confirm) | — | SVC-11 | EVT-SCR17-01 |
| ITEM-SCR17-03 | Import file | button 48 dp | — | "Import backup file" → MSG-W-04 confirm | — | SVC-11 | EVT-SCR17-02 |
| ITEM-SCR17-04 | Photos warning | info text | — | "Photos and voice notes are only in the backup file." | — | — | — |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR17-01 | FN-20 | Show what Google backup covers (CR-002) | All users | Top | Honest scope statement avoids false safety | Users think photos are backed up | — |
| ITEM-SCR17-02 | FN-20 | Full portable backup | All users | Middle | Password file: only full backup (ADR-0002) | Photos/voice lost on device change | AC FN20-01 |
| ITEM-SCR17-03 | FN-20 | Restore on a new phone | All users | Middle | Replace with confirm (simpler than merge) | No restore path | AC FN20-02 |
| ITEM-SCR17-04 | FN-20 | Set expectations (CR-002) | All users | Under status | One sentence, no jargon | Surprise data loss | — |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR17-01 | Tap Export + password | SVC-11 | MSG-E-07 | share sheet |
| EVT-SCR17-02 | Pick file + password, confirm replace | SVC-11 | MSG-W-04 | 05 |
| EVT-SCR17-03 | Screen opened | SVC-11 | — | — |

## 5. States
| State | Display |
|---|---|
| Exporting | progress with % |
| Importing | progress; app locked to this screen |
| Wrong password | MSG-E-08, nothing changed |

## 6. Input validation
Password ≥ 8 chars, confirmed (MSG-V-02).

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| backup.google | Google backup: text and moods | 36 | plain |
| backup.googleOff | Google backup is off on this phone | 40 | plain |
| backup.photosNote | Photos and voice notes are only in the backup file. | 56 | plain |
| backup.export | Export backup file | 24 | plain |
| backup.import | Import backup file | 24 | plain |
| backup.password | Backup password | 20 | plain |
| backup.confirm | Confirm password | 20 | plain |

## 8. What-ifs
Low storage during export → MSG-E-07 · Import from newer app version → MSG-E-16 'Update Pagebloom to open this file'

## 9. UI non-functional
Export 500 pages with media ≤ 60 s; file streamed, never fully in memory

## 10. Acceptance criteria
Inherited from P2/CR for: FN-20 (see 25_acceptance-criteria / registry). Test viewpoints: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None.

## 10b. Consent, age, permissions
No effect.

## 10c. Offline, devices, localization
Fully offline. ARB backup.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-20}

## 10e. Security
AES-GCM, Argon2id (m 64 MiB, t 3, p 1); consent/age/PIN not restored

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|
| Q-P4-07 | Backup file extension and format? | '.pbk' = zip of encrypted DB export + media, versioned header |

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W0 |
