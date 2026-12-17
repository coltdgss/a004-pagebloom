// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:pagebloom/features/voice/voice_ports.dart';
import 'package:pagebloom/features/voice/voice_service.dart';

import '../editor/editor_fakes.dart';

class FakeMic implements MicPermissionPort {
  FakeMic(this.state, {this.onRequest = MicStatus.granted});
  MicStatus state;
  MicStatus onRequest;
  int requests = 0;
  int settingsOpened = 0;
  @override
  Future<MicStatus> status() async => state;
  @override
  Future<MicStatus> request() async {
    requests++;
    return state = onRequest;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

/// In-memory temp files: the recorder "writes" 1 kB of audio per start.
class MemoryTemp implements TempFiles {
  final files = <String, List<int>>{};
  int _n = 0;
  @override
  Future<String> newPath(String extension) async => 'tmp${_n++}.$extension';
  @override
  Future<List<int>?> take(String path) async => files.remove(path);
  @override
  Future<void> write(String path, List<int> bytes) async => files[path] = bytes;
  @override
  Future<void> delete(String path) async => files.remove(path);
}

class FakeRecorder implements RecorderPort {
  FakeRecorder(this.temp);
  final MemoryTemp temp;
  final _levels = StreamController<double>.broadcast();
  String? path;
  int starts = 0;
  @override
  Future<void> start(String p) async {
    starts++;
    path = p;
    temp.files[p] = List.filled(1024, 7);
  }

  @override
  Future<String?> stop() async => path;

  @override
  Stream<double> levels() => _levels.stream;

  void level(double l) => _levels.add(l);
}

class FakePlayer implements PlayerPort {
  final played = <String>[];
  void Function()? _done;
  int stops = 0;
  @override
  Future<void> play(String path, {required void Function() onDone}) async {
    played.add(path);
    _done = onDone;
  }

  @override
  Future<void> stop() async => stops++;

  void finish() => _done?.call();
}

class VoiceHarness extends EditorHarness {
  VoiceHarness({MicStatus mic = MicStatus.granted}) : mic = FakeMic(mic);
  final FakeMic mic;
  final temp = MemoryTemp();
  late final recorder = FakeRecorder(temp);
  final player = FakePlayer();
  late final voice = VoiceService(
    media: media,
    recorder: recorder,
    player: player,
    mic: mic,
    temp: temp,
  );
}
