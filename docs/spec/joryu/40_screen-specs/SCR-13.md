# Screen Specification SCR-13 Settings

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W2) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | User control over lock, reminder, privacy, purchases, backup (STD-SCR-04 + FN-10/11/12/19/20) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-02, BR-04 · FN-10, FN-11, FN-12, FN-19, FN-20 · UC-08, UC-09, UC-10 · SVC-07, SVC-08, SVC-09, SVC-12 · TBL-06, TBL-07, TBL-08 |
| Mockup | 41_mockups/SCR-13.html |
| Bản UI | v7.43 (UI KB; Calm Night look = family ho-thien-ngu: bang-token-bo-da, trang-chu, thanh-tab-chinh, cai-dat, nut-va-o-nhap-cung-mot-da; My room builder CR-056: no ready pattern, mechanism from dashkit/van-phong-isometric-tro-ly-ai and the sticker layer) |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Tab Settings | — | list |

| Action | Destination |
|---|---|
| Profile card | SCR-14 |
| Lock | SCR-01 setup |
| Reminder | time picker, then SCR-20 if permission is missing |
| Backup | SCR-17 |
| Trash | SCR-19 |
| Remove ads | SCR-15 (hidden under 13) |
| Privacy options | SCR-03 (UMP form) |
| Legal | SCR-18 |

## 2. Layout
Uses STD-SCR-04@1 (theme, language, notifications, privacy options, legal, restore purchases, version). Deviation: profile card on top; groups Privacy (Lock, Privacy options), Accessibility (Mood symbols), Habits (Reminder), Data (Backup, Trash), Purchases (Remove ads, Restore), About (Legal and about, Version). 'Do not sell or share' lives inside the Privacy options form (UMP US-states message), not as a Settings row (AC FN19-05).

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR13-01 | Profile card | card 72 dp | — | avatar + name + mode | — | TBL-06 | tap → SCR-14 |
| ITEM-SCR13-02 | Lock row | switch row 56 dp | — | "App lock" + PIN/biometric setup | off | TBL-07.lock_enabled | yes |
| ITEM-SCR13-03 | Reminder row | row + time | — | "Daily reminder" + time | off | TBL-07.reminder_time | yes → time picker → SCR-20 |
| ITEM-SCR13-04 | Backup row | row | — | "Backup and restore" + last backup date | — | — | → SCR-17 |
| ITEM-SCR13-05 | Trash row | row | — | "Trash" + count | — | REPO-ENTRY-R | → SCR-19 |
| ITEM-SCR13-06 | Privacy options row | row 48 dp | — | "Privacy options"; opens the UMP privacy options form (includes 'Do not sell or share' for US/GPC) | — | IF-UMP | EVT-SCR13-03 |
| ITEM-SCR13-07 | Mood symbols switch | switch row 56 dp | — | "Mood symbols" shows 1–5 on calendar cells | off (on if system high contrast) | TBL-07.mood_symbols | yes |
| ITEM-SCR13-08 | Remove ads row | row 48 dp | — | "Remove ads"; hidden under 13 and after purchase | shown | TBL-08 | → SCR-15 |
| ITEM-SCR13-09 | Restore purchases row | row 48 dp | — | "Restore purchases" | — | IF-BILLING | EVT-SCR13-04 |
| ITEM-SCR13-10 | Legal and about row | row 48 dp | — | "Legal and about" | — | — | → SCR-18 |
| ITEM-SCR13-11 | Version | text | — | "Version 1.0.0 (100)" | — | package info | no |
| ITEM-SCR13-12 | Image details switch | switch row 48 dp | — | "Add app name to image details"; subtitle "Only the app name and version. Never your words or location." | on | TBL-07 export.metadata | yes |
| ITEM-SCR13-13 | Personal insights switch | switch row 48 dp | — | "Personal insights"; subtitle "Patterns from dates and moods, on this phone only." | on | TBL-07 insights.enabled | yes |
| ITEM-SCR13-21 | Interface style row + screen | settings row → full screen (KB forms/cai-dat-tu-luu): live preview, 6 set tiles, one card with a sliding pill per part (Buttons, Frames, Headings, Spacing, Tab bar); tap saves + toast with Undo; Reset | — | "Interface style" (uiKit.* keys) | Modern | TBL-07 ui.kit | yes |
| ITEM-SCR13-22 | Settings zones | each group is a folding zone card (name + chevron), all closed on entry; one open at a time; a tap outside closes it; Appearance first with every look setting | — | group names (settings.group.*) | all closed | — | yes |
| ITEM-SCR13-23 | Calm Night look | switch at the top of Appearance; on = whole app in the ho-thien-ngu look (night sky, Lora/Quicksand, glass cards, pill controls, dark); off = Space and interface style as before | — | look.calmNight, look.calmNightHint | off | TBL-07 ui.look | yes |
| ITEM-SCR13-24 | My room builder | row "My room" under Writing desk when the desk is My room, and opens when My room is picked → full screen: isometric room on a square canvas (Owner pick 2026-12-31), starts Home / Classroom / Workspace, wall and floor colours, tray tabs Home / Class / Work / Decor of code-drawn pieces; tap adds, drag moves (floor grid, or along the walls), drawn back to front; tap selects: Flip, Size, Remove; Undo; every change saves; Style Colour / Colour it in (CR-057: line art, Crayons Move / 12 crayons / Eraser, a tap colours a piece, the floor, a wall or the ceiling; CR-058: hand-drawn lines, room seen from inside in perspective, curtains) | — | room.* keys | Home start | TBL-07 room.layout | yes |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR13-01 | FN-08 | Settings doubles as 'Me' (deviation) | All users | Top of Settings | Card on top saves a 5th tab (P-017) | Profile hard to find | Profile edits per WAU |
| ITEM-SCR13-02 | FN-10 | Turn privacy lock on/off | All users | Privacy group | Switch: binary setting | Lock unreachable | AC FN10-01 |
| ITEM-SCR13-03 | FN-11 | Habit support | All users | Habits group | Time shown in the row | No reminder | AC FN11-01 |
| ITEM-SCR13-04 | FN-20 | Protect data on phone change | All users | Data group | Date shows backup freshness | Data loss on device change | AC FN20-01 |
| ITEM-SCR13-05 | FN-01 | Reach deleted pages | All users | Data group | Count hints there is something to recover | Trash unreachable | AC TR-02 |
| ITEM-SCR13-06 | FN-19 | Change ad consent any time | All users | Privacy group | One entry for all consent choices, the CMP form itself (AC FN19-03, FN19-05) | Consent cannot be withdrawn: unlawful in EEA | AC FN19-03 |
| ITEM-SCR13-07 | FN-17 | Mood readable without colour | Colour-blind users | Accessibility group | Switch: binary | Calendar unreadable for colour-blind users | AC FN17-03 |
| ITEM-SCR13-08 | FN-12 | Offer the ad-free option | Users 13+ without purchase | Purchases group | Plain row, no banner-style upsell | No way to pay instead of seeing ads | AC FN12-04 |
| ITEM-SCR13-09 | FN-12 | Get the purchase back after reinstall | Users 13+ | Purchases group | Required by Play for one-time products | Paid users see ads again | AC FN12-03 |
| ITEM-SCR13-10 | FN-19 | Reach terms, privacy policy, licences | All users | About group | One row; details in SCR-18 | Legal texts unreachable (store policy) | — |
| ITEM-SCR13-11 | FN-19 | Support: know the build | All users | About group, last line | Plain caption | Support cannot identify builds | — |
| ITEM-SCR13-12 | FN-07 | Control tool-provenance metadata (BRM-04) | Privacy-minded users | Privacy group | Switch + plain subtitle | Hidden file details users cannot turn off | AC FN07-05 |
| ITEM-SCR13-13 | FN-23 | Turn insights off (RULE-13) | All users | Privacy group | Switch + plain subtitle | No control over inferences | AC FN23-05 |
| ITEM-SCR13-21 | FN-13 | Make the app look like mine, part by part (CR-048) | All users | Appearance group | Preview + autosave with Undo (P-UNB0); sets from UI/UX KB (Mobile ✓, motion 0) | One look for everyone; Owner request unmet | test/app/settings/cr048_ui_kit_test.dart |
| ITEM-SCR13-22 | FN-13 | Find a setting without a long list (CR-049) | All users | Whole screen | Zones closed by default, accordion, tap outside closes | Long scroll, look settings hard to find | test/app/settings/cr049_zones_test.dart |
| ITEM-SCR13-23 | FN-13 | Switch the whole app to a calm night design (CR-052) | All users | Appearance zone | One switch, saved, reversible without losing the Space | Only colour changes, no different design language | test/app/settings/cr052_calm_night_test.dart |
| ITEM-SCR13-24 | FN-13 | Write inside a room I built myself: home, classroom or workplace (CR-056) | All users | Appearance zone > Writing desk | Writing desk so one room serves every page; drawn pieces, snap to wall/floor, autosave + Undo; still picture (motion 0) | Page background only from fixed sets; Owner request unmet | test/app/room/cr056_my_room_test.dart |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR13-01 | Switch Lock | SVC-07 | — | 01 setup |
| EVT-SCR13-02 | Pick time | SVC-08 | — | time picker, then 20 if permission missing |
| EVT-SCR13-03 | Tap Privacy options | SVC-12 | — | 03 |
| EVT-SCR13-04 | Tap Restore | SVC-09 | MSG-I-03 | — |
| EVT-SCR13-05 | Inside the Privacy options form (US or GPC) | SVC-12 | MSG-I-06 | — |
| EVT-SCR13-06 | Tap Remove ads row (hidden for under 13) | — | — | 15 |
| EVT-SCR13-07 | Notification permission denied | SVC-08 | MSG-I-07 | system settings |

## 5. States
| State | Display |
|---|---|
| Remove ads owned | row shows 'Ads removed' check |
| Under 13 | Purchases group hidden |
| Privacy options form unavailable | row opens MSG-E-15 when offline |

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
| settings.moodSymbols | Mood symbols | 20 | plain |
| settings.version | Version {version} | 24 | plain |
| settings.groupPrivacy | Privacy | 16 | plain |
| settings.groupAccessibility | Accessibility | 20 | plain |
| settings.groupHabits | Habits | 16 | plain |
| settings.groupData | Data | 16 | plain |
| settings.groupPurchases | Purchases | 16 | plain |
| settings.groupAbout | About | 16 | plain |
| settings.legal | Legal and about | 20 | plain |
| settings.imageDetails | Add app name to image details | 36 | plain |
| settings.imageDetailsSub | Only the app name and version. Never your words or location. | 70 | plain |
| settings.insights | Personal insights | 30 | plain |
| settings.insightsSub | Patterns from dates and moods, on this phone only. | 60 | plain |

## 8. What-ifs
Restore purchases or Privacy options offline → MSG-E-15 · Lock turned off → asks PIN/biometric first

## 9. UI non-functional
All rows ≥ 56 dp; TalkBack reads switch state

## 10. Acceptance criteria
Applies: AC-FN10-01, AC-FN10-02, AC-FN10-03, AC-FN11-01, AC-FN11-02, AC-FN11-03, AC-FN12-01, AC-FN12-02, AC-FN12-03, AC-FN12-04, AC-FN19-01, AC-FN19-02, AC-FN19-03, AC-FN19-04, AC-FN19-05, AC-FN20-01, AC-FN20-02, AC-FN20-03, AC-FN20-04, AC-FN20-05 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None.

## 10b. Consent, age, permissions
Privacy options always reachable (≤ 2 taps, STD-SCR-01 AC); 'Do not sell or share' appears inside that form for US users or when GPC is on (AC FN19-05).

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
| 0.1 | 2026-12-11 | First draft, wave W2 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
| 0.3 | 2026-12-12 | CR-012: Image details switch in Privacy group (built with T-014) |
| 0.4 | 2026-12-12 | CR-013: Personal insights switch |
| 0.5 | 2026-12-22 | CR-048: Interface style row and screen (ITEM-SCR13-21); CR-046 language row is ITEM-SCR13-20 in the registry |
| 0.6 | 2026-12-22 | CR-049: folding Settings zones, Appearance first (ITEM-SCR13-22) |
| 0.7 | 2026-12-23 | CR-052: Calm Night look switch (ITEM-SCR13-23), Bản UI v7.19 |
| 0.8 | 2026-12-30 | CR-056: My room desk and room builder (ITEM-SCR13-24), Bản UI v7.43 (no ready pattern; core drawn new) |
| 0.9 | 2026-12-31 | CR-056: room redrawn isometric (Owner card, A004-DEC-55); Front tool removed (depth order is automatic) |
| 1.0 | 2026-12-31 | CR-057: Colour it in style, line art the user colours with crayons (ITEM-SCR13-24) |
| 1.1 | 2026-12-31 | CR-058: Colour it in drawn by hand and seen from inside (perspective), curtains, ceiling colourable |
| 1.2 | 2026-12-31 | CR-059: soft cushions, leafy plants, fuller shelves, Teddy bear and Pile of books, fuller sample rooms |
| 1.3 | 2027-01-01 | CR-060: Recent row in the My room tray, tray opens on the fitting tab, Add another and long press copy a piece |
