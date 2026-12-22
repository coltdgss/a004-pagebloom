# LEG-004 · Terms of Use and Privacy Policy (DRAFT, not legal advice)

Status: **DRAFT for the Owner and a lawyer.** The AI never marks legal texts CONFIRMED. The texts are bundled in `assets/legal/` but the Legal rows only show in **dev** builds (`legalTextsReviewed = false` in `lib/features/settings/legal_texts.dart`). Flip it to `true` only after the lawyer and the Owner approve the final wording (release checklist item 56 · LEG-004).

## Files
- `assets/legal/privacy_en.txt` – Privacy Policy, English, markets US CA GB AU NZ IE.
- `assets/legal/terms_en.txt` – Terms of Use.
- Both must also be hosted at a public URL (Play listing needs a privacy policy URL; proposal: Cloudflare Pages on wtemple.app, Q-P4-08).

## Facts the texts rely on (check each)
| # | Statement in the text | Source in the spec | To confirm |
|---|---|---|---|
| 1 | Diary data never leaves the phone; no server, no account | ADR-0001, RULE-07 | — |
| 2 | Encrypted DB, key in Android Keystore | ADR-0002 | — |
| 3 | Android system backup off for diary data | T-023 (Auto Backup off; CR-011 pending) | If CR-011 turns Google backup on, rewrite section 2 |
| 4 | AdMob collects ad ID, IP, ad interactions | 57 Data safety | Approximate location row is still NEEDS-CONFIRMATION |
| 5 | Firebase Analytics and Crashlytics | IF-ANALYTICS, IF-CRASH | Not wired yet (Firebase project pending); keep or remove before release |
| 6 | 13–17 non-personalised, under 13 no ads and no analytics | ADR-0003, RULE-08/11 | — |
| 7 | US state opt-out via UMP Privacy options, GPC | FN-19, AC FN19-05 | Owner must enable the US states message in AdMob |
| 8 | Legal bases (GDPR) | — | Lawyer |
| 9 | Retention "shortest standard period" for analytics | — | Owner sets GA4 retention to 2 months |
| 10 | Governing law Vietnam + local consumer law | — | Lawyer (consider each market) |
| 11 | Contact email info@wtemple.app | Play Console 2026-12-22: verified developer email (public) and contact email | Same address in the app (language requests, CR-046) |
| 12 | Company name and address | D-U-N-S profile | — |

## Open questions for the lawyer
1. Is "Vietnam law" acceptable for UK/IE/AU consumers, or should we name the user's local law?
2. Do we need a separate US state privacy notice (CPRA "Notice at collection") or is section 4 enough?
3. Australian Privacy Act: does the small-business exemption apply to G-SS (turnover)? Do we still need APP-style wording?
4. Is the under-13 handling (app works without ads/analytics) acceptable under COPPA given the app is not directed to children?
5. Canada (PIPEDA): any extra wording for consent to transfers outside Canada?
