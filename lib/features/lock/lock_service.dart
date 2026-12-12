// © 2026 G-SS CO.,LTD
import '../../data/repos/settings_repository.dart';
import 'pin_hasher.dart';

sealed class PinResult {
  const PinResult();
}

class PinOk extends PinResult {
  const PinOk();
}

class PinWrong extends PinResult {
  const PinWrong();
}

class PinLockedOut extends PinResult {
  const PinLockedOut(this.remaining);
  final Duration remaining;
}

/// SVC-07 App lock. State lives in TBL-07 (encrypted DB), so a lockout survives
/// the app being killed. Wrong PINs never delete data (AC FN10-02).
class LockService {
  LockService(
    this._settings, {
    PinHasher hasher = const PinHasher(),
    DateTime Function()? clock,
  }) : _hasher = hasher, // ignore: prefer_initializing_formals (public name)
       _clock = clock ?? DateTime.now;

  final SettingsRepository _settings;
  final PinHasher _hasher;
  final DateTime Function() _clock;

  static const kEnabled = 'lock.enabled';
  static const kHash = 'lock.pin_hash';
  static const kLength = 'lock.pin_length';
  static const kFails = 'lock.fail_count';
  static const kUntil = 'lock.lockout_until';
  static const kStep = 'lock.lockout_step';

  /// Wrong tries allowed before the first wait.
  static const freeTries = 5;
  static const firstWait = Duration(seconds: 30);
  static const maxWait = Duration(minutes: 5);

  /// Background time after which the lock shows again (SCR-01 entry).
  static const relockAfter = Duration(seconds: 60);

  Future<bool> isEnabled() async => await _settings.read(kEnabled) == 'true';

  /// Stored PIN length (4–6), so the check runs on the last digit.
  Future<int> pinLength() async =>
      int.tryParse(await _settings.read(kLength) ?? '') ?? 4;

  /// Turns Lock on with a new 4–6 digit PIN (set from Settings, T-020).
  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      throw ArgumentError('PIN must be 4 to 6 digits');
    }
    await _settings.write(kHash, await _hasher.hash(pin));
    await _settings.write(kLength, '${pin.length}');
    await _settings.write(kEnabled, 'true');
    await _resetFailures();
  }

  Future<void> disable() async {
    await _settings.write(kEnabled, 'false');
    await _settings.write(kHash, '');
    await _resetFailures();
  }

  /// Time left in the current wait, or null.
  Future<Duration?> lockoutRemaining() async {
    final until = DateTime.tryParse(await _settings.read(kUntil) ?? '');
    if (until == null) return null;
    final left = until.difference(_clock());
    return left > Duration.zero ? left : null;
  }

  Future<PinResult> verify(String pin) async {
    final wait = await lockoutRemaining();
    if (wait != null) return PinLockedOut(wait);
    final stored = await _settings.read(kHash) ?? '';
    if (stored.isNotEmpty && await _hasher.verify(pin, stored)) {
      await _resetFailures();
      return const PinOk();
    }
    final fails = (int.tryParse(await _settings.read(kFails) ?? '') ?? 0) + 1;
    await _settings.write(kFails, '$fails');
    if (fails >= freeTries) {
      // 30 s after the 5th wrong PIN, then doubling each time, up to 5 min.
      final step = int.tryParse(await _settings.read(kStep) ?? '') ?? 0;
      var wait = firstWait * (1 << step);
      if (wait > maxWait) wait = maxWait;
      await _settings.write(kStep, '${step + 1}');
      await _settings.write(kUntil, _clock().add(wait).toIso8601String());
    }
    return const PinWrong();
  }

  /// Biometric success also clears failures.
  Future<void> unlockedByBiometrics() => _resetFailures();

  Future<void> _resetFailures() async {
    await _settings.write(kFails, '0');
    await _settings.write(kStep, '0');
    await _settings.write(kUntil, '');
  }
}
