# A004 · UI pick P-1IQY (and P-UNB0): fit for Pagebloom

Source: Owner 2026-12-22 03:46Z and 03:51Z, UI Gallery picks P-UNB0 (1 pattern) and P-1IQY (6 patterns, file 2026-12-22_UIUX_PICK_P-1IQY_pagebloom.md). The pick's note says "Meetnote", but its name is PageBloom and it was sent in the Pagebloom thread, so it is read as being for Pagebloom (the same mix-up as P-KQ6X on 21/12).
App type `mobile-offline-ads`: Mobile ✓ only, motion ≤ 2, no continuous motion next to an ad.

| Pattern | Code | Fit | What Pagebloom does |
|---|---|---|---|
| Autosave settings | `forms/cai-dat-tu-luu` | Used | Interface style screen: no Save button; every tap saves, a toast confirms with Undo; rounded grouped card, small uppercase labels, sliding pill choices with drawn samples (A004-DEC-45). The rest of Settings already saved at once. |
| Loading skeleton | `states/khung-xuong-khi-tai` | Used | Today and History show grey shapes in the page-card layout (mood dot, title, line, photo) with a light sweep that runs 5 times then stops (none with reduced motion); cards then fade in row by row (RevealIn, first 8 rows). The History ad only comes after rows load, so the sweep is never next to an ad. |
| Notched tab bar | `nav/thanh-tab-co-khuyet` | Used | A third Tab bar choice, "Notched", in Interface style; the Soft set uses it. The notch slides to the tapped tab and its icon rises in a circle (one move per tap, motion 2, jumps with reduced motion). |
| Jelly switch | `buttons/cong-tac-co-gian-nhu-thach` | Used | Every Settings switch (STD-SCR-04 `GssSwitchRow`, gss_core) becomes `GssJellySwitch`: stiff spring slide, knob stretches while held, track fades; 48 dp target; the whole row toggles too. |
| Boarding-pass tear | `cards/ve-may-bay-xe-cuong` | Later | No ticket in Pagebloom today. Fits wave 5 "paper map" travel pages (tear the stub to mark a trip page as done). Not built now. |
| Privacy consent box | `feedback/hop-dong-y-quyen-rieng-tu` | Not used | Pagebloom must show Google UMP's own form (certified CMP for EEA/UK) through gss_core `PrivacyService`; a home-made consent box cannot replace it. The equal-weight Agree / Do not agree idea is already how UMP is set up. |

Rules kept: colours stay with the Space; no new permission, data flow or schema change; all text through ARB (11 languages).
