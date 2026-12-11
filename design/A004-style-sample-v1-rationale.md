# A004 · Style sample v1 – element rationale (10W5H)

Purpose: apply the Owner's absolute rule (2026-12-11): every element on screen must have logic and meaning, checked with 10W5H.
Input: SK-001..022 (joryu/_db/skeleton.yaml), palette P-006, mockup `A004-style-sample-v1.png`.
Columns: W1 why it exists · W3 who needs it · W6 when it is used · W10 what happens without it / if it fails · H5 how we measure it works. Parent = skeleton statement it serves. Label: PROVISIONAL until J4.

## Shared elements (all 5 templates)
| ID | Element | W1 Why | W3 Who | W6 When | W10 Without it / failure | H5 Measure | Parent |
|---|---|---|---|---|---|---|---|
| E-01 | Toolbar: Photo/Scan | Second capture method: photo or scan of a handwritten page | Users who write on paper | While writing an entry | Paper writers can't bring pages in; camera denied → pick from gallery | % entries with a scan | SK-011 |
| E-02 | Toolbar: Voice | Third capture method, fastest when hands are busy | Commuters, after-meeting notes | Anytime | Mic denied → explain + hide recording, typing still works | % entries with voice | SK-011 |
| E-03 | Toolbar: Frame | Switch frame/layout of this page | Everyone, mainly Personal | Before or after writing | Without it the core "many frames" promise is invisible | Frame changes per user | SK-012, SK-014 |
| E-04 | Export page (Work) / Share page (Personal) | Produce an image of the page | Work: send to team; Personal: post to social | After finishing | Without it SK-013 fails; label differs because the intent differs | Exports per WAU | SK-013 |
| E-05 | Voice chip with duration | Shows a recording exists and how long before playing | Reader of own entry | Rereading | Without duration the user can't judge whether to play | Play rate | SK-011 |
| E-06 | Scanned paper page tile + "Scan" tag | Shows the original handwriting; tag says it is an image, not text | Paper writers | Rereading | OCR is release 2, so the tag prevents expecting searchable text | Scan count | SK-011, P-004 |
| E-07 | No ads on these screens | Editing must not be interrupted; avoids accidental clicks next to inputs | All | Writing | Ads here → lower D1 and invalid-click risk | D1, ad CTR anomalies | SK-008, GSS-10 |

## Work templates (W1 meeting note, W2 daily checklist)
| ID | Element | W1 Why | W6 When | W10 Without it | Parent |
|---|---|---|---|---|---|
| E-10 | Title + "Work" pill | Name of the page; pill confirms the mode so styles don't surprise | Always | User unsure which mode they are in | SK-014 |
| E-11 | Meta block Date / With / Project | Meeting notes are searched by date, people, project | Creating a meeting note | Notes can't be found later | SK-014 |
| E-12 | Notes bullets | Fast logical capture, space-efficient | During meeting | — (core) | SK-014 |
| E-13 | Action items with owner + due | Turns notes into follow-ups; owner is free text (no contacts permission) | End of meeting | Follow-ups lost; contacts would add privacy load | SK-014 |
| E-14 | "How did it go?" mood row | Keeps the mood core in Work mode; feeds the same stats | End of entry | Work entries missing from mood stats | SK-001 |
| E-15 | Progress bar + "4/7 done" (W2) | Instant sense of the day's progress | Through the day | Must count items to know | SK-014 |
| E-16 | Top 3 / Also split (W2) | Forces priority; space-efficient | Morning planning | Flat list hides priorities | SK-014 |
| E-17 | End of day line (W2) | Bridge to reflection = diary core | Evening | Work mode becomes a pure to-do app (store category risk) | SK-001 |

## Personal templates (P1 scrapbook, P2 night journal, P3 moodboard)
| ID | Element | W1 Why | W10 Without it | Parent |
|---|---|---|---|---|
| E-20 | Avatar top-right | Author identity on shared images; expresses personality | Exported pages feel anonymous | SK-016 |
| E-21 | Handwritten date (P1) | Diary feel; date is the primary key of an entry | Entry undated | SK-001 |
| E-22 | Taped photos, rotation (P1) | Shows "paste photos into frames" | Core photo-in-frame feature invisible | SK-012 |
| E-23 | Stickers "yay!", ★ (P1) | Example of user-added decoration (user content, not app chrome) | Personal mode loses customisation | SK-014 |
| E-24 | Lined area (P1) | Room to keep writing; ruling matches handwriting font | Page looks finished, discourages writing | SK-011 |
| E-25 | Mood chip "Happy" (P1) | Mood is the core data of every entry | Mood stats break | SK-001 |
| E-26 | Big serif headline "Today felt…" (P2) | One-sentence mood summary, readable at a glance | — | SK-001 |
| E-27 | Colour fan bar (P2) | Mood shown as slice of the logo fan: brand + mood in one element | Needs a fixed mood→colour scale (see F-02) | DEC-01, SK-001 |
| E-28 | Tags #walk #family (P2) | Find entries by theme | Search only by date | SK-001 |
| E-29 | Week tiles Mon–Fri (P3) | One-screen weekly review, each tile = one entry of any type | Weekly overview needs Stats tab | SK-012 |

## Findings to fix (self-review against the rule)
| No | Finding | Fix proposed |
|---|---|---|
| F-01 ✓v2 | Work mood labels (Drained/Okay/Productive/Great) and Personal moods are different scales → stats can't compare | One 5-level mood scale for both modes; only wording differs per mode |
| F-02 ✓v2 | Colour fan (E-27) needs a defined meaning per colour | Fix mood→colour map (5 levels) in palette v1; never colour alone (add label, colour-blind safe) |
| F-03 ✓v2 | Tags exist only in P2 | Tags available in every template |
| F-04 ✓v2 | P3 "Paper page" tile shows no day | Every tile carries its day |
| F-05 | Toolbar icons are wireframe shapes | Replace with GSS Glyphs (UI-1.1) at P4 |
| F-06 ✓v1 | v0 had 3 unlabeled toolbar squares (meaningless placeholders) | Fixed in v1: Photo/Scan, Voice, Frame |

## v2 mood scale (fixes F-01, F-02)
| Level | Personal word | Work word | Colour | Why this colour |
|---|---|---|---|---|
| 1 | Rough | Drained | violet #8944F8 | Cool end of the logo fan = low energy |
| 2 | Low | Stuck | blue #2D7AF9 | Cool |
| 3 | Okay | Steady | mint #5AF2D2 | Neutral, fresh |
| 4 | Good | Productive | yellow #F8C126 | Warm |
| 5 | Great | Great | orange #F08C29 | Warmest end |
Colour is never shown alone: always with the word (colour-blind safe, NFR-ENV-02). Pink/magenta stay free for user decoration.
