# Screen Specification SCR-10 History

| Item | Content |
|---|---|
| Version / date | 0.2 / 2026-12-11 (P4 wave W1) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-09 look back over past pages (BR-01) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01 · FN-09, FN-17 · UC-06 · SVC-06, SVC-10 · TBL-01..04 |
| Mockup | 41_mockups/SCR-10.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Tab History | — | List segment |

| Action | Destination |
|---|---|
| Card | SCR-09 |
| Calendar segment | SCR-11 |

## 2. Layout
Header: segment, search · Filter: tag chips · Content: day-sectioned list with native ad after every 8th entry · Footer: tab bar.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR10-01 | Segment List \| Calendar | segmented 2 | — | List \| Calendar | List | — | tap → SCR-11 |
| ITEM-SCR10-02 | Search field | search box 48 dp | no | free text, matches body and tags, ≥ 2 chars | empty, hint "Search your pages" | SVC-06 search (local FTS) | yes |
| ITEM-SCR10-03 | Tag filter chips | chip row, scroll | no | top 10 tags by use + "All" | All | TBL-03/04 | yes |
| ITEM-SCR10-04 | Entry list | sectioned list by day | — | day header ("Thu, Dec 11"), cards as Today | newest first, 30 per page, lazy | REPO-ENTRY-R | tap → SCR-09 |
| ITEM-SCR10-05 | Native ad card | native card | — | 'Ad' label + AdChoices, after every 8th entry | hidden <8 entries | IF-ADMOB | — |
| ITEM-SCR10-06 | Empty / no results | text | — | "No pages yet" / "No pages match" | — | — | — |
| ITEM-SCR10-07 | Write first page button | button 48 dp | — | "Write your first page", only when there are no pages | hidden | — | EVT-SCR10-05 → SCR-06 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR10-01 | FN-09, FN-17 | Two ways to look back in one tab (P-017) | All users | Top of History | Segment keeps 4 tabs | Calendar needs a 5th tab | Segment use |
| ITEM-SCR10-02 | FN-09 | Find an old page fast | Users with many pages | Under segment | On-device full-text search; no network | Old pages lost in a long list | AC FN09-03 |
| ITEM-SCR10-03 | FN-09 | Group pages by topic | Users who tag | Under search | Chips: one tap, visible state | Tags have no use | Filter use |
| ITEM-SCR10-04 | FN-09 | Browse past pages | All users | Main | Same card as Today: learn once | No way back to old pages | AC FN09-01 |
| ITEM-SCR10-05 | BR-04 | Ad revenue at a scroll break (RULE-06) | Users without Remove ads, 13+ | In list | Clearly labelled card, different style from entries | No inventory on the most-scrolled screen | AC-AD01-01..03 |
| ITEM-SCR10-06 | FN-09 | Explain an empty list | All users | Main | Plain sentence + clear search link | Looks broken | AC FN09-03 |
| ITEM-SCR10-07 | FN-09 | Turn an empty History into the first entry | New users | Empty state | Primary button: the one useful action here | Dead end on first visit | AC FN09-03 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR10-01 | Type in search | SVC-06 | — | — |
| EVT-SCR10-02 | Tap tag chip | SVC-06 | — | — |
| EVT-SCR10-03 | Tap Calendar segment | — | — | 11 |
| EVT-SCR10-04 | Tap Clear search | — | — | — |
| EVT-SCR10-05 | Tap Write your first page | — | — | 06 |

## 5. States
| State | Display |
|---|---|
| Loading | skeleton ≤ 300 ms |
| Empty | ITEM-06 'No pages yet' |
| No results | ITEM-06 'No pages match' + Clear search |
| With data | lazy pages of 30 |
| Error | MSG-E-11 + Retry |

## 6. Input validation
Search: at least 2 characters before filtering.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| history.list | List | 10 | plain |
| history.calendar | Calendar | 10 | plain |
| history.search | Search your pages | 24 | plain |
| history.all | All | 6 | plain |
| history.empty | No pages yet | 20 | plain |
| history.noMatch | No pages match | 20 | plain |
| history.clearSearch | Clear search | 16 | plain |
| ad.label | Ad | 4 | plain |

## 8. What-ifs
Thousands of entries → paging + FTS index · Entry deleted on another screen → list refreshes · Search while typing → debounce 300 ms

## 9. UI non-functional
Scroll 60 fps with 2,000 entries; search ≤ 300 ms on 2,000 entries

## 10. Acceptance criteria
Applies: AC-FN09-01, AC-FN09-02, AC-FN09-03, AC-FN17-01, AC-FN17-02, AC-FN17-03, AD-01 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
AD-01 native: after every 8th entry, labelled Ad; none for holdout, Remove ads, under 13 (AC-AD01-01..03).

## 10b. Consent, age, permissions
Under 18 non-personalised; under 13 none.

## 10c. Offline, devices, localization
Fully offline; ad slot absent offline. ARB history.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-09} on first open per day

## 10e. Security
FTS index inside the encrypted DB; FLAG_SECURE while Lock is on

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
