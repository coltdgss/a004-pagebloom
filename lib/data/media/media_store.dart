// © 2026 G-SS CO.,LTD
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:uuid/uuid.dart';

/// Raised when a media file cannot be decrypted (wrong key, damaged or swapped file).
class MediaCorruptException implements Exception {
  MediaCorruptException(this.fileName);
  final String fileName;
  @override
  String toString() => 'MediaCorruptException: $fileName';
}

/// TBL-FILE-01: photos, scans, voice notes and avatars as AES-256-GCM files in the app's
/// private directory (never the shared gallery or Downloads). Used by SVC-03 (ADR-0002).
///
/// File layout: 1 byte format version (1) | 12 byte nonce | ciphertext | 16 byte tag.
/// The file name is bound as associated data, so a file renamed to another entry's name
/// does not decrypt.
class MediaStore {
  MediaStore(this.directory, List<int> key, {String Function()? newName})
    : _key = SecretKey(List<int>.unmodifiable(key)),
      _newName = newName ?? (() => '${const Uuid().v4()}.bin') {
    if (key.length != 32) throw ArgumentError('the media key must be 32 bytes');
  }

  static const _version = 1;
  static const _nonceLength = 12;
  static const _macLength = 16;

  /// App-private folder, e.g. `getApplicationSupportDirectory()/media`.
  final Directory directory;
  final SecretKey _key;
  final String Function() _newName;
  final AesGcm _aes = AesGcm.with256bits();

  /// Encrypts [bytes] into a new file. Returns the file name stored in media_item.
  Future<String> put(List<int> bytes) async {
    await directory.create(recursive: true);
    final name = _newName();
    final box = await _aes.encrypt(
      bytes,
      secretKey: _key,
      nonce: _aes.newNonce(),
      aad: name.codeUnits,
    );
    final out = BytesBuilder(copy: false)
      ..addByte(_version)
      ..add(box.nonce)
      ..add(box.cipherText)
      ..add(box.mac.bytes);
    final file = File(_path(name));
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsBytes(out.takeBytes(), flush: true);
    await tmp.rename(
      file.path,
    ); // never leaves a half-written file under the real name
    return name;
  }

  /// Decrypts a file written by [put].
  Future<Uint8List> read(String name) async {
    final data = await File(_path(name)).readAsBytes();
    if (data.length < 1 + _nonceLength + _macLength || data[0] != _version) {
      throw MediaCorruptException(name);
    }
    final box = SecretBox(
      data.sublist(1 + _nonceLength, data.length - _macLength),
      nonce: data.sublist(1, 1 + _nonceLength),
      mac: Mac(data.sublist(data.length - _macLength)),
    );
    try {
      return Uint8List.fromList(
        await _aes.decrypt(box, secretKey: _key, aad: name.codeUnits),
      );
    } on SecretBoxAuthenticationError {
      throw MediaCorruptException(name);
    }
  }

  Future<bool> exists(String name) => File(_path(name)).exists();

  /// Deletes files (BAT-02 purge, entry delete). Missing files are ignored.
  Future<void> delete(Iterable<String> names) async {
    for (final n in names) {
      final f = File(_path(n));
      if (await f.exists()) await f.delete();
    }
  }

  /// Deletes every file in the media folder (Delete all data, FN-20).
  Future<void> deleteAll() async {
    if (!await directory.exists()) return;
    await for (final f in directory.list()) {
      if (f is File) await f.delete();
    }
  }

  /// Removes leftovers of interrupted writes.
  Future<void> cleanTemp() async {
    if (!await directory.exists()) return;
    await for (final f in directory.list()) {
      if (f is File && f.path.endsWith('.tmp')) await f.delete();
    }
  }

  String _path(String name) {
    if (name.contains('/') || name.contains(r'\') || name.startsWith('.')) {
      throw ArgumentError.value(name, 'name', 'not a media file name');
    }
    return '${directory.path}${Platform.pathSeparator}$name';
  }
}

/// Random 32-byte key for tests and first run (production keys come from
/// SecureDataKeyStore with SecureDataKeyStore.mediaKeyName).
List<int> randomMediaKey([Random? random]) {
  final r = random ?? Random.secure();
  return List<int>.generate(32, (_) => r.nextInt(256));
}
