// © 2026 G-SS CO.,LTD
import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

/// RECORD_AUDIO state as SCR-08 needs it (RULE-09: asked on first Voice use).
enum MicStatus {
  granted,

  /// Not granted yet, the system prompt can still be shown.
  askable,

  /// Denied for good: only system Settings can change it (AC FN02-03).
  denied,
}

abstract interface class MicPermissionPort {
  Future<MicStatus> status();
  Future<MicStatus> request();
  Future<void> openSettings();
}

/// Records one clip to a temporary file. Audio never leaves the phone.
abstract interface class RecorderPort {
  Future<void> start(String path);

  /// Stops and returns the file path (null when nothing was written).
  Future<String?> stop();

  /// Input level 0..1 while recording (ITEM-SCR08-03).
  Stream<double> levels();
}

/// Plays a decrypted clip from a temporary file.
abstract interface class PlayerPort {
  Future<void> play(String path, {required void Function() onDone});
  Future<void> stop();
}

/// Temporary folder for the clip while it is recorded or played (app cache).
abstract interface class TempFiles {
  Future<String> newPath(String extension);

  /// Reads and deletes a file; null when it does not exist.
  Future<List<int>?> take(String path);
  Future<void> write(String path, List<int> bytes);
  Future<void> delete(String path);
}

class SystemMicPermission implements MicPermissionPort {
  const SystemMicPermission();

  static MicStatus _map(PermissionStatus s) => s.isGranted
      ? MicStatus.granted
      : s.isPermanentlyDenied || s.isRestricted
      ? MicStatus.denied
      : MicStatus.askable;

  @override
  Future<MicStatus> status() async => _map(await Permission.microphone.status);

  @override
  Future<MicStatus> request() async {
    final s = _map(await Permission.microphone.request());
    // A second "Deny" on Android 11+ means "don't ask again": show Settings.
    return s == MicStatus.askable ? MicStatus.denied : s;
  }

  @override
  Future<void> openSettings() async => openAppSettings();
}

/// AAC-LC 64 kbps mono (~1.4 MB per 3 minutes, SCR-08 §9).
class SystemRecorder implements RecorderPort {
  SystemRecorder([AudioRecorder? recorder])
    : _rec = recorder ?? AudioRecorder();
  final AudioRecorder _rec;

  @override
  Future<void> start(String path) => _rec.start(
    const RecordConfig(
      encoder: AudioEncoder.aacLc,
      bitRate: 64000,
      numChannels: 1,
    ),
    path: path,
  );

  @override
  Future<String?> stop() => _rec.stop();

  /// dBFS (-60..0) mapped to 0..1.
  @override
  Stream<double> levels() => _rec
      .onAmplitudeChanged(const Duration(milliseconds: 100))
      .map((a) => ((a.current + 60) / 60).clamp(0.0, 1.0));
}

class SystemPlayer implements PlayerPort {
  SystemPlayer([AudioPlayer? player]) : _player = player ?? AudioPlayer();
  final AudioPlayer _player;
  StreamSubscription<PlayerState>? _sub;

  @override
  Future<void> play(String path, {required void Function() onDone}) async {
    await _sub?.cancel();
    await _player.setFilePath(path);
    _sub = _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) onDone();
    });
    await _player.play();
  }

  @override
  Future<void> stop() async {
    await _sub?.cancel();
    await _player.stop();
  }
}

class CacheTempFiles implements TempFiles {
  const CacheTempFiles();
  @override
  Future<String> newPath(String extension) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/voice');
    await dir.create(recursive: true);
    return '${dir.path}/${DateTime.now().microsecondsSinceEpoch}.$extension';
  }

  @override
  Future<List<int>?> take(String path) async {
    final f = File(path);
    if (!await f.exists()) return null;
    try {
      return await f.readAsBytes();
    } finally {
      await f.delete();
    }
  }

  @override
  Future<void> write(String path, List<int> bytes) =>
      File(path).writeAsBytes(bytes, flush: true);

  @override
  Future<void> delete(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }
}
