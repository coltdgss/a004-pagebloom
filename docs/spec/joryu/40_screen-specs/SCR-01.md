# Screen Specification SCR-01 Lock

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W3) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-10 keep diary private on a shared or lost phone (BR-02 trust) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-02 · FN-10 · UC-08 · SVC-07 · TBL-07 |
| Mockup | 41_mockups/SCR-01.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Cold start with lock on | — | biometric prompt opens at once |
| Return after 60 s in background | — | same |

| Action | Destination |
|---|---|
| Unlocked | last screen or SCR-05 |
| Forgot PIN | info sheet |

## 2. Layout
Full-screen gate on navy: app mark, PIN dots, keypad, biometric and Forgot PIN at the bottom. No tabs, no content behind (FLAG_SECURE, P-020).

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR01-01 | App mark | image 64 dp | — | logo mark only, no app name, no user name | — | asset | no |
| ITEM-SCR01-02 | PIN dots | indicator | — | 4–6 dots, filled per digit | empty | — | no |
| ITEM-SCR01-03 | Keypad | grid 3×4, keys 64 dp | — | digits 0–9, delete | — | — | yes |
| ITEM-SCR01-04 | Biometric button | icon button 48 dp | — | fingerprint/face glyph; hidden if not enrolled | shown | system BiometricPrompt | yes |
| ITEM-SCR01-05 | Forgot PIN link | text button 48 dp | — | "Forgot PIN?" | — | — | yes |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR01-01 | FN-10 | Show which app is locked without revealing anything personal | Users with lock on | Top | Logo only: name or avatar would leak who owns it | Lock screen looks like a system error | — |
| ITEM-SCR01-02 | FN-10 | Feedback on digits typed | Users with lock on | Under mark | Dots hide digits from onlookers | No typing feedback | AC FN10-02 |
| ITEM-SCR01-03 | FN-10 | Enter PIN | Users with lock on | Lower half | Own keypad: no system keyboard learning or suggestions | PIN could leak to keyboard apps | AC FN10-02 |
| ITEM-SCR01-04 | FN-10 | Re-open the biometric prompt after cancel | Users with biometrics | Keypad bottom-left | System prompt only; no custom biometrics (W8 SCR-01) | Stuck on PIN after one cancel | AC FN10-01 |
| ITEM-SCR01-05 | FN-10 | Explain the honest recovery path | Users who forgot | Below keypad | Link, not a button: rare action | Users uninstall in panic and lose data | Q-P4-09 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR01-01 | Screen shown | SVC-07 | — | 05 |
| EVT-SCR01-02 | 4-6 digits typed | SVC-07 | MSG-E-01 | 05 |
| EVT-SCR01-03 | 6th attempt within lockout | SVC-07 | MSG-E-10 | — |
| EVT-SCR01-04 | Tap Forgot PIN? | — | — | info sheet |

## 5. States
| State | Display |
|---|---|
| Biometric prompt open | system sheet over the gate |
| Wrong PIN | dots shake, MSG-E-01 |
| Locked out | keypad disabled, MSG-E-10 countdown |
| No biometrics enrolled | biometric button hidden |

## 6. Input validation
PIN 4–6 digits; check on the 4th digit if the stored PIN has 4, and so on (length stored, not shown).

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| lock.enterPin | Enter your PIN | 20 | plain |
| lock.forgot | Forgot PIN? | 16 | plain |
| lock.forgotBody | Your PIN can't be recovered because your pages never leave this phone. | 120 | plain |
| lock.forgotBiometric | If you can use your fingerprint or face, unlock with it and set a new PIN. | 120 | plain |
| lock.forgotReset | Otherwise, clear the app's data in system settings, then import your backup file. | 120 | plain |

## 8. What-ifs
5 wrong PINs → 30 s, then doubling up to 5 min (MSG-E-10) · Biometric changed in system → PIN required once · App killed during lockout → countdown persists (TBL-07.lockout_until)

## 9. UI non-functional
Unlock to first frame ≤ 1 s (NFR-PER-01); keypad keys 64 dp; works at 200% font (dots scale, keypad stays 3×4)

## 10. Acceptance criteria
Applies: AC-FN10-01, AC-FN10-02, AC-FN10-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None. No ad SDK calls before unlock.

## 10b. Consent, age, permissions
No effect.

## 10c. Offline, devices, localization
Fully offline. ARB lock.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-10} on lock enabled only; never on unlock attempts

## 10e. Security
PIN hash Argon2id in Keystore-wrapped prefs; FLAG_SECURE; recent-apps thumbnail blank

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|
| Q-P4-09 | Forgot PIN: offer an in-app 'Erase and start over'? | No. Info sheet only (lock.forgotBody, lock.forgotBiometric, lock.forgotReset); erase is done in system settings, so no destructive button in the app |

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W3 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
