# Screen Specification SCR-08 Voice recorder

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W0) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-02 capture thoughts by voice when typing is slow (BR-03) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-03 · FN-02 · UC-03 · SVC-03 · TBL-02, FILE-01 |
| Mockup | 41_mockups/SCR-08.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Editor Voice | — | panel replaces keyboard |

| Action | Destination |
|---|---|
| Release | chip added to canvas, panel stays |
| Close panel | SCR-06 |

## 2. Layout
Inline panel: level meter, timer, big hold button, hint text.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR08-01 | Record button | hold button 72 dp; tap-to-start/stop when TalkBack or switch access is on | — | mic glyph; 'Hold to record' / 'Tap to record'; announces 'Recording' / 'Stopped' | idle | — | — |
| ITEM-SCR08-02 | Timer | text | — | "0:32 / 3:00" | 0:00 | — | — |
| ITEM-SCR08-03 | Level meter | bars | — | live input level | flat | mic | — |
| ITEM-SCR08-04 | Close panel | icon button 48 dp, label "Close recorder" | — | down chevron | — | — | → SCR-06 keyboard |
| ITEM-SCR08-05 | Denied state | text + button | — | MSG-I-02 + "Open settings" | when RECORD_AUDIO denied | — | tap → system settings |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR08-01 | FN-02 | Record only while holding | Mic-allowed users | Inline panel | Hold-to-record prevents forgotten recordings | Accidental long recordings | AC FN02-01 |
| ITEM-SCR08-02 | FN-02 | Show the 3-minute limit (RULE-10) | Recording users | Next to button | Remaining-time visible avoids surprise stop | Sudden cut-offs feel like bugs | AC FN02-02 |
| ITEM-SCR08-03 | FN-02 | Confirm the mic hears you | Recording users | Panel centre | Simple bars, no waveform editing in MVP | Silent recordings unnoticed | Empty-recording rate |
| ITEM-SCR08-04 | FN-02 | Return to typing | Recording users | Panel top right | Chevron reads as collapse, not delete | User can't get the keyboard back | — |
| ITEM-SCR08-05 | FN-02 | Explain and recover from a denied mic | Users who denied | Panel body | Plain explanation; typing keeps working | Dead-end Voice button | AC FN02-03 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR08-01 | Hold button | SVC-03 | MSG-I-01 | — |
| EVT-SCR08-02 | Release (or second tap) | SVC-03 | MSG-I-10 | — |
| EVT-SCR08-03 | Tap chevron | — | — | 06 |

## 5. States
| State | Display |
|---|---|
| Permission not asked | pre-text MSG-I-02 then system prompt |
| Denied | MSG-I-02 + 'Open settings' (AC FN02-03) |
| Recording | meter + timer |
| Limit reached | auto-stop MSG-I-01 |
| Too short (<1 s) | discarded, MSG-I-10 |

## 6. Input validation
Duration 1 s – 3:00.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| voice.hold | Hold to record | 20 | plain |
| voice.openSettings | Open settings | 16 | plain |
| voice.tap | Tap to record | 20 | plain |
| voice.recording | Recording | 14 | plain |
| voice.stopped | Stopped | 14 | plain |
| voice.close | Close recorder | 20 | plain |

## 8. What-ifs
Phone call during recording → stop and keep · App backgrounded → stop and keep · Storage full → MSG-E-12

## 9. UI non-functional
Start recording ≤ 200 ms after press; AAC 64 kbps mono (~1.4 MB per 3 min)

## 10. Acceptance criteria
Applies: AC-FN02-01, AC-FN02-02, AC-FN02-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None (RULE-04).

## 10b. Consent, age, permissions
RECORD_AUDIO asked here on first use (RULE-09).

## 10c. Offline, devices, localization
Fully offline. ARB voice.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-02}

## 10e. Security
Audio file encrypted on write; never uploaded; FLAG_SECURE while Lock is on

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W0 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
