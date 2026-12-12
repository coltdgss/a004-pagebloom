// © 2026 G-SS CO.,LTD
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Raised when picked bytes are not a decodable image.
class NotAnImageException implements Exception {}

/// Own-photo avatar (FN-08, CODE-AVATAR own_photo): centre square crop, 512 x 512 px,
/// JPEG. Decoding drops EXIF (location, camera), so none of it is stored.
Uint8List avatarFromPhoto(List<int> bytes, {int size = 512, int quality = 85}) {
  final decoded = img.decodeImage(Uint8List.fromList(bytes));
  if (decoded == null) throw NotAnImageException();
  final oriented = img.bakeOrientation(decoded);
  final side = oriented.width < oriented.height
      ? oriented.width
      : oriented.height;
  final square = img.copyCrop(
    oriented,
    x: (oriented.width - side) ~/ 2,
    y: (oriented.height - side) ~/ 2,
    width: side,
    height: side,
  );
  final resized = img.copyResize(
    square,
    width: size,
    height: size,
    interpolation: img.Interpolation.average,
  );
  resized.exif.clear();
  return img.encodeJpg(resized, quality: quality);
}
