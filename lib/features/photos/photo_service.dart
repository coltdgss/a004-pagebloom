// © 2026 G-SS CO.,LTD
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../data/media/media_store.dart';

/// Where page photos come from (FN-04). Android uses the system Photo Picker,
/// so the app asks for no storage or camera permission (CR-003).
abstract interface class MultiPhotoSource {
  /// Up to [limit] photos as picked; empty when the user cancels.
  Future<List<Uint8List>> pickMany(int limit);
}

class SystemMultiPhotoPicker implements MultiPhotoSource {
  SystemMultiPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<List<Uint8List>> pickMany(int limit) async {
    if (limit <= 0) return const [];
    // pickMultiImage takes a limit of 2 or more; one free slot picks one.
    final files = limit == 1
        ? [
            ?await _picker.pickImage(
              source: ImageSource.gallery,
              requestFullMetadata: false, // no location or camera data
            ),
          ]
        : await _picker.pickMultiImage(
            limit: limit,
            requestFullMetadata: false,
          );
    return [for (final f in files) await f.readAsBytes()];
  }
}

/// Shrinks [bytes] to a JPEG of at most [maxBytes] (AC-FN04-01), with the
/// long side at most [maxSide] px and the camera turn applied. Metadata such as
/// location is dropped because only pixels are written. Null when the bytes
/// are not a picture.
Uint8List? compressPhoto(
  Uint8List bytes, {
  int maxBytes = PhotoService.maxBytes,
  int maxSide = 1600,
}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  var image = img.bakeOrientation(decoded);
  var side = math.min(maxSide, math.max(image.width, image.height));
  while (true) {
    final scaled = math.max(image.width, image.height) > side
        ? (image.width >= image.height
              ? img.copyResize(image, width: side)
              : img.copyResize(image, height: side))
        : image;
    for (var q = 85; q >= 45; q -= 10) {
      final out = img.encodeJpg(scaled, quality: q);
      if (out.length <= maxBytes) return out;
    }
    if (side <= 240) return img.encodeJpg(scaled, quality: 40);
    side = (side * .75).round();
    image = scaled;
  }
}

Future<Uint8List?> _compressInBackground(Uint8List bytes) =>
    compute(compressPhoto, bytes); // runs inline on the web

/// A photo stored for a page: the media_item id the page blocks point at, the
/// encrypted file, its size and the picture to show.
class NewPagePhoto {
  const NewPagePhoto({
    required this.id,
    required this.fileName,
    required this.bytes,
  });
  final String id;
  final String fileName;
  final Uint8List bytes;
}

/// What a pick gave: the stored photos, how many could not be read, and
/// whether the user chose more than the page has room for.
class PhotoPick {
  const PhotoPick(this.photos, {this.failed = 0, this.overLimit = false});
  final List<NewPagePhoto> photos;
  final int failed;
  final bool overLimit;
}

/// SVC-03 photos: pick, shrink, encrypt into app-private storage. Nothing is
/// written to the device gallery (AC-FN04-03).
class PhotoService {
  PhotoService({
    required this.media,
    required this.source,
    Future<Uint8List?> Function(Uint8List bytes)? compress,
    String Function()? newId,
  }) : _compress = compress ?? _compressInBackground,
       _newId = newId ?? const Uuid().v7;

  static const maxPerPage = 6; // MSG-E-03
  static const maxBytes = 300 * 1024; // AC-FN04-01

  final MediaStore media;
  final MultiPhotoSource source;
  final Future<Uint8List?> Function(Uint8List bytes) _compress;
  final String Function() _newId;

  /// Picks up to [room] photos. Extra picks beyond [room] are left out.
  Future<PhotoPick> pick(int room) async {
    if (room <= 0) return const PhotoPick([], overLimit: true);
    final picked = await source.pickMany(room);
    final out = <NewPagePhoto>[];
    var failed = 0;
    for (final raw in picked.take(room)) {
      final ok = await store(raw);
      if (ok == null) {
        failed++;
      } else {
        out.add(ok);
      }
    }
    return PhotoPick(out, failed: failed, overLimit: picked.length > room);
  }

  /// Shrinks and stores one picture; null when it cannot be read.
  Future<NewPagePhoto?> store(Uint8List raw) async {
    try {
      final small = await _compress(raw);
      if (small == null) return null;
      final name = await media.put(small);
      return NewPagePhoto(id: _newId(), fileName: name, bytes: small);
    } on Object {
      return null; // MSG-E-13; the slot stays empty
    }
  }

  Future<Uint8List?> read(String fileName) async {
    try {
      return await media.read(fileName);
    } on Object {
      return null;
    }
  }

  /// Files of photos that never reached a saved page.
  Future<void> discard(Iterable<String> fileNames) => media.delete(fileNames);
}
