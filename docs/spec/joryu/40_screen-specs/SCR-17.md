# Screen Specification SCR-17 Backup and restore

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W2) |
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
| ITEM-SCR17-05 | Export as text | row 48 dp | — | "Export as text" + "Plain text, no password." → MSG-W-06 confirm → share sheet | — | SVC-11 | EVT-SCR17-04 |
| ITEM-SCR17-06 | Delete all data | text button 48 dp, red | — | "Delete all data" → MSG-W-07 confirm, type DELETE | — | SVC-11 | EVT-SCR17-05 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR17-01 | FN-20 | Show what Google backup covers (CR-002) | All users | Top | Honest scope statement avoids false safety | Users think photos are backed up | — |
| ITEM-SCR17-02 | FN-20 | Full portable backup | All users | Middle | Password file: only full backup (ADR-0002) | Photos/voice lost on device change | AC FN20-01 |
| ITEM-SCR17-03 | FN-20 | Restore on a new phone | All users | Middle | Replace with confirm (simpler than merge) | No restore path | AC FN20-02 |
| ITEM-SCR17-04 | FN-20 | Set expectations (CR-002) | All users | Under status | One sentence, no jargon | Surprise data loss | — |
| ITEM-SCR17-05 | FN-20 | Data portability in an open format (STD-SCR-10) | All users | Under backup file | Separate from the password file; warns the file is readable | Users locked into the app | AC FN20-05 |
| ITEM-SCR17-06 | FN-20 | User right to erase everything (STD-SCR-10) | All users | Last row | Red text + typed confirm: cannot be undone | No in-app erase; GDPR erasure request by email | AC FN20-04 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR17-01 | Tap Export + password | SVC-11 | MSG-E-07 | share sheet |
| EVT-SCR17-02 | Pick file + password, confirm replace | SVC-11 | MSG-W-04 | 05 |
| EVT-SCR17-03 | Screen opened | SVC-11 | — | — |
| EVT-SCR17-04 | Tap Export as text, confirm MSG-W-06 | SVC-11 | MSG-W-06 | share sheet |
| EVT-SCR17-05 | Tap Delete all data, confirm MSG-W-07 + type DELETE | SVC-11 | MSG-W-07 | SCR-02 (fresh start) |

## 5. States
| State | Display |
|---|---|
| Exporting | progress with % |
| Importing | progress; app locked to this screen |
| Wrong password | MSG-E-08, nothing changed |

## 6. Input validation
Password ≥ 8 chars (MSG-V-02) and both fields equal (MSG-V-03). Delete all: typed word must equal DELETE.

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
| backup.lostWarning | If you forget this password, nobody can open the file. | 60 | plain |
| backup.exportText | Export as text | 20 | plain |
| backup.exportTextSub | Plain text, no password. | 28 | plain |
| backup.deleteAll | Delete all data | 20 | plain |
| backup.typeDelete | Type DELETE to confirm | 28 | plain |

## 8. What-ifs
Low storage during export → MSG-E-07 · Import from newer app version → MSG-E-16 'Update Pagebloom to open this file'

## 9. UI non-functional
Export 500 pages with media ≤ 60 s; file streamed, never fully in memory

## 10. Acceptance criteria
Applies: AC-FN20-01, AC-FN20-02, AC-FN20-03, AC-FN20-04, AC-FN20-05 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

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
| 0.1 | 2026-12-11 | First draft, wave W2 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
