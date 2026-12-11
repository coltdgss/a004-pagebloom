# ADR-0001: No backend server

- Date: 2026-12-11
- Status: Proposed. It is approved together with gate J2.
- Context: Pagebloom stores diary text, mood, photos and voice notes, which users treat as sensitive personal data. GSS governance asks for local-first apps. Adding a server requires an RFC and Owner approval.
- Options:
  1. Local only, with Android Auto Backup and password-protected file export.
  2. Our own cloud sync.
  3. A third-party sync SDK.
- Decision: Option 1. The app sends no diary content to any GSS or third-party server. Only these leave the device: the ad ID and consent state (AdMob/UMP), purchases (Play Billing), crash reports and gss_* events that carry no content (Firebase).
- Consequences:
  - Data safety can declare that diary content is not collected.
  - The app has no cross-device sync in the MVP.
  - Device transfer relies on Auto Backup or an export file (FN-20).
  - Revisit this decision if users ask for sync. That would need an RFC and a CR.
- Links: A004-FN-20, A004-RULE-07, A004-NFR-SEC-02, P-002.
