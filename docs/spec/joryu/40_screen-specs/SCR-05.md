# Screen Specification SCR-05 Today

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W0) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-09 daily home: write today's page fast and see the streak (BR-01, BR-03) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01, BR-03 · FN-01, FN-08, FN-09, FN-11 · UC-02, UC-06 · SVC-06, SVC-02 (read) · TBL-01, TBL-06 |
| Mockup | 41_mockups/SCR-05.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Unlock / cold start / tab | — | default tab |
| Widget + | — | SCR-06 directly |

| Action | Destination |
|---|---|
| + | SCR-06 (mode = switch value) |
| Card | SCR-09 (entry id) |
| Avatar | SCR-14 |

## 2. Layout
Header: greeting, avatar · Status: streak chip, mode switch · Content: today's cards / empty state · Action: FAB · Footer: tab bar. No ad slot (RULE-04).

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR05-01 | Greeting + name | text | — | "Hi, {name}" / "Hi there" if empty, 1 line | from profile | TBL-06.display_name | no |
| ITEM-SCR05-02 | Avatar button | image button 48 dp, label "Profile" | — | circle | system avatar 1 | TBL-06.avatar_ref | tap → SCR-14 |
| ITEM-SCR05-03 | Streak chip | chip | — | "{n}-day streak"; skip day badge "1 skip day used" | 0 hidden | SVC-06 (RULE-02) | no |
| ITEM-SCR05-04 | Mode switch | segmented 2 | — | Work \| Personal | profile.main_mode | TBL-06.main_mode | yes |
| ITEM-SCR05-05 | Today's pages list | list of cards | — | card: time, mood chip (colour+word), first line, media icons | empty | REPO-ENTRY-R today | tap → SCR-09 |
| ITEM-SCR05-06 | Empty state | illustration + text | — | "Your page for today is waiting." + arrow to + | shown when 0 today | — | no |
| ITEM-SCR05-09 | Retry (error state) | text button 48 dp | — | "Retry" | shown on MSG-E-11 | — | tap → reload |
| ITEM-SCR05-07 | New page FAB | FAB 64 dp | — | + icon, label "New page" for TalkBack | — | — | tap → SCR-06 |
| ITEM-SCR05-08 | Tab bar | nav bar 64 dp | — | Today / History / Stats / Settings, glyph + label | Today | — | — |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR05-01 | FN-08 | Makes the diary feel personal | All users | Top of Today | Short greeting, no time-of-day guessing | Screen feels generic (D1) | AC FN08-01 |
| ITEM-SCR05-02 | FN-08 | Identity + shortcut to profile | All users | Top right | Avatar instead of a gear: Settings is a tab already | No quick path to profile | Taps per WAU |
| ITEM-SCR05-03 | FN-09 | Gentle habit cue (BR-01) | All users with ≥1 entry | Under greeting | Small chip; never red, never 'you lost' | Retention hook gone | D7 vs streak users |
| ITEM-SCR05-04 | FN-05, FN-06 | Switch Work/Personal for the next page | All users | Under streak | Segmented: two equal choices, visible state | Users stuck in one mode | Mode share per entry |
| ITEM-SCR05-05 | FN-09 | See what you wrote today | All users | Main area | Cards show mood word + colour (RULE-01, AA) | Users can't see today's pages | Cards opened per DAU |
| ITEM-SCR05-06 | FN-01 | Invite the first page without pressure | New/idle users | When list empty | Text points at +, no extra button (one primary action) | Blank screen confuses new users | First-entry rate D0 |
| ITEM-SCR05-09 | FN-09 | Recover from a read error | Users hitting a DB error | Error state only | Single retry; no error codes (STD-SCR-08) | User stuck on an error | Crash-free sessions |
| ITEM-SCR05-07 | FN-01 | Start the core action in one tap | All users | Bottom right above tab bar | FAB in thumb zone; only primary action on screen | Core action buried | gss_core_action funnel |
| ITEM-SCR05-08 | P-017 | Move between the 4 areas | All users | Bottom | Labels always shown (UI-1.5 64 dp) | Areas unreachable | Tab switches per session |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR05-01 | Tap + | — | — | 06 |
| EVT-SCR05-02 | Tap entry card | — | — | 09 |
| EVT-SCR05-03 | Tap Work/Personal | SVC-01 | — | — |

## 5. States
| State | Display |
|---|---|
| Loading | skeleton cards ≤ 300 ms |
| Empty | ITEM-06 |
| With data | cards newest first |
| Error (DB read) | MSG-E-11 + Retry |
| Locked | SCR-01 shown first |

## 6. Input validation
None (no input).

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| today.greeting | Hi, {name} | 24 | warm |
| today.greetingNoName | Hi there | 24 | warm |
| today.streak | {count}-day streak | 20 | encouraging |
| today.skipUsed | 1 skip day used | 20 | neutral |
| today.empty | Your page for today is waiting. | 48 | inviting |
| today.newPage | New page | 16 | plain |
| common.modeWork | Work | 10 | plain |
| common.modePersonal | Personal | 10 | plain |
| common.retry | Retry | 10 | plain |
| tab.today | Today | 10 | plain |
| tab.history | History | 10 | plain |
| tab.stats | Stats | 10 | plain |
| tab.settings | Settings | 10 | plain |
| today.profile | Profile | 12 | plain |

## 8. What-ifs
Double tap + → one editor (debounce 500 ms) · Back on Today → app background · Day changes at midnight while open → list refreshes · 200 entries in a day → lazy list

## 9. UI non-functional
Open ≤ 300 ms from tab; cold start to Today ≤ 2 s (NFR-PER-01) · 360×640 dp, font 200% wraps greeting to 2 lines · TalkBack: cards read 'mood, time, first line' · dark mode tokens

## 10. Acceptance criteria
Applies: AC-FN01-01, AC-FN01-02, AC-FN01-03, AC-TR-01, AC-TR-02, AC-TR-03, AC-FN08-01, AC-FN08-02, AC-FN08-03, AC-FN09-01, AC-FN09-02, AC-FN09-03, AC-FN11-01, AC-FN11-02, AC-FN11-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None. RULE-04 (home of the core action; keep it calm).

## 10b. Consent, age, permissions
No effect. No permission requested here.

## 10c. Offline, devices, localization
Fully offline. ARB keys today.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-09} on first open per day

## 10e. Security
No sensitive data in logs; FLAG_SECURE when Lock on (P-020)

## 10f. Mascot & motion
No mascot (FN-16 Won't)

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W0 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
