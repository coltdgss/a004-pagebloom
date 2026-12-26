// © 2026 G-SS CO.,LTD
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../data/repos/settings_repository.dart';

/// How much a Space moves (A004-CR-032, SCR-13 Appearance > Effects).
enum SpaceEffects {
  /// Every layer moves; up to 60 particles (12 on the writing page).
  full('full', 60, 12),

  /// Fewer particles, no depth: for older phones or calmer taste.
  light('light', 24, 6),

  /// Nothing moves; the scene is drawn once, still.
  off('off', 0, 0);

  const SpaceEffects(this.id, this.particles, this.quietParticles);
  final String id;
  final int particles;
  final int quietParticles;

  static SpaceEffects fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => full);
}

/// Phone tilt, smoothed to -1..1 on each axis. Only listened to while a
/// Space is moving and the person turned "Tilt to move" on.
abstract interface class TiltPort {
  Stream<Offset> watch();
}

class SensorTilt implements TiltPort {
  @override
  Stream<Offset> watch() => accelerometerEventStream(
    samplingPeriod: SensorInterval.uiInterval,
  ).map((e) => Offset((-e.x / 6).clamp(-1, 1), ((e.y - 6) / 6).clamp(-1, 1)));
}

/// Battery saver state (Android PowerManager through a small channel).
abstract interface class PowerPort {
  Future<bool> saving();
}

class SystemPower implements PowerPort {
  static const channel = MethodChannel('com.gsslabs.pagebloom/power');
  @override
  Future<bool> saving() async {
    try {
      return await channel.invokeMethod<bool>('isPowerSaveMode') ?? false;
    } on Object {
      return false; // no channel (web preview, tests): assume normal
    }
  }
}

/// Shared state every [SpaceLayer] reads. One per app; the defaults keep
/// everything still until [load] runs at start, so widget tests that never
/// load it see a still scene and settle.
abstract final class SpaceScene {
  static final effects = ValueNotifier<SpaceEffects>(SpaceEffects.off);
  static final tilt = ValueNotifier<bool>(false);

  /// Mood of the last saved page (1..5): low moods slow the scene down and
  /// thin it out, high moods make it livelier. Never leaves the phone.
  static final mood = ValueNotifier<int?>(null);

  /// Battery saver on: the scene stays still.
  static final saving = ValueNotifier<bool>(false);

  /// Last keystroke or pen stroke on the writing page: the scene there holds
  /// still while the person writes (CR-029 calm page).
  static final typedAt = ValueNotifier<DateTime?>(null);

  /// How many ads are on the visible screen now. While one is, every scene
  /// holds still: no continuous motion next to an ad (A004-CR-034, UI/UX KB
  /// rule for mobile-offline-ads), so nothing invites a mistaken tap.
  static final adsShown = ValueNotifier<int>(0);

  /// An ad came into view ([on]) or left it. Applied after the current frame
  /// so a slot that disposes while the tree is locked never rebuilds a layer.
  static void adVisible(bool on) {
    scheduleMicrotask(() {
      adsShown.value = math.max(0, adsShown.value + (on ? 1 : -1));
    });
  }

  static TiltPort tiltPort = SensorTilt();
  static PowerPort power = SystemPower();
  static DateTime Function() clock = DateTime.now;

  static const effectsKey = 'space.effects';
  static const tiltKey = 'space.tilt';

  static Future<void> load(SettingsRepository settings) async {
    effects.value = SpaceEffects.fromId(await settings.read(effectsKey));
    tilt.value = await settings.read(tiltKey) == '1';
    await checkPower();
  }

  static Future<void> setEffects(SettingsRepository s, SpaceEffects e) async {
    effects.value = e;
    await s.write(effectsKey, e.id);
  }

  static Future<void> setTilt(SettingsRepository s, bool on) async {
    tilt.value = on;
    await s.write(tiltKey, on ? '1' : '0');
  }

  static Future<void> checkPower() async {
    saving.value = await power.saving();
  }

  /// Called by the editor on each change.
  static void poke() => typedAt.value = clock();

  /// Speed factor from [mood]: 0.55 for mood 1 up to 1.4 for mood 5.
  static double get pace => switch (mood.value) {
    1 => .55,
    2 => .75,
    4 => 1.2,
    5 => 1.4,
    _ => 1,
  };

  /// Share of particles shown, from [mood]: quieter on a low day.
  static double get fill => switch (mood.value) {
    1 => .55,
    2 => .75,
    _ => 1,
  };

  @visibleForTesting
  static void reset() {
    effects.value = SpaceEffects.off;
    tilt.value = false;
    mood.value = null;
    saving.value = false;
    typedAt.value = null;
    adsShown.value = 0;
    clock = DateTime.now;
  }
}
