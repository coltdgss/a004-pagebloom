# ADR-0002: Encryption keys and backup

- Date: 2026-12-11
- Status: Proposed (P-018, CR-002). It is approved at J3.
- Context: Entries are encrypted at rest (NFR-SEC-02). Android Keystore keys never leave the device, so on its own a backed-up encrypted DB cannot be read on a new phone. Google Auto Backup also has these limits:
  - It stores at most 25 MB per app.
  - It can require client-side encryption (end-to-end with the screen lock) via `requireFlags` or `disableIfNoEncryptionCapabilities`.
  - With that requirement set, cloud backup is blocked on Android 8.x.
- Decision:
  1. The DB uses SQLCipher with a random data key (DEK). On the device, the DEK is wrapped by a Keystore key.
  2. Cloud backup includes only the DB and a backup copy of the DEK, and only when client-side encryption is available. Media files are excluded from cloud backup and included in device-to-device transfer.
  3. The password backup file (FN-20) holds everything. It is encrypted with AES-GCM using a key derived from the user's password with Argon2id. It is the only full backup on Android 8.x.
  4. Restore never brings back consent, age group, US opt-out, holdout cohort or the PIN. The app asks for them again, because they belong to the person and the region, not to the device.
  5. Settings > Backup tells users that photos and voice notes need the backup file.
- Consequences:
  - Text and moods survive a phone change without any user action on Android 9 and later.
  - Photos and voice notes need the backup file or a device-to-device transfer.
  - The DEK copy in backup relies on Google's end-to-end encryption.
- Sources:
  - developer.android.com/identity/data/autobackup (25 MB limit, client-side encryption flags), checked 2026-12-11.
  - Keystore keys being non-exportable is platform behaviour (PROVISIONAL, verify in P4).
