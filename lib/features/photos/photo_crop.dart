// © 2026 G-SS CO.,LTD
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';

/// A004-CR-047 (ITEM-SCR14-05, ITEM-SCR06-41): after picking a photo the
/// person keeps only the part they want. The photo moves and zooms under a
/// fixed frame; Rotate turns it a quarter. Everything runs on the phone.

/// What the frame keeps: the part of the photo after [quarterTurns] turns,
/// as fractions (0..1) of the turned photo.
@immutable
class CropArea {
  const CropArea(this.rect, {this.quarterTurns = 0});
  static const whole = CropArea(Rect.fromLTWH(0, 0, 1, 1));
  final Rect rect;
  final int quarterTurns;
}

/// Frame shapes: avatar is always square; a page photo picks one.
enum CropAspect {
  original(null),
  square(1),
  landscape(4 / 3),
  portrait(3 / 4);

  const CropAspect(this.ratio);

  /// Width / height; null keeps the photo's own shape.
  final double? ratio;
}

/// Where the crop screen is opened from.
enum CropKind { avatar, page }

/// Opens the crop screen and returns the cropped JPEG, or null when the person
/// cancels. Tests and builds without cropping pass none.
typedef PhotoCropper = Future<Uint8List?> Function(
  BuildContext context,
  Uint8List bytes,
  CropKind kind,
);

/// A picked photo ready to show and crop: turned upright, long side at most
/// [maxSide] px, metadata dropped. Null when the bytes are not a picture.
({Uint8List bytes, int width, int height})? preparePhoto(
  Uint8List raw, {
  int maxSide = 1600,
}) {
  final decoded = img.decodeImage(raw);
  if (decoded == null) return null;
  var image = img.bakeOrientation(decoded);
  if (math.max(image.width, image.height) > maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxSide)
        : img.copyResize(image, height: maxSide);
  }
  image.exif.clear();
  return (
    bytes: img.encodeJpg(image, quality: 90),
    width: image.width,
    height: image.height,
  );
}

/// Cuts [area] out of [bytes] (an upright photo). Null when unreadable.
Uint8List? cropPhoto(Uint8List bytes, CropArea area) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  var image = img.bakeOrientation(decoded);
  final turns = area.quarterTurns % 4;
  if (turns != 0) image = img.copyRotate(image, angle: 90 * turns);
  final r = area.rect;
  final x = (r.left * image.width).round().clamp(0, image.width - 1);
  final y = (r.top * image.height).round().clamp(0, image.height - 1);
  final w = (r.width * image.width).round().clamp(1, image.width - x);
  final h = (r.height * image.height).round().clamp(1, image.height - y);
  final out = img.copyCrop(image, x: x, y: y, width: w, height: h);
  out.exif.clear();
  return img.encodeJpg(out, quality: 90);
}

Uint8List? _cropJob((Uint8List, CropArea) job) => cropPhoto(job.$1, job.$2);

({Uint8List bytes, int width, int height})? _prepareJob(Uint8List raw) =>
    preparePhoto(raw);

/// The app's cropper: prepares the photo off the main thread, shows
/// [PhotoCropScreen], then cuts the chosen part.
Future<Uint8List?> showPhotoCrop(
  BuildContext context,
  Uint8List bytes,
  CropKind kind,
) async {
  final navigator = Navigator.of(context);
  final ready = await compute(_prepareJob, bytes); // inline on the web
  if (ready == null) return null;
  final area = await navigator.push<CropArea>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => PhotoCropScreen(
        bytes: ready.bytes,
        width: ready.width,
        height: ready.height,
        kind: kind,
      ),
    ),
  );
  if (area == null) return null;
  return compute(_cropJob, (ready.bytes, area));
}

class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({
    super.key,
    required this.bytes,
    required this.width,
    required this.height,
    required this.kind,
  });

  /// An upright photo of [width] x [height] px.
  final Uint8List bytes;
  final int width;
  final int height;
  final CropKind kind;

  static const doneKey = ValueKey('crop.done');
  static const rotateKey = ValueKey('crop.rotate');
  static const resetKey = ValueKey('crop.reset');
  static const frameKey = ValueKey('crop.frame');
  static ValueKey<String> aspectKey(CropAspect a) => ValueKey('crop.${a.name}');

  @override
  State<PhotoCropScreen> createState() => PhotoCropScreenState();
}

class PhotoCropScreenState extends State<PhotoCropScreen> {
  late CropAspect _aspect = widget.kind == CropKind.avatar
      ? CropAspect.square
      : CropAspect.original;
  int _turns = 0;

  /// Photo scale (screen px per photo px) and its top-left from the frame's.
  double _scale = 0;
  Offset _offset = Offset.zero;
  Size _frame = Size.zero;

  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  Size get _photo => _turns.isOdd
      ? Size(widget.height.toDouble(), widget.width.toDouble())
      : Size(widget.width.toDouble(), widget.height.toDouble());

  double get _minScale =>
      math.max(_frame.width / _photo.width, _frame.height / _photo.height);

  /// The part of the turned photo inside the frame.
  CropArea get area {
    if (_scale <= 0) return CropArea.whole;
    final w = _photo.width * _scale, h = _photo.height * _scale;
    return CropArea(
      Rect.fromLTWH(
        -_offset.dx / w,
        -_offset.dy / h,
        _frame.width / w,
        _frame.height / h,
      ).intersect(const Rect.fromLTWH(0, 0, 1, 1)),
      quarterTurns: _turns,
    );
  }

  Size _frameFor(Size box) {
    final ratio = _aspect.ratio ?? _photo.width / _photo.height;
    var w = box.width, h = w / ratio;
    if (h > box.height) {
      h = box.height;
      w = h * ratio;
    }
    return Size(w, h);
  }

  /// Fits the photo to cover the frame, centred.
  void _fit() {
    _scale = _minScale;
    _offset = Offset(
      (_frame.width - _photo.width * _scale) / 2,
      (_frame.height - _photo.height * _scale) / 2,
    );
  }

  Offset _clamp(Offset o, double s) {
    final w = _photo.width * s, h = _photo.height * s;
    return Offset(
      o.dx.clamp(_frame.width - w, 0),
      o.dy.clamp(_frame.height - h, 0),
    );
  }

  void _layout(Size box) {
    final f = _frameFor(box);
    if (f == _frame && _scale > 0) return;
    _frame = f;
    _fit();
  }

  void _setAspect(CropAspect a) => setState(() {
    _aspect = a;
    _scale = 0; // fit again on the next layout
  });

  void _rotate() => setState(() {
    _turns = (_turns + 1) % 4;
    _scale = 0;
  });

  void _reset() => setState(() {
    _turns = 0;
    _scale = 0;
  });

  void _start(ScaleStartDetails d) {
    _startScale = _scale;
    _startOffset = _offset;
    _startFocal = d.localFocalPoint;
  }

  void _update(ScaleUpdateDetails d) {
    final s = (_startScale * d.scale).clamp(_minScale, _minScale * 6);
    // Keep the photo point that was under the fingers under them.
    final point = (_startFocal - _startOffset) / _startScale;
    setState(() {
      _scale = s;
      _offset = _clamp(d.localFocalPoint - point * s, s);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final avatar = widget.kind == CropKind.avatar;
    final radius = avatar
        ? Brand.signature(_frame.shortestSide * .22)
        : BorderRadius.zero;
    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      appBar: AppBar(
        backgroundColor: const Color(0xFF101014),
        foregroundColor: Colors.white,
        title: Text(l10n.cropTitle),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: FilledButton(
              key: PhotoCropScreen.doneKey,
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 44),
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF101014),
              ),
              onPressed: () => Navigator.of(context).pop(area),
              child: Text(l10n.cropDone),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
              child: Text(
                l10n.cropHint,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: LayoutBuilder(
                  builder: (_, box) {
                    _layout(box.biggest);
                    final left = (box.maxWidth - _frame.width) / 2;
                    final top = (box.maxHeight - _frame.height) / 2;
                    final w = _photo.width * _scale;
                    final h = _photo.height * _scale;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onScaleStart: (d) => _start(
                        ScaleStartDetails(
                          focalPoint: d.focalPoint,
                          localFocalPoint:
                              d.localFocalPoint - Offset(left, top),
                        ),
                      ),
                      onScaleUpdate: (d) => _update(
                        ScaleUpdateDetails(
                          focalPoint: d.focalPoint,
                          localFocalPoint:
                              d.localFocalPoint - Offset(left, top),
                          scale: d.scale,
                        ),
                      ),
                      onDoubleTap: () => setState(_fit),
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          Positioned(
                            left: left + _offset.dx,
                            top: top + _offset.dy,
                            width: w,
                            height: h,
                            child: RotatedBox(
                              quarterTurns: _turns,
                              child: Image.memory(
                                widget.bytes,
                                fit: BoxFit.fill,
                                gaplessPlayback: true,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                key: PhotoCropScreen.frameKey,
                                painter: _FramePainter(
                                  Rect.fromLTWH(
                                    left,
                                    top,
                                    _frame.width,
                                    _frame.height,
                                  ),
                                  radius,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            if (!avatar)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (final a in CropAspect.values)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          key: PhotoCropScreen.aspectKey(a),
                          label: Text(_aspectLabel(l10n, a)),
                          selected: _aspect == a,
                          onSelected: (_) => _setAspect(a),
                        ),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    key: PhotoCropScreen.rotateKey,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: _rotate,
                    icon: const GlyphIcon(GssGlyph.redo),
                    label: Text(l10n.cropRotate),
                  ),
                  const SizedBox(width: 16),
                  TextButton(
                    key: PhotoCropScreen.resetKey,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: _reset,
                    child: Text(l10n.cropReset),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _aspectLabel(AppLocalizations l10n, CropAspect a) =>
      switch (a) {
        CropAspect.original => l10n.cropOriginal,
        CropAspect.square => l10n.cropSquare,
        CropAspect.landscape => l10n.cropLandscape,
        CropAspect.portrait => l10n.cropPortrait,
      };
}

/// Dims outside the frame and draws its edge with thirds lines.
class _FramePainter extends CustomPainter {
  _FramePainter(this.frame, this.radius);
  final Rect frame;
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = radius.toRRect(frame);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(hole),
      Paint()..color = const Color(0xB3101014),
    );
    final thin = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      final x = frame.left + frame.width * i / 3;
      final y = frame.top + frame.height * i / 3;
      canvas.drawLine(Offset(x, frame.top), Offset(x, frame.bottom), thin);
      canvas.drawLine(Offset(frame.left, y), Offset(frame.right, y), thin);
    }
    canvas.drawRRect(
      hole,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.frame != frame || old.radius != radius;
}
