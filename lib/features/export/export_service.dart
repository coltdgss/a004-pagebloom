// © 2026 G-SS CO.,LTD
// A004-T-014 SVC-05 image export (FN-07, CR-014, RULE-12).
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/repos/settings_repository.dart';
import '../../theme/brand.dart';

/// The system share sheet behind a port (IF-SHARE), so tests stay offline.
abstract class SharePort {
  /// Opens the share sheet with [pngs]. True when the user picked a target.
  Future<bool> sharePngs(List<Uint8List> pngs);
}

/// share_plus hands the bytes to the picked app; its own temporary copies
/// live in the app cache and are cleared by the plugin (SCR-09 §10e).
class SystemShare implements SharePort {
  @override
  Future<bool> sharePngs(List<Uint8List> pngs) async {
    final r = await SharePlus.instance.share(
      ShareParams(
        files: [
          for (final (i, b) in pngs.indexed)
            XFile.fromData(
              b,
              mimeType: 'image/png',
              name: 'pagebloom-${i + 1}.png',
            ),
        ],
      ),
    );
    return r.status == ShareResultStatus.success;
  }
}

/// TBL-07 keys for the two export choices.
class ExportSettings {
  ExportSettings(this.settings);
  final SettingsRepository settings;

  static const appMarkKey = 'export.app_mark';
  static const metadataKey = 'export.metadata';

  /// ITEM-SCR09-07, off by default (RULE-12).
  Future<bool> appMark() async => await settings.read(appMarkKey) == '1';
  Future<void> setAppMark(bool on) =>
      settings.write(appMarkKey, on ? '1' : '0');

  /// ITEM-SCR13-12 Image details, on by default.
  Future<bool> metadata() async => await settings.read(metadataKey) != '0';
  Future<void> setMetadata(bool on) =>
      settings.write(metadataKey, on ? '1' : '0');
}

/// Builds PNGs from a rendered page, all in memory: crop, split, small app
/// mark (only when asked) and the two metadata fields (only when allowed).
class ExportService {
  const ExportService({required this.version});

  /// "1.0.0" for the Software field.
  final String version;

  static const width = 1080;
  static const maxHeight = 4000;

  /// [crop] is a fraction of [page] (0..1 on both axes).
  Future<List<Uint8List>> export(
    ui.Image page, {
    Rect crop = const Rect.fromLTWH(0, 0, 1, 1),
    bool appMark = false,
    bool metadata = true,
    String appName = 'Pagebloom',
  }) async {
    final src = Rect.fromLTRB(
      crop.left * page.width,
      crop.top * page.height,
      crop.right * page.width,
      crop.bottom * page.height,
    );
    // Scale the crop to 1080 px wide.
    final scale = width / src.width;
    final fullH = (src.height * scale).round().clamp(1, 1 << 20);
    final parts = <Uint8List>[];
    for (var top = 0; top < fullH; top += maxHeight) {
      final h = (fullH - top).clamp(1, maxHeight);
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec);
      canvas.drawImageRect(
        page,
        Rect.fromLTWH(src.left, src.top + top / scale, src.width, h / scale),
        Rect.fromLTWH(0, 0, width.toDouble(), h.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      var img = await rec.endRecording().toImage(width, h);
      if (appMark) img = await _mark(img, appName);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      if (data == null) throw StateError('png');
      final png = data.buffer.asUint8List();
      parts.add(
        metadata
            ? withText(png, {
                'Software': '$appName $version',
                'CreatorTool': '$appName by G-SS CO.,LTD',
              })
            : png,
      );
    }
    return parts;
  }

  /// RULE-12: app glyph + name, bottom right, 3% of the short side (16–48 px),
  /// 70% opacity, white or black by the corner's brightness (150/255).
  Future<ui.Image> _mark(ui.Image img, String appName) async {
    final short = img.width < img.height ? img.width : img.height;
    final size = (short * .03).clamp(16, 48).toDouble();
    final margin = size * .8;
    final tp = TextPainter(
      text: TextSpan(
        text: appName,
        style: TextStyle(
          fontFamily: Brand.fontFamily,
          fontSize: size * .9,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final markW = size + size * .35 + tp.width;
    final box = Rect.fromLTWH(
      img.width - margin - markW,
      img.height - margin - size,
      markW,
      size,
    );
    final light = await cornerBrightness(img, box) < 150;
    final colour = (light ? Colors.white : Colors.black).withValues(alpha: .7);
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec)..drawImage(img, Offset.zero, Paint());
    // App glyph: a page with a bloom dot, the launcher shape in one colour.
    final g = Rect.fromLTWH(box.left, box.top, size, size);
    final stroke = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * .09;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        g.deflate(size * .1),
        topLeft: Radius.circular(size * .25),
        topRight: Radius.circular(size * .25),
        bottomRight: Radius.circular(size * .25),
        bottomLeft: Radius.circular(size * .08),
      ),
      stroke,
    );
    canvas.drawCircle(
      g.center.translate(size * .12, size * .12),
      size * .12,
      Paint()..color = colour,
    );
    tp.text = TextSpan(
      text: appName,
      style: TextStyle(
        fontFamily: Brand.fontFamily,
        fontSize: size * .9,
        fontWeight: FontWeight.w700,
        color: colour,
      ),
    );
    tp
      ..layout()
      ..paint(
        canvas,
        Offset(g.right + size * .35, box.top + (size - tp.height) / 2),
      );
    final out = await rec.endRecording().toImage(img.width, img.height);
    img.dispose();
    return out;
  }

  /// Mean brightness 0..255 of [r] in [img].
  static Future<double> cornerBrightness(ui.Image img, Rect r) async {
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return 255;
    var sum = 0.0;
    var n = 0;
    final x0 = r.left.floor().clamp(0, img.width - 1);
    final x1 = r.right.ceil().clamp(1, img.width);
    final y0 = r.top.floor().clamp(0, img.height - 1);
    final y1 = r.bottom.ceil().clamp(1, img.height);
    for (var y = y0; y < y1; y += 2) {
      for (var x = x0; x < x1; x += 2) {
        final i = (y * img.width + x) * 4;
        sum +=
            0.299 * data.getUint8(i) +
            0.587 * data.getUint8(i + 1) +
            0.114 * data.getUint8(i + 2);
        n++;
      }
    }
    return n == 0 ? 255 : sum / n;
  }

  /// Inserts PNG tEXt chunks right after IHDR (keys and values are Latin-1).
  static Uint8List withText(Uint8List png, Map<String, String> fields) {
    const ihdrEnd = 8 + 4 + 4 + 13 + 4;
    final out = BytesBuilder(copy: false)..add(png.sublist(0, ihdrEnd));
    for (final MapEntry(:key, :value) in fields.entries) {
      final body = <int>[...latin1.encode(key), 0, ...latin1.encode(value)];
      final type = ascii.encode('tEXt');
      final len = ByteData(4)..setUint32(0, body.length);
      final crc = ByteData(4)..setUint32(0, _crc32([...type, ...body]));
      out
        ..add(len.buffer.asUint8List())
        ..add(type)
        ..add(body)
        ..add(crc.buffer.asUint8List());
    }
    out.add(png.sublist(ihdrEnd));
    return out.takeBytes();
  }

  static final List<int> _table = List.generate(256, (n) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    return c;
  });

  static int _crc32(List<int> bytes) {
    var c = 0xFFFFFFFF;
    for (final b in bytes) {
      c = _table[(c ^ b) & 0xFF] ^ (c >> 8);
    }
    return c ^ 0xFFFFFFFF;
  }
}
