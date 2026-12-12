# ADR-0005: Plus tier syncs through the user's own Google Drive

- Status: accepted for release 1.1 (A004-DEC-15, 2026-12-12). Price open (Owner, Money gate).
- Context: Users want their diary on a new phone and across devices. Pagebloom has no server (ADR-0001), keys stay on the device (ADR-0002), and some users are 13-17.
- Options:
  1. GSS cloud server: rejected. It costs money every month, makes GSS hold diary data, and changes Data safety and legal duties.
  2. Google Drive appDataFolder of the user (scope drive.appdata, hidden app folder): chosen. Storage is the user's quota, GSS runs nothing, and the scope is not a restricted scope.
  3. Android Auto Backup only: kept off (ADR-0002); it cannot sync and is not under the user's control.
- Decision: Plus uploads an encrypted .pbk-style snapshot plus encrypted deltas to appDataFolder. The sync key is derived from a sync password with Argon2id and is never uploaded; a lost password means the cloud copy cannot be read (the user is told before turning sync on). Conflicts resolve per page by last edit with the older copy kept in Trash. Sync runs only on Wi-Fi by default. Under-13 users never see Plus (ADR-0003).
- Consequences: Google sign-in and OAuth consent screen (Owner creates the Cloud project; brand verification), Data safety update, privacy policy text, Play billing subscription and one-time product.
- Revisit when: Drive API terms or scopes change, or the iOS release needs iCloud.
