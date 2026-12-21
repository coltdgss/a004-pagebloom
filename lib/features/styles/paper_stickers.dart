// © 2026 G-SS CO.,LTD
// A004-CR-035 wave 2: free washi tape and paper bits for the sticker sheet
// (diary3d/dan-sticker-va-bang-washi). Drawn in code, no image files.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../spaces/particles.dart' show SpaceParticlesPainter;

/// Stored in TBL-01.sticker_json as `paper.<id>`.
const paperPrefix = 'paper.';

enum PaperSticker {
  washiDots('washi_dots'),
  washiStripes('washi_stripes'),
  washiGrid('washi_grid'),
  washiFloral('washi_floral'),
  washiGold('washi_gold'),
  ticket('ticket'),
  flower('flower'),
  coffee('coffee');

  const PaperSticker(this.id);
  final String id;

  String get stickerId => '$paperPrefix$id';

  static PaperSticker? fromStickerId(String id) {
    if (!id.startsWith(paperPrefix)) return null;
    final rest = id.substring(paperPrefix.length);
    for (final p in values) {
      if (p.id == rest) return p;
    }
    return null;
  }

  bool get isWashi => index <= washiGold.index;
}

String paperStickerName(AppLocalizations l, PaperSticker p) => switch (p) {
  PaperSticker.washiDots => l.stickerWashiDots,
  PaperSticker.washiStripes => l.stickerWashiStripes,
  PaperSticker.washiGrid => l.stickerWashiGrid,
  PaperSticker.washiFloral => l.stickerWashiFloral,
  PaperSticker.washiGold => l.stickerWashiGold,
  PaperSticker.ticket => l.stickerPaperTicket,
  PaperSticker.flower => l.stickerPaperFlower,
  PaperSticker.coffee => l.stickerPaperCoffee,
};

class PaperStickerView extends StatelessWidget {
  const PaperStickerView(this.sticker, {super.key, this.size = 96});
  final PaperSticker sticker;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _PaperPainter(sticker)),
  );
}

class _PaperPainter extends CustomPainter {
  _PaperPainter(this.p);
  final PaperSticker p;

  @override
  void paint(Canvas canvas, Size s) {
    if (p.isWashi) {
      _washi(canvas, s);
    } else if (p == PaperSticker.ticket) {
      _ticket(canvas, s);
    } else if (p == PaperSticker.flower) {
      _flower(canvas, s);
    } else {
      _coffee(canvas, s);
    }
  }

  /// A strip with torn ends, slightly see-through like real washi.
  void _washi(Canvas canvas, Size s) {
    final h = s.height * .3, top = (s.height - h) / 2;
    final path = Path()..moveTo(0, top);
    const teeth = 6;
    for (var i = 1; i <= teeth; i++) {
      path.lineTo(i.isOdd ? 4 : 0, top + h * i / teeth);
    }
    path.lineTo(s.width, top + h);
    for (var i = teeth - 1; i >= 0; i--) {
      path.lineTo(s.width - (i.isOdd ? 4 : 0), top + h * i / teeth);
    }
    path.close();
    canvas.save();
    canvas.rotate(-.06);
    canvas.translate(0, s.height * .03);
    final (base, ink) = switch (p) {
      PaperSticker.washiDots => (
        const Color(0xCCFFC9DD),
        const Color(0xFFF7709F),
      ),
      PaperSticker.washiStripes => (
        const Color(0xCCB9E4F5),
        const Color(0xFF5BA7CF),
      ),
      PaperSticker.washiGrid => (
        const Color(0xCCD9F2C4),
        const Color(0xFF7DB85C),
      ),
      PaperSticker.washiFloral => (
        const Color(0xCCFFE9B8),
        const Color(0xFFE08E45),
      ),
      _ => (const Color(0xDDE9C46A), const Color(0xFFFFF1C2)),
    };
    canvas.drawPath(path, Paint()..color = base);
    canvas.clipPath(path);
    final ip = Paint()..color = ink.withValues(alpha: .8);
    switch (p) {
      case PaperSticker.washiDots:
        var row = 0;
        for (var y = top + 5; y < top + h; y += 10, row++) {
          for (var x = 6.0 + (row.isOdd ? 5 : 0); x < s.width; x += 10) {
            canvas.drawCircle(Offset(x, y), 2, ip);
          }
        }
      case PaperSticker.washiStripes:
        ip.strokeWidth = 4;
        for (var x = -h; x < s.width; x += 12) {
          canvas.drawLine(Offset(x, top + h), Offset(x + h, top), ip);
        }
      case PaperSticker.washiGrid:
        ip.strokeWidth = 1.2;
        for (var x = 0.0; x < s.width; x += 8) {
          canvas.drawLine(Offset(x, top), Offset(x, top + h), ip);
        }
        for (var y = top; y < top + h; y += 8) {
          canvas.drawLine(Offset(0, y), Offset(s.width, y), ip);
        }
      case PaperSticker.washiFloral:
        for (var x = 10.0; x < s.width; x += 22) {
          final c = Offset(x, top + h / 2);
          for (var k = 0; k < 5; k++) {
            final a = k * math.pi * 2 / 5;
            canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * 4, 3, ip);
          }
          canvas.drawCircle(c, 2, Paint()..color = const Color(0xFFFFF7E0));
        }
      default:
        // Foil: a soft light band.
        canvas.drawRect(
          Offset.zero & s,
          Paint()
            ..shader = LinearGradient(
              colors: [
                Colors.transparent,
                ink.withValues(alpha: .7),
                Colors.transparent,
              ],
              stops: const [.3, .5, .7],
            ).createShader(Offset.zero & s),
        );
    }
    canvas.restore();
  }

  void _ticket(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(4, s.height * .25, s.width - 8, s.height * .5);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)));
    final notch = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(r.left + r.width * .7, r.top),
          radius: 5,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(r.left + r.width * .7, r.bottom),
          radius: 5,
        ),
      );
    final shape = Path.combine(PathOperation.difference, path, notch);
    canvas.drawShadow(shape, Colors.black, 2, false);
    canvas.drawPath(shape, Paint()..color = const Color(0xFFFFF3D6));
    final ink = Paint()
      ..color = const Color(0xFFB2463B)
      ..strokeWidth = 1.2;
    final x = r.left + r.width * .7;
    for (var y = r.top + 8; y < r.bottom - 6; y += 6) {
      canvas.drawLine(Offset(x, y), Offset(x, y + 3), ink);
    }
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
        Offset(r.left + 8, r.top + 12 + i * 9),
        Offset(r.left + r.width * (.55 - i * .1), r.top + 12 + i * 9),
        ink..strokeWidth = 3,
      );
    }
  }

  void _flower(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height * .42);
    final stem = Paint()
      ..color = const Color(0xFF8BAA6B)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy)
        ..quadraticBezierTo(c.dx - 6, s.height * .7, c.dx + 2, s.height * .92),
      stem,
    );
    for (var k = 0; k < 5; k++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(k * math.pi * 2 / 5);
      canvas.scale(s.width * .16);
      canvas.translate(0, -1);
      canvas.drawPath(
        SpaceParticlesPainter.sakuraPetal,
        Paint()..color = const Color(0xFFE7A1B8).withValues(alpha: .85),
      );
      canvas.restore();
    }
    canvas.drawCircle(c, 3, Paint()..color = const Color(0xFFD4A24A));
  }

  void _coffee(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    canvas.drawCircle(
      c,
      s.width * .34,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width * .05
        ..color = const Color(0x55835A35),
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: s.width * .36),
      .4,
      2.2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width * .02
        ..color = const Color(0x77835A35),
    );
  }

  @override
  bool shouldRepaint(_PaperPainter old) => old.p != p;
}
