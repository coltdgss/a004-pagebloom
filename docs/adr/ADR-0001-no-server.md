# ADR-0001: No backend server

- Date: 2026-12-11
- Status: Accepted (J2 A004-DEC-06; amended at J3 A004-DEC-07).
- Context: Pagebloom stores diary text, mood, photos and voice notes, which users treat as sensitive personal data. GSS governance asks for local-first apps. Adding a server requires an RFC and Owner approval.
- Options:
  1. Local only, with Android Auto Backup and password-protected file export.
  2. Our own cloud sync.
  3. A third-party sync SDK.
- Decision: Option 1. The app sends no diary content to any GSS or third-party server. Only these leave the device: the ad ID and consent state (AdMob/UMP), purchases (Play Billing), crash reports and gss_* events that carry no content (Firebase). The Android system backup also leaves the device: the encrypted DB goes to the user's own Google account, end-to-end encrypted (ADR-0002, CR-002/CR-004).
- Consequences:
  - Data safety can declare that diary content is not collected.
  - The app has no cross-device sync in the MVP.
  - Device transfer relies on Auto Backup or an export file (FN-20).
  - Revisit this decision if users ask for sync. That would need an RFC and a CR.
- Links: A004-FN-20, A004-RULE-07, A004-NFR-SEC-02, P-002.
