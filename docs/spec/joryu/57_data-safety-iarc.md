# 57 · Data safety and IARC answers (draft)

- Input documents: 33_interfaces, ADR-0001..0003, RULE-07/08/11, Play Console Help 'Provide information for Google Play's Data safety section' (checked 2026-12-12)
- Revision: v1.0 2026-12-12 (P5 draft)
- IDs omit the `A004-` prefix inside this app's documents.

Draft for the Owner to enter in Play Console. Every line is PROVISIONAL; legal points stay NEEDS-CONFIRMATION until the GSS legal master or a lawyer confirms them.

Play counts data as collected only when it leaves the device. Diary text, moods, photos, voice notes, profile and PIN are processed only on the device (ADR-0001), so they are not declared as collected. [source](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)

| Data type (Play) | Collected | Shared | Why | Optional | SDK / path | Label |
|---|---|---|---|---|---|---|
| Device or other IDs (advertising ID) | Yes | Yes (ad networks) | Advertising | No for 13+, not used for u13 | AdMob + mediation (IF-ADMOB) | PROVISIONAL |
| App interactions (ad events, feature use without content) | Yes | Yes (Google for ads); analytics: No (service provider) | Analytics, advertising | No for 13+; off for u13 | AdMob, Firebase Analytics (IF-ANALYTICS) | PROVISIONAL |
| Approximate location (IP-derived) | NEEDS-CONFIRMATION (check AdMob and Firebase SDK data disclosures) | Yes if AdMob collects it | Advertising, fraud prevention | No | AdMob, Firebase | NEEDS-CONFIRMATION |
| Crash logs, diagnostics | Yes | No (service provider) | App functionality, analytics | No | Firebase Crashlytics (IF-CRASH); for u13 no user or ad identifiers attached (ADR-0003) | PROVISIONAL |
| Purchase history | Handled by Google Play Billing | No | App functionality | — | IF-BILLING | NEEDS-CONFIRMATION |
| Diary text, moods, photos, audio | No (on device only) | No | — | — | — | PROVISIONAL |
| Android system backup of text and moods | NEEDS-CONFIRMATION | No | Backup | User controls system backup | IF-BACKUP (end-to-end encrypted, ADR-0002) | NEEDS-CONFIRMATION |

Security answers (PROVISIONAL): data encrypted in transit (SDKs use TLS) — Yes; users can request deletion — Yes, in-app Delete all data (AC FN20-04) and uninstall; independent security review — No.

Open point: the Play help page does not mention Android Auto Backup. The closest FAQ says a user-initiated upload to the user's own cloud account, which the app cannot read, needs no declaration. Ask the lawyer or GSS legal master before submitting.

## IARC questionnaire (draft)
| Topic | Answer | Note |
|---|---|---|
| Violence, sexual content, drugs, gambling | None in app content | Users write their own private diary; nothing is shared between users |
| User-generated content shared with others | No | Export goes only to the share sheet chosen by the user |
| User-to-user communication | No | |
| Location sharing | No | |
| Digital purchases | Yes (Remove ads, one-time) | Hidden for u13 |
| Ads | Yes | None for u13 (ADR-0003) |
Expected rating: Teen / 12+ in most regions because of ads and unmoderated free text (PROVISIONAL; IARC decides).
