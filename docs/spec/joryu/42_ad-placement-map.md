# 42 · Ad placement map

- Input: GSS-10 ad strategy, RULE-04..08/11, 30_screens-transitions
- Revision: v0.2 2026-12-11 (P4, after W0 review)
- Screens with no ads (RULE-04): Lock, Age, Consent, Welcome, Today, Editor, Picker sheet, Voice, Settings and its sub-screens, Trash, widget, notifications.
- Nobody in the holdout cohort (FN-21), with Remove ads, or under 13 (P-022) gets any ad request.

| AD | Screen | Format | Unit | Position | Cap | Consent / under 18 | No fill / offline | Space |
|---|---|---|---|---|---|---|---|---|
| AD-01 | SCR-10 History | native | A004_native_history | inline card after every 8th entry; never first position | max 1 per 8 entries; none if < 8 entries | EEA/UK/CH: no request until canRequestAds(); personalised only with consent; under 18 or US opt-out/GPC: non-personalised | collapse, never block | inline card |
| AD-02 | SCR-12 Stats | banner (adaptive, fixed 50 dp) | A004_banner_stats | inside scroll under the charts, never sticky | 1 per screen view; refresh 60 s per AdMob default | EEA/UK/CH: no request until canRequestAds(); personalised only with consent; under 18 or US opt-out/GPC: non-personalised | collapse, never block | 50 dp in scroll |
| AD-03 | SCR-09 Page view | interstitial | A004_interstitial_export | after a share target was chosen (EVT-SCR09-04) | 1 per 5 min, 3 per day (TBL-07 ad_last_interstitial_at, ad_interstitials_today) | EEA/UK/CH: no request until canRequestAds(); personalised only with consent; under 18 or US opt-out/GPC: non-personalised | collapse, never block | full screen |
| AD-04 | SCR-16 Unlock frame pack | rewarded | A004_rewarded_framepack | only when the user taps 'Watch an ad to unlock' | user-initiated; no cap beyond AdMob | EEA/UK/CH: no request until canRequestAds(); personalised only with consent; under 18 or US opt-out/GPC: non-personalised | collapse, never block | full screen, user-started |
| AD-05 | Sticker unlock sheet (SCR-16 pattern, over the editor's sticker picker) | rewarded | A004_rewarded_sticker | only when the user taps 'Watch a short video to unlock' on a locked sticker | user-initiated; max 3 a day (RULE-15) | EEA/UK/CH: no request until canRequestAds(); personalised only with consent; under 18 or US opt-out/GPC: non-personalised; under 13 or unknown age: option hidden | option hidden when no video is ready | full screen, user-started; the editor itself shows no ads (RULE-04) |

Acceptance criteria: AC-AD01-01..03, AC-AD02-01..03, AC-AD03-01..03, AC-AD04-01..03 in the registry.
