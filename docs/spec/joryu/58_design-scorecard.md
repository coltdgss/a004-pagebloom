# 58 · Design scorecard

- Input documents: GSS-06 UI/UX framework (phiếu chấm thiết kế 10 tiêu chí), 40/41/42
- Revision: v1.0 2026-12-12 (P5 draft)
- IDs omit the `A004-` prefix inside this app's documents.

Score 7/10. Three criteria stay open until assets exist and dark/200% screenshots are taken; none blocks J5, all block G2.

| # | Criterion | Point | Evidence |
|---|---|---|---|
| 1 | Core feature in ≤ 3 taps | 1 | Today + → mood → Save = 3 taps (SCR-05, SCR-06) |
| 2 | Main button in the thumb zone | 1 | 64 dp + button bottom right above the tab bar (SCR-05) |
| 3 | Chrome ≤ 30% of height | 1 | Status 24 + top bar 52 + tabs 64 = 140 of 740 dp = 19%; banner only inside Stats scroll |
| 4 | Defaults fit the archetype's audience | 1 | A5 Gen Z: Personal mode pre-selected, warm copy, no guilt (SCR-04) |
| 5 | Signature screen unlike any GSS app | 1 | Editor with frame families and paper scan; no other GSS app has a page editor (Meet Note is audio notes) |
| 6 | Brand pack clearly different from earlier apps | 0 | Not yet compared side by side with Meet Note; Owner to check with the style sample (open) |
| 7 | Only GSS Glyphs and assets in ASSETS.md | 0 | Glyphs, 24 avatars and frame art not drawn yet; verified at G2 by CI licence check (T-001, T-028) |
| 8 | Empty, error, loading and offline states | 1 | Every spec §5 lists them; offline for all Must flows (NFR-AVL-01) |
| 9 | Readable at 200% text and in dark mode | 0 | Required in NFR-ENV-02 and T-007; mockups not yet checked at 200% or dark (open) |
| 10 | Ad positions match the archetype table | 1 | A5: native in History, banner in Stats scroll, interstitial after share, user-started rewarded (42_ad-placement-map) |
