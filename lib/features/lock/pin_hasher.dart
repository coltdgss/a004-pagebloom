// © 2026 G-SS CO.,LTD
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Argon2id PIN hash (T-019 note). Stored inside the encrypted DB. The format is
/// `argon2id|<memoryKiB>|<iterations>|<saltB64>|<hashB64>` so parameters can
/// grow later without breaking stored PINs.
class PinHasher {
  const PinHasher({this.memoryKiB = 12288, this.iterations = 3});

  /// OWASP minimum option m=12 MiB, t=3, p=1.
  final int memoryKiB;
  final int iterations;

  static const _sep = '|';

  Future<String> hash(String pin) async {
    final rnd = Random.secure();
    final salt = List<int>.generate(16, (_) => rnd.nextInt(256));
    final digest = await _derive(pin, salt, memoryKiB, iterations);
    return [
      'argon2id',
      '$memoryKiB',
      '$iterations',
      base64Encode(salt),
      base64Encode(digest),
    ].join(_sep);
  }

  Future<bool> verify(String pin, String stored) async {
    final parts = stored.split(_sep);
    if (parts.length != 5 || parts[0] != 'argon2id') return false;
    final m = int.parse(parts[1]);
    final t = int.parse(parts[2]);
    final salt = base64Decode(parts[3]);
    final expected = base64Decode(parts[4]);
    final got = await _derive(pin, salt, m, t);
    if (got.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < got.length; i++) {
      diff |= got[i] ^ expected[i]; // constant time
    }
    return diff == 0;
  }

  static Future<List<int>> _derive(
    String pin,
    List<int> salt,
    int memoryKiB,
    int iterations,
  ) async {
    final algo = Argon2id(
      memory: memoryKiB,
      iterations: iterations,
      parallelism: 1,
      hashLength: 32,
    );
    final key = await algo.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    return key.extractBytes();
  }
}
