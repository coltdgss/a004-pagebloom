# Screen Specification SCR-06 Editor

| Item | Content |
|---|---|
| Version / date | 0.7 / 2026-12-13 (CR-023, Android check) |
| Input documents | 21_use-cases, 30_screens-transitions, 31_events, 37_messages, style sample v2 |
| Purpose | Core action: create or edit one page (FN-01..06, BR-03) |
| Actors / permissions | User (single actor); Lock applies (SCR-01) |
| Traceability | BR-01, BR-03 · FN-01..06 · UC-02..05 · SVC-02, SVC-03, SVC-04 · TBL-01..05, FILE-01 |
| Mockup | 41_mockups/SCR-06.html |

## 1. Entry / exit
| From | Parameters | Result |
|---|---|---|
| Today + | mode | new entry |
| Calendar day | date | new entry on that date |
| Page view Edit | entry id | edit |

| Action | Destination |
|---|---|
| Save | SCR-05 (or back to origin) |
| Close | previous (confirm if dirty) |
| Layout | SCR-07 sheet |
| Voice | SCR-08 panel |

## 2. Layout
Top bar: Close, date/time, Save · Mood row · Canvas (layout/frame with text, slots, chips) · Toolbar above keyboard. No ads (RULE-04).

## 3. Item definitions
| ID | Name | Control | Required | Format | Default | Data source | Editable |
|---|---|---|---|---|---|---|---|
| ITEM-SCR06-01 | Close | icon button 48 dp, label "Close" | — | X glyph | — | — | → EVT-SCR06-07 |
| ITEM-SCR06-02 | Date/time | text button | yes | "Thu, Dec 11 · 9:41 PM" local | now | TBL-01.created_at | yes (tap → date picker, past only) |
| ITEM-SCR06-03 | Save | text button 48 dp | — | "Save"; looks disabled until mood picked, tap then shows MSG-V-01 | disabled | — | — |
| ITEM-SCR06-04 | Mood row | 5 chips | yes | Work: Drained/Stuck/Steady/Productive/Great; Personal: Rough/Low/Okay/Good/Great | none | TBL-01.mood (CODE-MOOD) | yes |
| ITEM-SCR06-05 | Page canvas | rich page | no | layout/frame render with text, photos, scans, voice chips, stickers | template by mode | TBL-01, TBL-02 | yes |
| ITEM-SCR06-06 | Text field | multiline text | no | max 10,000 chars; #tags parsed | empty, placeholder "What happened today?" | TBL-01.body, TBL-03 | yes |
| ITEM-SCR06-07 | Tag chips | chips | no | from #words, max 10 per page | — | TBL-03/04 | remove by tap ✕ |
| ITEM-SCR06-08 | Toolbar | up to 5 slots 56 dp + label; more tools → 4 + More (CR-024) | — | Voice / Photo / Pen / Layout (Work) or Frames (Personal) / Stickers / Add block / Scan; at 200% font the bar grows to 2 lines, labels never hidden | — | — | — |
| ITEM-SCR06-09 | Photo slot | image slot | no | max 6 per page, ≤300 KB each; one collage shaped by the count (CR-024) | Add photo under the collage while fewer than 6 | TBL-02 | yes (tap or long-press: replace/remove) |
| ITEM-SCR06-11 | Draft banner | snackbar | — | "Draft restored" + Undo | after process death | autosave | Undo discards draft |
| ITEM-SCR06-12 | Character counter | text | — | "9,612 / 10,000" from 9,500 chars | hidden | — | no |
| ITEM-SCR06-10 | Voice chip | chip 48 dp, label "Voice note, 32 seconds, play" | no | play icon + "0:32" | — | TBL-02 voice | remove via long-press |
| ITEM-SCR06-13 | Add block tool | toolbar button 56 dp + bottom sheet | no | "Add block" -> Text, Quote, Checklist, Divider | always on the toolbar | entry.blocks_json | adds a block at the end (CR-016) |
| ITEM-SCR06-14 | Block handle and menu | long-press drag + 48 dp menu (Move up, Move down, Remove) | no | chevron right of each block | hidden with one block | blocks_json order | lead text block cannot be removed (CR-016) |
| ITEM-SCR06-15 | Sticker layer | free layer; drag, pinch, twist (15° snap), long-press removes | no | x in page widths, y from the page top in page widths; scrolls with the page (CR-022) | empty | entry.sticker_json | placed from the Stickers tool (CR-016, T-032) |
| ITEM-SCR06-16 | Stickers tool | toolbar button; opens the sticker picker (packs, lock badges, "n of N collected") | no | sheet | free starter stickers usable | settings key stickers.wallet | locked sticker opens the unlock sheet: Watch a short video (13+, ads allowed, 3 a day) or Get the whole pack (store price); after a purchase one gift choice of up to 3, then one upgrade offer (CR-017, CR-018, RULE-15) |
| ITEM-SCR06-17 | Unsaved dot | 8 dp badge on Save; screen reader value "Unsaved changes" | no | dot | hidden | editor state | shown while the page has changes not saved (CR-021, proposed) |
| ITEM-SCR06-18 | Focus mode button | icon button 48 dp in the top bar, tooltip "Focus mode" / "Show tools" | no | four corners out / in | off | editor state | hides mood row, tools and counter; system bars immersive; Close and Save stay (CR-023) |
| ITEM-SCR06-19 | Mood chip | one chip: colour dot + mood word + chevron, hint "Change mood" | no | picked mood | — | entry.mood | replaces the five mood chips once a mood is picked; tap reopens them (CR-023) |
| ITEM-SCR06-20 | Pen bar | colours, widths, Delete, zoom chip; tools Pen, Highlighter, Eraser, Select, Done | no | tools | Pen | editor state | replaces the tools in pen mode; Undo/Redo in the top bar (CR-023 B) |
| ITEM-SCR06-21 | Page pen layer | draw, erase, lasso on the whole page; 2 fingers pan and zoom 1x..3x | no | strokes in page widths | empty | entry.blocks_json key p | drawn in Page view and export too (CR-023 B) |
| ITEM-SCR06-42 | Pen colours and shape snap | colour button → grid of 16 named colours (pen and highlighter each keep theirs); hold still 0.5 s at the end of a line → line, arrow, curve, circle, oval, square, rectangle, rounded box, triangle, star, heart or tick | — | pen.colour, ink.pen.*, pen.shape.* | ink / yellow | page pen strokes | yes |

## 3a. Element rationale (§0.0)
| Element | Parent | W1 Purpose | W3 User | W6 Moment | W8 Why this form | W10 Without it | H5 Measure |
|---|---|---|---|---|---|---|---|
| ITEM-SCR06-01 | FN-01 | Leave the editor | All users | Top left | Standard close glyph | User trapped in editor | — |
| ITEM-SCR06-02 | FN-01 | Back-fill a missed day | All users | Top bar | Tap-to-edit keeps the bar clean | Can't write for yesterday (Calendar day) | AC FN17-02 |
| ITEM-SCR06-03 | FN-01 | Commit the page | All users | Top right | Text button: explicit, always same place | No explicit commit; users unsure | AC FN01-01/02 |
| ITEM-SCR06-04 | FN-01 | One-tap capture of the day (RULE-01) | All users | First row under bar | Colour + word chips, 48 dp targets | Mood stats/calendar impossible | AC FN01-01/02, FN06-03 |
| ITEM-SCR06-05 | FN-05, FN-06 | The page itself in the chosen layout | All users | Main area | Live layout render: what you see is what you export | No WYSIWYG, export surprises | AC FN05-01, FN07-01 |
| ITEM-SCR06-06 | FN-01 | Write freely | All users | In canvas | Plain text, tags inline: no extra field | Text capture missing | AC FN01-01 |
| ITEM-SCR06-07 | FN-01 | Show tags that were understood | All users | Under text | Inline parse instead of separate tag dialog | Users can't see/remove tags | AC FN09-03 |
| ITEM-SCR06-08 | FN-02..06 | Reach capture tools with one thumb | All users | Bottom, above keyboard | 4 labelled buttons; no overflow menu | Capture tools hidden | Use per tool |
| ITEM-SCR06-09 | FN-04 | Put photos into frame slots | All users | In canvas | Slot shows target shape of the frame | Photos float without layout | AC FN04-01..03 |
| ITEM-SCR06-11 | FN-01 | Show that unsaved work came back | Users after a crash/kill | Top of canvas, 4 s | Snackbar: informs without blocking | User unsure which version they see | Draft restore count |
| ITEM-SCR06-12 | FN-01 | Warn before the page limit | Long writers | Under text | Appears late, no clutter for most users | Text silently cut at limit | — |
| ITEM-SCR06-10 | FN-02 | Play back a voice note on the page | Users with voice notes | In canvas | Compact chip keeps text visible | Voice note not findable | AC FN02-01 |
| ITEM-SCR06-13 | FN-01 | Build a page from parts | Every writer | Toolbar, first tool | Short list, no icons to learn | Too many blocks | AC FN01-04 |
| ITEM-SCR06-14 | FN-01 | Free arrangement | All users incl. screen reader | Right edge of each block | Menu is the accessible twin of drag | Accidental drag, removing main text | AC FN01-04 |
| ITEM-SCR06-15 | FN-01 | Stickers anywhere | Personal mode decorators | Over the page, scrolls with it | Stays on its spot; same look on every phone | Sticker covers text | T-032 |
| ITEM-SCR06-16 | FN-25 | Decorate pages; earn from packs | All modes; under 13 sees owned only | Editor toolbar | Own art drawn in code, shared library | Store or ads offline: message, no dead buttons | T-032 |
| ITEM-SCR06-17 | FN-01 | Show that changes are not kept until Save | Everyone writing | Corner of Save | Dot, not a dialog | User leaves believing it was saved | Save after edits |

## 3b. Focus editor behaviour (CR-023)
- No boxes: text, quote and list blocks sit on the page; a quote keeps a 3 dp accent line. A lone text block fills the page (8 lines); with more blocks it keeps only its lines.
- A block's menu (ITEM-SCR06-14) shows only on the block the user last touched or typed in; with a screen reader or switch access every menu shows.
- Mood row and tools fold away (180 ms) when the user scrolls the page down past 24 dp; scroll up, the top of the page, or a tap on the empty page brings them back. Scrolls made by the app (following the cursor) never hide them. Tools also step aside while the keyboard is up.
- The mood row never folds while no mood is picked. Save, Close and the Focus button never hide.
- Lines stop at 680 dp on wide screens, centred; phones keep 20 dp side margins.
- Folded bars are excluded from screen reader focus.
- Pen mode (phase B): the Pen tool opens it; one finger or stylus uses the chosen tool, two fingers pan and pinch zoom (1x..3x), never draw; after a stylus fingers stop drawing; Back and Done leave pen mode (the drawing is kept until Save or Close). The layer stays visible, not touchable, outside pen mode.

## 4. Events
| EVT | Trigger | Service | Message | Next |
|---|---|---|---|---|
| EVT-SCR06-01 | Tap 1 of 5 moods | — | — | — |
| EVT-SCR06-02 | Tap Save | SVC-02 | MSG-V-01 | 05 |
| EVT-SCR06-08 | Save succeeded | SVC-06 | — | 21 |
| EVT-SCR06-03 | Tap Voice | SVC-03 | MSG-I-02 | 08 |
| EVT-SCR06-04 | Tap Photo | SVC-03 | MSG-E-03 | — |
| EVT-SCR06-05 | Tap Scan | SVC-03 | MSG-E-04 | — |
| EVT-SCR06-06 | Tap Layout | — | — | 07 |
| EVT-SCR06-07 | Back with unsaved changes | SVC-02 | MSG-W-02 | prev |
| EVT-SCR06-09 | Tap date | — | — | date picker |
| EVT-SCR06-10 | Tap ✕ on chip | — | — | — |
| EVT-SCR06-11 | Long-press slot | SVC-03 | — | — |
| EVT-SCR06-12 | Tap voice chip | — | — | — |

## 5. States
| State | Display |
|---|---|
| New | template default, Save disabled |
| Draft restored | banner 'Draft restored' after crash/kill |
| Editing existing | Save enabled when changed |
| Saving | Save shows progress ≤ 1 s |
| Error | MSG-E-12, draft kept |

## 6. Input validation
Single: mood required (MSG-V-01); text ≤ 10,000 chars (counter at 9,500); photos ≤ 6 (MSG-E-03); voice ≤ 3:00 (MSG-I-01). Cross: none.

## 7. User copy (ARB)
| Key | Text | Max | Tone |
|---|---|---|---|
| editor.save | Save | 10 | plain |
| editor.placeholder | What happened today? | 40 | inviting |
| editor.voice | Voice | 8 | plain |
| editor.photo | Photo | 8 | plain |
| editor.scan | Scan | 8 | plain |
| editor.layout | Layout | 8 | plain |
| editor.frames | Frames | 8 | plain |
| editor.close | Close | 10 | plain |
| editor.charCount | {count} / 10,000 | 16 | neutral |
| editor.undo | Undo | 8 | plain |
| dialog.discardNew | Discard | 10 | plain |
| dialog.discardEdit | Discard changes? | 24 | neutral |
| dialog.keepEditing | Keep editing | 14 | plain |
| msg.tagLimit | Up to 10 tags per page. | 32 | plain |
| layout.meeting.attendees | Attendees | 16 | plain |
| layout.meeting.notes | Notes | 16 | plain |
| layout.meeting.actions | Actions | 16 | plain |
| editor.addPhoto | Add photo | 14 | plain |
| editor.draftRestored | Draft restored | 24 | neutral |

## 8. What-ifs
11th #tag → not added, MSG tagLimit · Double tap Save → one save (button disabled while saving) · Back/Close with changes → MSG-W-02 · App killed → draft autosave every 2 s restored · Date edited to future → blocked by picker · Photo import fails → slot stays empty + MSG-E-13

## 9. UI non-functional
Keystroke latency < 16 ms; save ≤ 1 s (AC FN01-01) · font 200%: toolbar grows to 2 lines, no text cut (AC FN05-03) · keyboard does not cover toolbar (insets) · all targets ≥ 48 dp

## 10. Acceptance criteria
Applies: — (texts in 25_acceptance-criteria / registry). Test viewpoints per AC: display, input, events, permissions, exceptions, non-functional.

## 10a. Ads
None (RULE-04).

## 10b. Consent, age, permissions
Mic asked on first Voice (RULE-09, MSG-I-02). No camera/storage permissions (CR-003; Photo Picker).

## 10c. Offline, devices, localization
Fully offline; scanner needs Play services module (MSG-E-04 fallback). ARB editor.*

## 10d. Measurement (GIC)
gss_core_action{action: entry_saved} on save; gss_feature_use FN-02/03/04/05/06 on first use per session

## 10e. Security
Text never logged; clipboard copy only by user action; media encrypted to FILE-01; FLAG_SECURE while Lock is on (P-020, all screens)

## 10f. Mascot & motion
None

## 11. Open questions
| Q | Question | Default in use |
|---|---|---|
| Q-P4-01 | Keep 10,000-char limit per page? | Yes (backup file size, render speed) |

## Revision history
| Version | Date | Content |
|---|---|---|
| 0.1 | 2026-12-11 | First draft, wave W0 |
| 0.2 | 2026-12-11 | Review fixes (RV-010) |
| 0.3 | 2026-12-12 | CR-019: Handwriting block in the Add block sheet (finger or stylus, vector ink in blocks_json, Undo, Clear with confirm, 4 pens, 3 widths, palm rejection after a stylus); text fields keep system stylus handwriting (T-033) |
| 0.4 | 2026-12-12 | CR-022: sticker layer scrolls with the page (y in page widths); CR-021 (proposed): ITEM-SCR06-17 unsaved dot on Save |
| 0.5 | 2026-12-13 | CR-023 phase A: no block boxes, mood chip (ITEM-SCR06-19), tools fold on scroll, Focus mode (ITEM-SCR06-18), 680 dp lines |
| 0.6 | 2026-12-13 | CR-023 phase B: Pen tool, pen bar (ITEM-SCR06-20), page pen layer (ITEM-SCR06-21) stored in blocks_json |
| 0.7 | 2026-12-13 | Android check fixes: tools also fold on a scroll that starts at the top (every user drag update is read); Notebook frame rules start at the text top with the text line height equal to the rule gap (Editor and Page view) |
| 0.8 | 2026-12-22 | CR-050: 16 pen colours and draw-and-hold shapes (ITEM-SCR06-42) |
