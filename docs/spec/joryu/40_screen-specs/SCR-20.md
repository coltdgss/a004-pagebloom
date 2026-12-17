# Screen Specification SCR-20 Reminder permission pre-prompt

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W2) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose |  |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01 · FN-11 · UC-09 · SVC-08 · TBL-07 |
| Mockup | 41_mockups/SCR-20.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Settings Reminder: user picked a time and permission is missing (Android 13+) | time | STD-SCR-11@1 |

| Action | Destination |
|---|---|
| Allow | system prompt |
| Not now | back, reminder off |

## 2. Layout
Uses STD-SCR-11@1. Flow: Settings row → time picker → this screen only if POST_NOTIFICATIONS is not granted. Android 12 and lower: skipped (no runtime permission). RULE-09: a reminder is never offered by the app before the 2nd page; from Settings the user may set it any time (user-initiated). Mockup: none, standard screen.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR20-01 | Explanation | title + one line | — | "Get a gentle nudge at {time}" + "Only the time is shown, never your pages." | — | TBL-07.reminder_time | no |
| ITEM-SCR20-02 | Allow | button 48 dp | — | "Allow" → system POST_NOTIFICATIONS prompt | — | system | EVT-SCR20-01 |
| ITEM-SCR20-03 | Not now | text button 48 dp | — | "Not now" → reminder stays off | — | — | EVT-SCR20-02 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR20-01 | FN-11 | Explain before the system asks (RULE-09) | Users turning on a reminder | Top | Plain promise matches RULE-07 | Users deny the system prompt | AC FN11-02 |
| ITEM-SCR20-02 | FN-11 | Move to the system prompt | Same | Bottom | Our button only opens the system prompt | — | AC FN11-01 |
| ITEM-SCR20-03 | FN-11 | Respect a no | Same | Bottom | Equal weight with Allow (no dark pattern) | Forced permission | AC FN11-02 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR20-01 | Tap Allow | SVC-08 | — | system prompt |
| EVT-SCR20-02 | Tap Not now | SVC-08 | — | 13 |

## 5. States
| State | Display |
|---|---|
| Android ≤ 12 | screen skipped |
| Permission permanently denied | MSG-I-07 with 'Open settings' |
| Granted | reminder saved, back to SCR-13 |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| notif.title | Get a gentle nudge at {time} | 40 | warm |
| notif.allow | Allow | 10 | plain |
| notif.notNow | Not now | 10 | plain |
| notif.body | Only the time is shown, never your pages. | 44 | plain |

## 8. What-ifs
Inherited

## 9. UI non-functional
Inherited

## 10. Acceptance criteria
Applies: AC-FN11-01, AC-FN11-02, AC-FN11-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None.

## 10b. Consent, age, permissions
POST_NOTIFICATIONS asked only here (RULE-09).

## 10c. Offline, devices, localization
Offline. ARB notif.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-11}

## 10e. Security
Notification text fixed, no entry content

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
