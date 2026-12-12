# 54 · Decision log

- Input documents: `_db/decisions.yaml` (generated view)
- Revision: v1.0 2026-12-12 (P5 draft)
- IDs omit the `A004-` prefix inside this app's documents.

| ID | Status | Topic | Decision | Decided |
|---|---|---|---|---|
| P-001 | proposed | Granularity for local app | BFF N/A; SVC per use case; REPO per aggregate read/write split; IF per SDK call type | — |
| P-002 | proposed | Mood data classification | Treat mood/diary as sensitive: encrypt at rest, never leaves device, excluded from analytics/crash logs | — |
| P-003 | proposed | Frame types per mode | Work 6 layouts (daily log, meeting note, checklist, weekly plan, project log, blank grid); Personal 10 frame families at launch with free colors/stickers; more packs later (rewarded unlock candidate) | — |
| P-004 | proposed | MVP split | MVP: text, voice note, paper-page photo, small photos, frames, export page image, profile+avatar. Release 2: on-device handwriting OCR to text, voice transcription, extra frame packs | — |
| P-005 | proposed | Logo | 10 symbol-only icon concepts made with Canva AI (2026-12-11), files in /mnt/project-files/A004-journal/logo-options/; trademark search required before adoption | — |
| A004-DEC-01 | decided | Logo | Logo concept 10 (open book fanning into color swatches) — trademark search before final | Owner |
| P-006 | proposed | Brand palette v0 from logo 10 | Base navy #0A1C2A, paper #EFFCED/white; accents violet #8944F8, blue #2D7AF9, mint #5AF2D2, yellow #F8C126, orange #F08C29, pink #F0517E, magenta #CF217A. Work mode: navy + blue + 1 accent; Personal mode: full swatch fan | — |
| P-007 | proposed | Order of work | 1) palette+fonts from logo 10; 2) style sample: 2 Work layouts + 3 Personal frame families for Owner review; 3) resume P1 L4-L9; full template set in P4 | — |
| P-008 | proposed | Trade name (slug follows name) |  | — |
| P-009 | proposed | Style sample v0 | W1 meeting note, W2 daily checklist, P1 scrapbook, P2 night journal, P3 moodboard grid; file design/A004-style-sample-v0.png | — |
| A004-DEC-02 | decided | Trade name | Pagebloom; slug pagebloom; package com.gsslabs.pagebloom | Owner |
| P-010 | proposed | Calendar | FN-17 in-app month calendar with mood colours (Must, MVP); FN-18 import meetings from device calendar (Could, release 2, permission on tap only) | — |
| A004-DEC-03 | decided | J1 skeleton + defaults Q-006..011 + positioning/title "Pagebloom: Diary with Lock" + style sample v2 + palette v0 + calendar FN-17/18 |  | Owner |
| A004-DEC-04 | decided | Operating mode | C milestone approval | Owner |
| P-011 | proposed | P2 system requirements | UC-01..10, FN-01..20 (FN-19 onboarding/consent, FN-20 backup added), 42 AC, RULE-01..10, 7 entities, NFR 10, IF 9; doc https://claude.ai/artifact/VJnaEc3wXps8JuyjBhcpcz | — |
| P-012 | proposed | Trash 30 days for deleted entries |  | — |
| P-013 | proposed | Do not send mood level to analytics |  | — |
| A004-DEC-05 | decided | Mood level not sent to analytics (P-013); trash 30 days (P-012); LEG reviewed by Claude from GSS-05 |  | Owner |
| P-014 | proposed | LEG mapping | LEG-001..003 in FN-19/RULE-08/RULE-11/AC FN19-04,05 via gss_core; LEG-004..007 company-level, not done, block G2 not J2 | — |
| P-015 | proposed | App tier (skill v4.0 §1) | T2 Standard: A5 diary, ~15-20 screens, personal data => security S2, full legal matrix, all gates J1-J5 + JB0-JB2 | — |
| P-016 | proposed | Machine-check gaps found after J2 card | Add FN-21 ad-free holdout cohort (Should, BR-05, needs Firebase Remote Config => NEEDS-CONFIRMATION data row); add AC FN11-01..03, FN13-01..03, FN21-01 | — |
| A004-DEC-06 | decided | Gate J2 approved: P2 requirements incl. FN-21 + 7 AC added after machine check (P-011, P-014, P-016) |  | Owner |
| P-017 | proposed | Navigation | 4 tabs Today / History (List/Calendar) / Stats / Settings (profile card on top); no 5th tab | — |
| P-018 | proposed | Encryption keys and backup (ADR-0002) | DB key (DEK) wrapped by Android Keystore for daily use; a copy of the DEK is included only in client-side-encrypted cloud backup and D2D transfer (Android 9+); password backup file uses its own Argon2id-derived key | — |
| P-020 | proposed | Screenshots | Block screenshots and recent-apps preview (FLAG_SECURE) only while Lock is on; with Lock off users can screenshot their own pages | — |
| A004-DEC-07 | decided | Gate J3 approved: P3 structure + CR-001..004 + P-017 (4 tabs) + P-018 (ADR-0002) + P-020 (FLAG_SECURE only with Lock on) |  | Owner |
| A004-DEC-08 | decided | Autonomous mode 190 min (until 2026-12-12 03:20 ICT): continue P4 without waiting; batch gate approvals; no publish, delete or spend; stop at a safe point and report |  | Owner |
| P-021 | approved | RULE-05 mood check | Interstitial is skipped when the page being shared has mood 1-2 (not the last saved page) | A004-DEC-09 |
| P-022 | approved | Under 13 and ads | Under 13: no ad requests at all; frame packs free; purchases hidden | A004-DEC-09 |
| A004-DEC-09 | decided | J4 approved for W0-W3 (22 screens) with all defaults | Owner chose 'Duyet het theo mac dinh': J4 W0-W3; CR-005 (under 13 no ads, free packs, purchases hidden; P-022) and P-021 (RULE-05 checks the shared page mood); CR-006; Q-P4-01 10,000 chars, Q-P4-03 one tall image <= 1080x4000 then split, Q-P4-05 24 system avatars (6x4, Canva), Q-P4-07 .pbk format, Q | Owner |
| A004-DEC-10 | decided | J5 approved (handover) + CR-007 | Owner chose 'Duyet J5 va CR-007': P5 handover package accepted (28 tasks, 87 TC, CHECKLIST, release checklist, Data safety draft); build may start with A004-T-001 on branch task/A004-T-001 with draft PRs only; CR-007 AC texts in English with text_vi kept. GSS gate G1 still needs the Owner (design sc | Owner |
