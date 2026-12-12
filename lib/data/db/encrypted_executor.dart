// © 2026 G-SS CO.,LTD
import 'dart:io';

import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import 'app_database.dart';

/// Raised when the loaded SQLite library is not SQLCipher. The app must not fall back to
/// an unencrypted database (NFR-SEC-02).
class CipherUnavailableException implements Exception {
  @override
  String toString() => 'CipherUnavailableException: SQLCipher is not loaded';
}

/// Opens [file] with SQLCipher using the 32-byte data key [dek] (ADR-0002).
/// Statements are never logged (RULE-07).
AppDatabase openEncryptedDatabase(File file, List<int> dek) {
  if (dek.length != 32) {
    throw ArgumentError('the data key must be 32 bytes');
  }
  final hexKey = dek.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return AppDatabase(
    NativeDatabase.createInBackground(
      file,
      logStatements: false,
      setup: (Database db) => applyKey(db, hexKey),
    ),
  );
}

/// Keys a raw connection. Public for tests and for the migration harness.
void applyKey(Database db, String hexKey) {
  final version = db.select('PRAGMA cipher_version');
  if (version.isEmpty ||
      (version.first.values.first as String?)?.isEmpty != false) {
    throw CipherUnavailableException();
  }
  // Raw key form: no passphrase derivation, the DEK is already random.
  db.execute("PRAGMA key = \"x'$hexKey'\"");
  // Fails here (not later) when the key is wrong.
  db.select('SELECT count(*) FROM sqlite_master');
}
