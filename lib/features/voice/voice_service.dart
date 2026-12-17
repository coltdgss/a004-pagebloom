// © 2026 G-SS CO.,LTD
import '../../data/media/media_store.dart';
import 'voice_ports.dart';

/// A voice note on a page. [mediaId] is null until the page is saved.
class VoiceClip {
  const VoiceClip({
    required this.fileName,
    required this.durationMs,
    required this.bytes,
    this.mediaId,
  });

  final String fileName;
  final int durationMs;
  final int bytes;
  final String? mediaId;
}

/// SVC-03 voice part: the clip is recorded to a temporary file, encrypted into the
/// media store at once (10e) and the plain file is deleted. Playback decrypts to a
/// temporary file that is deleted after playing.
class VoiceService {
  VoiceService({
    required this.media,
    required this.recorder,
    required this.player,
    required this.mic,
    this.temp = const CacheTempFiles(),
  });

  static const maxLength = Duration(minutes: 3); // RULE-10
  static const minLength = Duration(seconds: 1);

  final MediaStore media;
  final RecorderPort recorder;
  final PlayerPort player;
  final MicPermissionPort mic;
  final TempFiles temp;

  String? _recording;
  String? _playing;

  Future<void> start() async {
    _recording = await temp.newPath('m4a');
    await recorder.start(_recording!);
  }

  /// Stops recording. Returns the stored clip, or null when it was shorter than
  /// [minLength] (discarded, MSG-I-10).
  Future<VoiceClip?> stop(Duration length) async {
    final path = await recorder.stop() ?? _recording;
    _recording = null;
    if (path == null) return null;
    final data = await temp.take(path); // the plain file is gone after this
    if (data == null || length < minLength) return null;
    final name = await media.put(data);
    return VoiceClip(
      fileName: name,
      durationMs: length.inMilliseconds.clamp(0, maxLength.inMilliseconds),
      bytes: data.length,
    );
  }

  Future<void> play(VoiceClip clip, {required void Function() onDone}) async {
    await stopPlaying();
    final path = await temp.newPath('m4a');
    await temp.write(path, await media.read(clip.fileName));
    _playing = path;
    await player.play(
      path,
      onDone: () {
        stopPlaying();
        onDone();
      },
    );
  }

  Future<void> stopPlaying() async {
    final path = _playing;
    _playing = null;
    if (path == null) return;
    await player.stop();
    await temp.delete(path);
  }

  /// Deletes clips that never reached a saved page (editor discarded).
  Future<void> discard(Iterable<VoiceClip> clips) =>
      media.delete(clips.map((c) => c.fileName));
}
