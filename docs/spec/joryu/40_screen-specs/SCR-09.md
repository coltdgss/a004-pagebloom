# Screen Specification SCR-09 Page view and export

| Item | Content |
|---|---|
| Version / date | 0.5 / 2026-12-12 (CR-020, T-034) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | FN-07 read a saved page and export it as an image (Owner scope) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01 · FN-07, FN-01 · UC-06, UC-07 · SVC-05, SVC-02, SVC-10 · TBL-01, TBL-02 |
| Mockup | 41_mockups/SCR-09.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Today card / History item / Calendar day | entry id | read mode |

| Action | Destination |
|---|---|
| Share | share preview (CR-014) → Confirm → system share sheet |
| Edit | SCR-06 |
| Delete | Trash + back |
| Back | origin |

## 2. Layout
Top: back · Content: page render · Bottom bar: Share, Edit, Delete. Interstitial (AD-03) only after a successful share.

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR09-01 | Back | icon button | — | back glyph | — | — | → previous |
| ITEM-SCR09-06 | Mood chip + date | chip + heading | — | mood word + colour; date in page style | — | TBL-01 | no |
| ITEM-SCR09-02 | Page render | read-only page | — | exact page render | — | TBL-01/02 | no |
| ITEM-SCR09-03 | Share button | button | — | "Share" with share glyph | — | — | → EVT-SCR09-01 |
| ITEM-SCR09-04 | Edit button | button | — | "Edit" | — | — | → SCR-06 |
| ITEM-SCR09-05 | Delete button | icon button | — | trash glyph, label "Move to Trash" for TalkBack | — | — | → EVT-SCR09-02 |
| ITEM-SCR09-07 | Small app mark switch | switch row 48 dp, in the share preview (CR-014) | — | "Add small app mark" | off; remembers last choice (TBL-07 export.app_mark) | TBL-07 | yes |
| ITEM-SCR09-08 | Share preview crop frame | draggable frame, 48 dp corner handle in Free | — | dims what is left out | whole page | — | yes |
| ITEM-SCR09-09 | Crop shape chips | 4 chips 48 dp | — | "Whole page", "Square", "Story" (9:16), "Free" | Whole page | — | yes |
| ITEM-SCR09-10 | Confirm button | filled button 52 dp | — | "Confirm"; progress while building | — | — | → share sheet |
| ITEM-SCR09-11 | Move to branch button | icon button 48 dp (CR-020) | — | branch glyph, tooltip "Move to branch" | — | TBL-01 branch_id, TBL-09 | → EVT-SCR09-05 |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR09-01 | FN-09 | Return to list/calendar | All users | Top left | System back + visible button | Gesture-nav users may not find the way back | — |
| ITEM-SCR09-06 | FN-01 | Show when and how the day felt | All users | Top of page | Same chip as Today for recognition | Page lacks context | — |
| ITEM-SCR09-02 | FN-07 | Read the page as saved | All users | Main | Same renderer as editor and export | No reading view | AC FN07-01 |
| ITEM-SCR09-03 | FN-07 | Export page as image (Owner scope) | All users | Bottom bar left | Primary action of this screen | Export unreachable | Exports per WAU |
| ITEM-SCR09-04 | FN-01 | Fix the page | All users | Bottom bar centre | Secondary action | Read-only pages | — |
| ITEM-SCR09-05 | FN-01 | Remove a page (to Trash 30 days) | All users | Bottom bar right | Icon only + confirm: rare action | Can't remove pages | AC TR-01 |
| ITEM-SCR09-07 | FN-07 | Opt-in credit on a shared image (BRM-03) | Users who share | Above bottom bar | Opt-in, default off: content is the user's | Forced mark or no option | AC FN07-04 |
| ITEM-SCR09-11 | FN-27 | Sort the page while reading it | Users who sort pages | Bottom bar, before Trash | Same glyph and sheet as the tree rows | Must go back to History to sort | AC FN27-02 |

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR09-01 | Tap Share | SVC-05 | MSG-E-05 | share sheet |
| EVT-SCR09-02 | Tap Delete + confirm | SVC-02 | MSG-W-03 | prev |
| EVT-SCR09-03 | Tap Edit | — | — | 06 |
| EVT-SCR09-04 | Share target chosen | SVC-10 | — | AD-03 check |
| EVT-SCR09-05 | Tap Move to branch | SVC-15 | — | branch sheet (branches, No branch, New branch) |

## 5. States
| State | Display |
|---|---|
| Loading | render ≤ 500 ms |
| Exporting | progress on Share ≤ 2 s |
| Export error | MSG-E-05 |
| Deleted elsewhere | MSG-E-14 and back |

## 6. Input validation
None.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| page.share | Share | 10 | plain |
| page.edit | Edit | 10 | plain |
| page.moveToTrash | Move to Trash | 20 | plain |
| dialog.cancel | Cancel | 10 | plain |
| page.appMark | Add small app mark | 24 | plain |
| page.voiceNote | voice {duration} | 14 | plain |
| share.title / share.whole / share.square / share.story / share.free / share.hint / share.confirm / share.resize | Share page / Whole page / Square / Story / Free / Drag the frame to choose what to share. / Confirm / Resize the frame | 12–48 | plain |

## 8. What-ifs
Double tap Share → one export · Share sheet dismissed without a target → no interstitial · Very long page → one tall image up to 1080×4000 px, longer pages split (Q-P4-03)

## 9. UI non-functional
PNG 1080 px wide; export ≤ 2 s on low-end (NFR-PER). RULE-12: mark only when the switch is on (app glyph + "Pagebloom", bottom right, 3% of the short side, 16–48 px, 70% opacity, white or black by corner brightness 150/255); metadata = Software and CreatorTool only when Image details is on (SCR-13); GPS stripped; never diary text · Work pages export without avatar (AC FN08-03)

## 10. Acceptance criteria
Applies: AC-FN07-01, AC-FN07-02, AC-FN07-03, AC-FN01-01, AC-FN01-02, AC-FN01-03, AC-TR-01, AC-TR-02, AC-TR-03, AD-03 (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
AD-03 A004_interstitial_export after EVT-SCR09-04. Check order: holdout → Remove ads → under 13 → mood of the SHARED page is 1-2 → 5-min cap → 3/day cap → online → ad loaded. Any no = no ad, no delay.

## 10b. Consent, age, permissions
Under 18 NPA; under 13: no interstitial (P-022).

## 10c. Offline, devices, localization
Export offline; interstitial skipped offline. ARB page.*

## 10d. Measurement (GIC)
gss_feature_use{fn_id: FN-07}; ad events by gss_core

## 10e. Security
Temp PNG deleted after share (SVC-05); FLAG_SECURE while Lock is on (P-020, all screens)

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|
| Q-P4-03 | Long pages: export as 2 images or one tall image? | One tall image up to 1080×4000 px, then split |

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W0 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
| 0.3 | 2026-12-12 | CR-012: small app mark switch, RULE-12 metadata, AC FN07-04/05 |
| 0.4 | 2026-12-12 | CR-014: share preview with crop frame, shape chips, Confirm; image built in memory (T-014) |
| 0.5 | 2026-12-12 | CR-020: Move to branch button, EVT-SCR09-05 (T-034) |
