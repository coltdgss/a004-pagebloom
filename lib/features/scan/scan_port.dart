// © 2026 G-SS CO.,LTD
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';

/// What a scan gave (IF-MLKIT).
sealed class ScanOutcome {
  const ScanOutcome();
}

/// The page as the scanner returned it: cropped and flattened when an edge
/// was found, otherwise the user's own crop of the original (AC-FN03-02).
class Scanned extends ScanOutcome {
  const Scanned(this.image);
  final Uint8List image;
}

class ScanCancelled extends ScanOutcome {
  const ScanCancelled();
}

/// No Play services module or an unsupported device (MSG-E-04).
class ScanUnavailable extends ScanOutcome {
  const ScanUnavailable();
}

abstract interface class ScanPort {
  Future<ScanOutcome> scan();
}

/// ML Kit Document Scanner. Its own system screen takes the picture, finds the
/// page edge, lets the user fix the corners by hand and flattens the page; the
/// app never holds the camera, so it declares no CAMERA permission (CR-003).
class MlKitScanPort implements ScanPort {
  MlKitScanPort();

  /// Full mode: edge finding, manual crop, flattening and clean-up filters.
  /// One page per scan; the gallery import is off (Photo covers that).
  static final options = DocumentScannerOptions(
    documentFormats: const {DocumentFormat.jpeg},
    pageLimit: 1,
    mode: ScannerMode.full,
    isGalleryImport: false,
  );

  @override
  Future<ScanOutcome> scan() async {
    final scanner = DocumentScanner(options: options);
    try {
      final result = await scanner.scanDocument();
      final path = result.images?.firstOrNull;
      if (path == null) return const ScanCancelled();
      final file = File(path.replaceFirst('file://', ''));
      final bytes = await file.readAsBytes();
      try {
        await file.delete(); // the scanner's cache copy; ours is encrypted
      } on Object {
        // left to the system cache cleaner
      }
      return Scanned(bytes);
    } on PlatformException catch (e) {
      final cancelled = (e.message ?? '').toLowerCase().contains('cancel');
      return cancelled ? const ScanCancelled() : const ScanUnavailable();
    } on MissingPluginException {
      return const ScanUnavailable(); // e.g. the web preview
    } finally {
      try {
        await scanner.close();
      } on Object {
        // nothing to release
      }
    }
  }
}
