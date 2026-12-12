# Screen Specification SCR-10 History

| Item | Content |
|---|---|
| Version / date | 0.3 / 2026-12-12 (CR-020 Tree view, T-034) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-09 look back over past pages (BR-01); FN-27 sort them on a line tree (CR-020) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01, BR-03 · FN-09, FN-17, FN-27 · UC-06 · SVC-06, SVC-10, SVC-15 · TBL-01..04, TBL-09 |
| Mockup | 41_mockups/SCR-10.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Tab History | — | Last view (List or Tree, setting history.view) |

| Action | Destination |
|---|---|
| Card | SCR-09 |
| Calendar segment | SCR-11 (its Tree segment comes back here on Tree) |
| Tree segment | Tree view on this screen |
| Page row (Tree) / Move to branch | SCR-09 / branch sheet |

## 2. Layout
Header: segment, search · Filter: tag chips · Content: day-sectioned list with native ad after every 8th entry · Footer: tab bar.

Tree view (CR-020): Header: segment · Bar: New branch + drag hint · Content: vertical line tree. Without branches the roots are Year > Month > Day > pages. With branches the roots are the branches in their order (sub-branches one column in), each with Month-year > Day > pages, then No branch. Newest first; the newest 3 months start open. Search, tag chips and the ad slot are not shown in Tree.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR10-01 | Segment List \| Calendar \| Tree | segmented 3 | — | List \| Calendar \| Tree | last view | setting history.view | tap → SCR-11 / Tree |
| ITEM-SCR10-02 | Search field | search box 48 dp | no | free text, matches body and tags, ≥ 2 chars | empty, hint "Search your pages" | SVC-06 search (local FTS) | yes |
| ITEM-SCR10-03 | Tag filter chips | chip row, scroll | no | top 10 tags by use + "All" | All | TBL-03/04 | yes |
| ITEM-SCR10-04 | Entry list | sectioned list by day | — | day header ("Thu, Dec 11"), cards as Today | newest first, 30 per page, lazy | REPO-ENTRY-R | tap → SCR-09 |
| ITEM-SCR10-05 | Native ad card | native card | — | 'Ad' label + AdChoices, after every 8th entry | hidden <8 entries | IF-ADMOB | — |
| ITEM-SCR10-06 | Empty / no results | text | — | "No pages yet" / "No pages match" | — | — | — |
| ITEM-SCR10-07 | Write first page button | button 48 dp | — | "Write your first page", only when there are no pages | hidden | — | EVT-SCR10-05 → SCR-06 |
| ITEM-SCR10-08 | Tree segment | segment 48 dp | — | "Tree" | — | setting history.view | EVT-SCR10-06 |
| ITEM-SCR10-09 | New branch button | tonal button 48 dp | — | "New branch" | — | — | EVT-SCR10-07 |
| ITEM-SCR10-10 | Drag hint | text | — | "Hold a page and drag it onto a branch", only when a branch exists | hidden | — | — |
| ITEM-SCR10-11 | Branch node | tree row 48 dp | — | colour dot + name + "{n} pages" + chevron | open | TBL-09, count of TBL-01 | tap collapses; drop target (EVT-SCR10-09) |
| ITEM-SCR10-12 | No branch node | tree row 48 dp | — | hollow dot + "No branch" + count, only when a branch exists | open | TBL-01 branch_id NULL | tap collapses; drop target |
| ITEM-SCR10-13 | Date nodes | tree rows | — | "2026" / "December" (inside branches "December 2026") / "Sat, Dec 12" | newest 3 months open | TBL-01 local_date | tap year or month collapses |
| ITEM-SCR10-14 | Page row | row 48 dp | — | mood bar, first line or "Untitled page", time | — | TBL-01 | tap → SCR-09; long press drags |
| ITEM-SCR10-15 | Move to branch button | icon 48 dp | — | branch glyph, tooltip "Move to branch" | — | — | EVT-SCR10-10 |
| ITEM-SCR10-16 | Branch options | icon 48 dp + popup | — | Edit branch, Move up, Move down, Delete branch | — | TBL-09 | EVT-SCR10-08 |
| ITEM-SCR10-17 | Branch dialog | dialog | name yes | name 1–40 chars, 7 page colours, Inside (top-level branches only) | next colour in turn, Top level | TBL-09 | EVT-SCR10-07 |
| ITEM-SCR10-18 | Delete branch confirm | dialog | — | "Delete {name}?" + "Its pages stay. They move to No branch." | — | — | EVT-SCR10-08 |
| ITEM-SCR10-19 | Undo bar | snack bar 5 s + Undo | — | "Moved to {name}" / "Moved to No branch" / "Branch deleted. Pages kept." / "Order changed" | — | TBL-01.branch_id, TBL-09 | Undo reverses the move, order or delete (CR-021, proposed) |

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
| ITEM-SCR10-08 | FN-27 | Third view for sorting (CR-020) | Users who sort pages | Top | Same segment; last view remembered | Tree not findable | AC FN27-01 |
| ITEM-SCR10-09 | FN-27 | Make the first branch here | Users who sort pages | Top of tree | Tonal: writing stays primary | No way to start | AC FN27-02 |
| ITEM-SCR10-10 | FN-27 | Teach the drag gesture | Users with branches | Top of tree | One line; move button is the visible alternative | Drag never found | AC FN27-02 |
| ITEM-SCR10-11 | FN-27 | Show user grouping on the line | Users with branches | Roots | Colour dot with ring (contrast) + count | Branch pages lost among dates | AC FN27-02 |
| ITEM-SCR10-12 | FN-27 | Keep unsorted pages reachable | Users with branches | Last root | Hollow dot: not a user branch | Pages vanish after delete | AC FN27-03 |
| ITEM-SCR10-13 | FN-27 | Keep each branch chronological | All tree users | Under roots | Newest first, old months closed; year folds into month inside branches to save a column | Endless list; text cut on 360 dp | AC FN27-01 |
| ITEM-SCR10-14 | FN-27 | Open or drag a page | All tree users | Under its day | Compact 48 dp row with mood colour (RULE-01) | Tree with no way into pages | AC FN27-01 |
| ITEM-SCR10-15 | FN-27 | Move without drag (TalkBack, one hand) | All tree users | Each page row | Icon with tooltip | Drag is the only way | AC FN27-02 |
| ITEM-SCR10-16 | FN-27 | Rename, recolour, reorder, delete | Users with branches | Each branch row | Popup keeps rare actions aside | Mistakes cannot be fixed | AC FN27-02, FN27-03 |
| ITEM-SCR10-17 | FN-27 | Name, colour and parent in one step | Users who sort pages | Over tree | Inside offers only top-level branches: two levels | Deep nesting overflows 360 dp | AC FN27-02 |
| ITEM-SCR10-18 | FN-27 | Say pages are never deleted with a branch | Users with branches | Before delete | Plain dialog, Delete not red: nothing is lost | Fear or loss of pages | AC FN27-03 |
| ITEM-SCR10-19 | FN-27 | Every tree change says what happened and can be undone | Users sorting pages | Screen bottom, 5 s | Undo instead of a confirm per drag | Wrong drop moves a page silently | Undo taps |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR10-01 | Type in search | SVC-06 | — | — |
| EVT-SCR10-02 | Tap tag chip | SVC-06 | — | — |
| EVT-SCR10-03 | Tap Calendar segment | — | — | 11 |
| EVT-SCR10-04 | Tap Clear search | — | — | — |
| EVT-SCR10-05 | Tap Write your first page | — | — | 06 |
| EVT-SCR10-06 | Tap Tree segment | SVC-15 | — | Tree view; saves history.view |
| EVT-SCR10-07 | Save in branch dialog | SVC-15 | field error "Give the branch a name" | tree refresh |
| EVT-SCR10-08 | Branch option picked | SVC-15 | delete confirm | dialog / tree refresh |
| EVT-SCR10-09 | Drop a page on a branch or No branch | SVC-15 | — | tree refresh |
| EVT-SCR10-10 | Tap page row move button | SVC-15 | — | branch sheet (branches, No branch, New branch) |

## 5. States
| State | Display |
|---|---|
| Loading | skeleton ≤ 300 ms |
| Empty | ITEM-06 'No pages yet' |
| No results | ITEM-06 'No pages match' + Clear search |
| With data | lazy pages of 30 |
| Error | MSG-E-11 + Retry |

## 6. Input validation
Search: at least 2 characters before filtering. Branch name: 1–40 characters after trimming; a sub-branch cannot have sub-branches, and a branch with sub-branches cannot move inside another.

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
| history.tree | Tree | 10 | plain |
| tree.* | New branch, Edit branch, No branch, Branch name, Give the branch a name, Colour, Inside, Top level, Save, Branch options, Page options, Move up, Move down, Delete branch, Delete {name}?, Its pages stay. They move to No branch., Delete, Move to branch, {n} pages, Hold a page and drag it onto a branch, Expand, Collapse, Untitled page | see ARB | plain |

## 8. What-ifs
Thousands of entries → paging + FTS index · Entry deleted on another screen → list refreshes · Search while typing → debounce 300 ms · Tree: branch deleted → its pages and sub-branch pages go to No branch, none deleted · Page moved to Trash → leaves the tree · Restore of an older .pbk without branches → every page under No branch · Drop on the branch the page is already in → ignored

## 9. UI non-functional
Scroll 60 fps with 2,000 entries; search ≤ 300 ms on 2,000 entries; Tree rows built lazily (one sliver list), old months closed; fits 360 dp at 200% text

## 10. Acceptance criteria
Applies: AC-FN09-01, AC-FN09-02, AC-FN09-03, AC-FN17-01, AC-FN17-02, AC-FN17-03, AC-FN27-01..04, AD-01 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
AD-01 native: after every 8th entry, labelled Ad; none for holdout, Remove ads, under 13 (AC-AD01-01..03). No ad in the Tree view (a tree row is not a scroll break).

## 10b. Consent, age, permissions
Under 18 non-personalised; under 13 none.

## 10c. Offline, devices, localization
Fully offline; ad slot absent offline. ARB history.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-09} on first open per day; gss_feature_use{fn_id: FN-27} on first Tree view per day (no branch names, RULE-07)

## 10e. Security
FTS index inside the encrypted DB; FLAG_SECURE while Lock is on; branch names stay in TBL-09 (encrypted) and the .pbk backup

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
| 0.3 | 2026-12-12 | CR-020: Tree view, branches, ITEM-08..18, EVT-06..10 (T-034) |
| 0.4 | 2026-12-12 | CR-021 (proposed): ITEM-SCR10-19 Undo bar after move, reorder and delete |
