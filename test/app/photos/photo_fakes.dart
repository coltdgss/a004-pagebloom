// © 2026 G-SS CO.,LTD
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pagebloom/features/photos/photo_service.dart';
import 'package:pagebloom/features/scan/scan_port.dart';

import '../editor/editor_fakes.dart';

/// Photo Picker stand-in: returns [next] (cut to the limit unless [ignoreLimit]).
class FakeMultiPhotos implements MultiPhotoSource {
  List<Uint8List> next = const [];
  bool ignoreLimit = false;
  final limits = <int>[];
  @override
  Future<List<Uint8List>> pickMany(int limit) async {
    limits.add(limit);
    return ignoreLimit ? next : next.take(limit).toList();
  }
}

/// A noisy photo whose PNG is far over 300 KB, so it must be shrunk.
Uint8List bigPhoto(int seed, {int w = 900, int h = 700}) {
  final r = math.Random(seed);
  final i = img.Image(width: w, height: h);
  for (final p in i) {
    p
      ..r = r.nextInt(256)
      ..g = r.nextInt(256)
      ..b = r.nextInt(256);
  }
  return img.encodePng(i);
}

/// A small plain photo (fast to shrink).
Uint8List smallPhoto(int seed) {
  final i = img.Image(width: 120, height: 90);
  img.fill(i, color: img.ColorRgb8(40 * seed % 256, 120, 200));
  return img.encodePng(i);
}

class PhotoHarness extends EditorHarness {
  final source = FakeMultiPhotos();
  int _n = 0;
  late final pagePhotos = PhotoService(
    media: media,
    source: source,
    compress: (b) async => compressPhoto(b), // inline: tests run in fake async
    newId: () => 'photo-${_n++}',
  );
}

/// Document scanner stand-in: returns [next] and counts the scans.
class FakeScanner implements ScanPort {
  ScanOutcome next = const ScanCancelled();
  int scans = 0;
  @override
  Future<ScanOutcome> scan() async {
    scans++;
    return next;
  }
}
