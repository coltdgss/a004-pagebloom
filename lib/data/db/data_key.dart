// © 2026 G-SS CO.,LTD
import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds the database data key (DEK). On Android, flutter_secure_storage encrypts it with
/// a key kept in the Android Keystore, so the DEK is wrapped by Keystore (ADR-0002).
/// The cloud-backup copy of the DEK belongs to the backup task (IF-BACKUP), not here.
abstract interface class DataKeyStore {
  Future<List<int>> loadOrCreate();
}

class SecureDataKeyStore implements DataKeyStore {
  SecureDataKeyStore({
    FlutterSecureStorage? storage,
    Random? random,
    String name = databaseKeyName,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _random = random ?? Random.secure(),
       _key = name;

  /// DB data key (SQLCipher).
  static const databaseKeyName = 'pagebloom.db.dek.v1';

  /// Media file key (AES-GCM, TBL-FILE-01). Separate from the DB key (ADR-0002).
  static const mediaKeyName = 'pagebloom.media.key.v1';

  final String _key;
  final FlutterSecureStorage _storage;
  final Random _random;

  @override
  Future<List<int>> loadOrCreate() async {
    final existing = await _storage.read(key: _key);
    if (existing != null) return base64Decode(existing);
    final dek = List<int>.generate(32, (_) => _random.nextInt(256));
    await _storage.write(key: _key, value: base64Encode(dek));
    return dek;
  }
}
