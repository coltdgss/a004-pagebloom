// © 2026 G-SS CO.,LTD
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Why a backup file could not be read (SCR-17 states).
enum BackupError {
  /// MSG-E-08: wrong password or damaged file; nothing was changed.
  wrongPasswordOrDamaged,

  /// MSG-E-16: written by a newer Pagebloom.
  newerVersion,

  /// MSG-E-07: the file could not be written (storage).
  writeFailed,
}

class BackupException implements Exception {
  const BackupException(this.error);
  final BackupError error;
  @override
  String toString() => 'BackupException($error)';
}

/// Key derivation settings stored in the file header (10e: Argon2id m 64 MiB,
/// t 3, p 1). Tests use a cheaper setting; import always uses the file's own.
class KdfParams {
  const KdfParams({
    this.memoryKiB = 65536,
    this.iterations = 3,
    this.parallelism = 1,
  });
  final int memoryKiB;
  final int iterations;
  final int parallelism;

  /// Upper bounds accepted on import, so a crafted header cannot exhaust memory.
  static const maxMemoryKiB = 262144;
  static const maxIterations = 10;

  bool get acceptable =>
      memoryKiB >= 8 &&
      memoryKiB <= maxMemoryKiB &&
      iterations >= 1 &&
      iterations <= maxIterations &&
      parallelism >= 1 &&
      parallelism <= 4;
}

/// `.pbk` (Q-P4-07), format 1:
///
///     header: "PBK1" | u16 format | u32 memoryKiB | u32 iterations |
///             u8 parallelism | 16-byte salt
///     record: u8 kind | u16 name length | name (UTF-8) | u32 cipher length |
///             12-byte nonce | cipher text | 16-byte tag
///
/// Each record is AES-256-GCM with a key from Argon2id(password, salt). The
/// associated data binds the header, the record index, its kind and name, so
/// records cannot be swapped, reordered or cut off unnoticed. The last record
/// is [kindEnd] holding the record count. One record is one media file or the
/// manifest, so the file is streamed and never held in memory as a whole.
class PbkFormat {
  static const magic = [0x50, 0x42, 0x4B, 0x31]; // "PBK1"
  static const version = 1;
  static const kindManifest = 1;
  static const kindMedia = 2;
  static const kindEnd = 0;
  static const saltLength = 16;
  static const headerLength = 4 + 2 + 4 + 4 + 1 + saltLength;

  static final AesGcm aes = AesGcm.with256bits();

  static Future<SecretKey> deriveKey(
    String password,
    List<int> salt,
    KdfParams p,
  ) => Argon2id(
    memory: p.memoryKiB,
    iterations: p.iterations,
    parallelism: p.parallelism,
    hashLength: 32,
  ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);

  static Uint8List header(KdfParams p, List<int> salt) {
    final b = ByteData(headerLength);
    for (var i = 0; i < 4; i++) {
      b.setUint8(i, magic[i]);
    }
    b
      ..setUint16(4, version)
      ..setUint32(6, p.memoryKiB)
      ..setUint32(10, p.iterations)
      ..setUint8(14, p.parallelism);
    final out = b.buffer.asUint8List();
    out.setRange(15, headerLength, salt);
    return out;
  }

  static List<int> aad(List<int> header, int index, int kind, String name) {
    final idx = ByteData(5)
      ..setUint32(0, index)
      ..setUint8(4, kind);
    return [...header, ...idx.buffer.asUint8List(), ...utf8.encode(name)];
  }
}

/// Writes a `.pbk` file record by record.
class PbkWriter {
  PbkWriter._(this._sink, this._key, this._header);

  final IOSink _sink;
  final SecretKey _key;
  final Uint8List _header;
  int _index = 0;

  static Future<PbkWriter> open(
    File file,
    String password, {
    KdfParams kdf = const KdfParams(),
    List<int>? salt,
  }) async {
    final s = salt ?? SecretKeyData.random(length: PbkFormat.saltLength).bytes;
    final header = PbkFormat.header(kdf, s);
    final key = await PbkFormat.deriveKey(password, s, kdf);
    final sink = file.openWrite()..add(header);
    return PbkWriter._(sink, key, header);
  }

  Future<void> add(int kind, String name, List<int> plain) async {
    final box = await PbkFormat.aes.encrypt(
      plain,
      secretKey: _key,
      nonce: PbkFormat.aes.newNonce(),
      aad: PbkFormat.aad(_header, _index, kind, name),
    );
    final nameBytes = utf8.encode(name);
    final head = ByteData(1 + 2)
      ..setUint8(0, kind)
      ..setUint16(1, nameBytes.length);
    final len = ByteData(4)..setUint32(0, box.cipherText.length);
    _sink
      ..add(head.buffer.asUint8List())
      ..add(nameBytes)
      ..add(len.buffer.asUint8List())
      ..add(box.nonce)
      ..add(box.cipherText)
      ..add(box.mac.bytes);
    _index++;
    await _sink.flush();
  }

  /// Writes the end record and closes the file.
  Future<void> close() async {
    final count = ByteData(4)..setUint32(0, _index);
    await add(PbkFormat.kindEnd, '', count.buffer.asUint8List());
    await _sink.close();
  }

  Future<void> abort() async {
    try {
      await _sink.close();
    } on Object {
      // already broken
    }
  }
}

/// One decrypted record.
class PbkRecord {
  PbkRecord(this.kind, this.name, this.data);
  final int kind;
  final String name;
  final Uint8List data;
}

/// Reads a `.pbk` file. Any authentication failure, truncation or bad layout
/// is [BackupError.wrongPasswordOrDamaged].
class PbkReader {
  PbkReader._(this._file, this._key, this._header, this.length);

  final RandomAccessFile _file;
  final SecretKey _key;
  final Uint8List _header;
  final int length;
  int _index = 0;
  bool _ended = false;

  static const _damaged = BackupException(BackupError.wrongPasswordOrDamaged);

  static Future<PbkReader> open(File file, String password) async {
    final raf = await file.open();
    try {
      final length = await raf.length();
      if (length < PbkFormat.headerLength) throw _damaged;
      final header = await raf.read(PbkFormat.headerLength);
      for (var i = 0; i < 4; i++) {
        if (header[i] != PbkFormat.magic[i]) throw _damaged;
      }
      final b = ByteData.sublistView(header);
      if (b.getUint16(4) > PbkFormat.version) {
        throw const BackupException(BackupError.newerVersion);
      }
      final kdf = KdfParams(
        memoryKiB: b.getUint32(6),
        iterations: b.getUint32(10),
        parallelism: b.getUint8(14),
      );
      if (!kdf.acceptable) throw _damaged;
      final key = await PbkFormat.deriveKey(password, header.sublist(15), kdf);
      return PbkReader._(raf, key, header, length);
    } on Object {
      await raf.close();
      rethrow;
    }
  }

  /// Bytes read so far, for progress.
  Future<int> position() => _file.position();

  /// The next record, or null after the end record.
  Future<PbkRecord?> next() async {
    if (_ended) return null;
    final head = await _file.read(3);
    if (head.length < 3) throw _damaged;
    final hb = ByteData.sublistView(head);
    final kind = hb.getUint8(0);
    final nameBytes = await _file.read(hb.getUint16(1));
    final lenBytes = await _file.read(4);
    if (lenBytes.length < 4) throw _damaged;
    final len = ByteData.sublistView(lenBytes).getUint32(0);
    if (len > length) throw _damaged;
    final nonce = await _file.read(12);
    final cipher = await _file.read(len);
    final mac = await _file.read(16);
    if (nonce.length < 12 || cipher.length < len || mac.length < 16) {
      throw _damaged;
    }
    final String name;
    try {
      name = utf8.decode(nameBytes);
    } on FormatException {
      throw _damaged;
    }
    final List<int> plain;
    try {
      plain = await PbkFormat.aes.decrypt(
        SecretBox(cipher, nonce: nonce, mac: Mac(mac)),
        secretKey: _key,
        aad: PbkFormat.aad(_header, _index, kind, name),
      );
    } on SecretBoxAuthenticationError {
      throw _damaged;
    }
    if (kind == PbkFormat.kindEnd) {
      if (plain.length != 4 ||
          ByteData.sublistView(Uint8List.fromList(plain)).getUint32(0) !=
              _index) {
        throw _damaged;
      }
      _ended = true;
      return null;
    }
    _index++;
    return PbkRecord(kind, name, Uint8List.fromList(plain));
  }

  Future<void> close() => _file.close();
}
