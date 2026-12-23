// © 2026 G-SS CO.,LTD
// A004-CR-035: the top of Today in the Notebook, Keepsake and Bullet styles.
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../spaces/depth.dart';
import '../../data/db/app_database.dart';
import '../../data/repos/entry_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/motion.dart';
import '../insights/streak.dart';
import 'diary_style.dart';

/// Picks the hero for [style]; [DiaryStyle.classic] has none.
class TodayHero extends StatelessWidget {
  const TodayHero({
    super.key,
    required this.style,
    required this.entries,
    required this.now,
    required this.name,
    required this.onNewPage,
    required this.onOpenEntry,
  });

  final DiaryStyle style;
  final EntryReader entries;
  final DateTime now;
  final String? name;
  final VoidCallback onNewPage;
  final void Function(String id) onOpenEntry;

  static const notebookKey = ValueKey('today.hero.notebook');
  static const jarKey = ValueKey('today.hero.jar');
  static const polaroidKey = ValueKey('today.hero.polaroid');
  static const stampKey = ValueKey('today.hero.stamp');
  static const weekKey = ValueKey('today.hero.week');
  static ValueKey<String> dayKey(String date) => ValueKey('today.week.$date');

  @override
  Widget build(BuildContext context) => switch (style) {
    DiaryStyle.classic => const SizedBox.shrink(),
    DiaryStyle.notebook => _Notebook(this),
    DiaryStyle.keepsake => _Keepsake(this),
    DiaryStyle.bullet => _Bullet(this),
  };
}

String _line(EntryRow e) {
  final t = e.title?.trim();
  if (t != null && t.isNotEmpty) return t;
  return e.body.split('\n').first.trim();
}

// ───────────────────────── Notebook ─────────────────────────

class _Notebook extends StatelessWidget {
  const _Notebook(this.h);
  final TodayHero h;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final from = localDateKey(DateTime(h.now.year, h.now.month));
    final to = localDateKey(h.now);
    final label = h.name == null
        ? l10n.todayNotebookLabelNoName
        : l10n.todayNotebookLabel(h.name!);
    return Column(
      children: [
        Semantics(
          button: true,
          label: l10n.todayNotebookTap,
          excludeSemantics: true,
          child: GestureDetector(
            key: TodayHero.notebookKey,
            onTap: h.onNewPage,
            child: SizedBox(
              height: 250,
              child: Center(
                child: _Cover(label: label, year: h.now.year),
              ),
            ),
          ),
        ),
        Text(
          l10n.todayNotebookTap,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        StreamBuilder<List<EntryRow>>(
          stream: h.entries.watchDateRange(from, to),
          builder: (context, snap) {
            final moods = [
              for (final e in (snap.data ?? const <EntryRow>[]).reversed)
                e.mood,
            ];
            return _JarCard(moods: moods);
          },
        ),
      ],
    );
  }
}

/// A decorated notebook lying on the desk, drawn in code.
class _Cover extends StatelessWidget {
  const _Cover({required this.label, required this.year});
  final String label;
  final int year;

  @override
  Widget build(BuildContext context) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, .0012)
        ..rotateX(.42)
        ..rotateZ(-.13),
      child: SizedBox(
        width: 176,
        height: 228,
        child: CustomPaint(
          painter: const _CoverPainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(34, 52, 22, 0),
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                width: 118,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFAF0),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: const Color(0x33B07A90), width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      '$year',
                      style: const TextStyle(
                        fontSize: 10,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB07A90),
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: handFont,
                        fontWeight: FontWeight.w600,
                        fontSize: 22,
                        height: 1,
                        color: Color(0xFF7A2F52),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoverPainter extends CustomPainter {
  const _CoverPainter();

  // CR-051: a cloth-bound notebook made like a stationery-shop piece: linen
  // weave, a debossed stitch line, foil corners, gilt page edges, washi tape
  // printed with a seigaiha wave and torn ends, a die-cut blossom sticker.
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // Shadow on the desk: a tight contact shadow and a soft wide one.
    final foot = RRect.fromRectAndCorners(
      Rect.fromLTWH(6, 8, w, h),
      topRight: const Radius.circular(14),
      bottomRight: const Radius.circular(14),
    );
    canvas.drawRRect(
      foot.shift(const Offset(4, 10)),
      Paint()
        ..color = const Color(0x40301018)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawRRect(
      foot,
      Paint()
        ..color = const Color(0x55301018)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // Page block with a gilt edge.
    final pages = RRect.fromRectAndCorners(
      Rect.fromLTWH(4, 5, w, h),
      topLeft: const Radius.circular(4),
      bottomLeft: const Radius.circular(4),
      topRight: const Radius.circular(12),
      bottomRight: const Radius.circular(12),
    );
    canvas.drawRRect(
      pages,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF3DFA8), Color(0xFFE9C97A), Color(0xFFF6E6B8)],
        ).createShader(Offset.zero & s),
    );
    final leaf = Paint()
      ..color = const Color(0x55B8924A)
      ..strokeWidth = .6;
    for (var y = 9.0; y < h + 4; y += 2) {
      canvas.drawLine(Offset(w - 1, y), Offset(w + 3.5, y), leaf);
    }
    final cover = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, 0, w, h),
      topLeft: const Radius.circular(6),
      bottomLeft: const Radius.circular(6),
      topRight: const Radius.circular(14),
      bottomRight: const Radius.circular(14),
    );
    canvas.drawRRect(
      cover,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF2A7C0), Color(0xFFE07898), Color(0xFFBE5679)],
        ).createShader(Offset.zero & s),
    );
    canvas.save();
    canvas.clipRRect(cover);
    // Linen weave: fine crossing threads.
    final warp = Paint()
      ..color = const Color(0x14FFFFFF)
      ..strokeWidth = .7;
    final weft = Paint()
      ..color = const Color(0x12000000)
      ..strokeWidth = .7;
    for (var x = 0.0; x < w; x += 2.2) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), warp);
    }
    for (var y = 0.0; y < h; y += 2.2) {
      canvas.drawLine(Offset(0, y), Offset(w, y), weft);
    }
    // Light from the top left across the board.
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.8, -.9),
          radius: 1.2,
          colors: [const Color(0x33FFFFFF), const Color(0x00FFFFFF)],
        ).createShader(Offset.zero & s),
    );
    canvas.restore();
    // Bevelled board edge.
    canvas.drawRRect(
      cover.deflate(.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x66FFFFFF), Color(0x00FFFFFF), Color(0x40000000)],
        ).createShader(Offset.zero & s),
    );
    // Debossed stitch line: a dark groove with a light lip below it.
    final stitch = RRect.fromRectAndRadius(
      Rect.fromLTWH(20, 8, w - 50, h - 16),
      const Radius.circular(8),
    );
    _dashed(canvas, stitch.shift(const Offset(0, .7)), const Color(0x55FFFFFF));
    _dashed(canvas, stitch, const Color(0x66702040));
    // Spine: cloth turned over, with a hinge groove.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, 12, h),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x55000000), Color(0x22000000)],
        ).createShader(Rect.fromLTWH(0, 0, 12, h)),
    );
    canvas.drawRect(
      Rect.fromLTWH(12, 0, 1, h),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRect(
      Rect.fromLTWH(13, 0, 1.5, h),
      Paint()..color = const Color(0x44FFFFFF),
    );
    // Foil corners on the fore edge.
    _corner(canvas, Offset(w, 0), 1);
    _corner(canvas, Offset(w, h), -1);
    // Washi tape: seigaiha waves, torn ends, slightly see-through.
    canvas.save();
    canvas.translate(4, 24);
    canvas.rotate(-.22);
    final tape = Path()..moveTo(-12, 0);
    final rnd = math.Random(8);
    tape.lineTo(72, 0);
    for (var y = 0.0; y <= 18; y += 2) {
      tape.lineTo(72 + rnd.nextDouble() * 2.5, y);
    }
    tape.lineTo(-12, 18);
    for (var y = 18.0; y >= 0; y -= 2) {
      tape.lineTo(-12 - rnd.nextDouble() * 2.5, y);
    }
    tape.close();
    canvas.drawPath(
      tape.shift(const Offset(0, 1)),
      Paint()
        ..color = const Color(0x22000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    canvas.clipPath(tape);
    canvas.drawPaint(Paint()..color = const Color(0xDDCFE9DC));
    final wave = Paint()
      ..color = const Color(0x88FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    for (var row = 0; row < 4; row++) {
      for (var x = -16.0; x < 80; x += 8) {
        final c = Offset(x + (row.isOdd ? 4 : 0), 4.0 + row * 5);
        for (final r in [4.0, 2.6, 1.2]) {
          canvas.drawArc(
            Rect.fromCircle(center: c, radius: r),
            math.pi,
            math.pi,
            false,
            wave,
          );
        }
      }
    }
    canvas.restore();
    // Die-cut stickers: a blossom with a white border, a gold-foil star.
    final at = Offset(w * .32, h * .8);
    canvas.drawCircle(
      at + const Offset(.8, 1.2),
      15,
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(at, 15, Paint()..color = const Color(0xFFFFFBF6));
    Depth.blossom(canvas, at, 12, .3);
    _star(canvas, Offset(w * .68, h * .86), 9);
    // Elastic band with a woven sheen.
    final band = RRect.fromRectAndRadius(
      Rect.fromLTWH(w - 24, -3, 9, h + 6),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      band.shift(const Offset(1.5, 1)),
      Paint()
        ..color = const Color(0x44000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawRRect(
      band,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF4A2438), Color(0xFF7A4560), Color(0xFF4A2438)],
          stops: [0, .45, 1],
        ).createShader(band.outerRect),
    );
    final rib = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = .6;
    for (var y = 0.0; y < h; y += 3) {
      canvas.drawLine(Offset(w - 24, y), Offset(w - 15, y + 1.5), rib);
    }
    // Ribbon marker: satin, with a fold shadow and a swallowtail cut.
    final rx = w * .52;
    final ribbon = Path()
      ..moveTo(rx, h - 2)
      ..lineTo(rx + 9, h - 2)
      ..lineTo(rx + 10, h + 40)
      ..lineTo(rx + 5, h + 33)
      ..lineTo(rx + 1, h + 41)
      ..close();
    canvas.drawPath(
      ribbon,
      Paint()
        ..shader = LinearGradient(
          colors: const [
            Color(0xFFB8304F),
            Color(0xFFF06A88),
            Color(0xFFC63A5A),
          ],
          stops: const [0, .5, 1],
        ).createShader(Rect.fromLTWH(rx, h, 10, 40)),
    );
    canvas.drawRect(
      Rect.fromLTWH(rx, h - 2, 9.4, 4),
      Paint()..color = const Color(0x55000000),
    );
  }

  static void _dashed(Canvas canvas, RRect r, Color c) {
    final p = Paint()
      ..color = c
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    for (final m in (Path()..addRRect(r)).computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 5) {
        final a = m.getTangentForOffset(d)!.position;
        final b = m.getTangentForOffset(math.min(d + 2.6, m.length))!.position;
        canvas.drawLine(a, b, p);
      }
    }
  }

  static void _corner(Canvas canvas, Offset at, double dir) {
    const k = 18.0;
    final tri = Path()
      ..moveTo(at.dx, at.dy)
      ..lineTo(at.dx - k, at.dy)
      ..lineTo(at.dx, at.dy + k * dir)
      ..close();
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(at.dx - 40, dir > 0 ? at.dy : at.dy - 40, 40, 40),
        topRight: dir > 0 ? const Radius.circular(14) : Radius.zero,
        bottomRight: dir < 0 ? const Radius.circular(14) : Radius.zero,
      ),
    );
    canvas.drawPath(
      tri,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [
            Color(0xFFF7E3A1),
            Color(0xFFC9A14E),
            Color(0xFFF2D98C),
          ],
        ).createShader(Rect.fromLTWH(at.dx - k, at.dy - k, k * 2, k * 2)),
    );
    canvas.drawLine(
      Offset(at.dx - k, at.dy),
      Offset(at.dx, at.dy + k * dir),
      Paint()
        ..color = const Color(0x66704A10)
        ..strokeWidth = .8,
    );
    canvas.restore();
  }

  static void _star(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var k = 0; k < 10; k++) {
      final a = k * math.pi / 5 - math.pi / 2;
      final rr = k.isEven ? r : r * .45;
      final o = c + Offset(math.cos(a), math.sin(a)) * rr;
      k == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF1B8), Color(0xFFE0B24A), Color(0xFFFFE08A)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x66946A1A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .6,
    );
  }

  @override
  bool shouldRepaint(_CoverPainter old) => false;
}

/// One marble per page saved this month, in the mood's colour.
class _JarCard extends StatelessWidget {
  const _JarCard({required this.moods});
  final List<int> moods;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      key: TodayHero.jarKey,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: Brand.signature(22),
        boxShadow: Brand.pageShadow(theme.brightness == Brightness.dark),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.todayJarTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.todayJarCount(moods.length),
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          ExcludeSemantics(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: moods.length.toDouble()),
              duration: Motion.of(context, Motion.count),
              builder: (_, v, _) => CustomPaint(
                size: const Size(84, 108),
                painter: _JarPainter(moods, v),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JarPainter extends CustomPainter {
  _JarPainter(this.moods, this.shown);
  final List<int> moods;
  final double shown;

  @override
  void paint(Canvas canvas, Size s) {
    // Neck and body share one outline so the cork sits on the glass.
    const neckW = .56, top = 14.0, shoulder = 30.0;
    final nx = s.width * (1 - neckW) / 2;
    final body = Path()
      ..moveTo(nx, top)
      ..lineTo(s.width - nx, top)
      ..lineTo(s.width - nx, shoulder - 8)
      ..quadraticBezierTo(s.width - 4, shoulder - 6, s.width - 4, shoulder + 8)
      ..lineTo(s.width - 4, s.height - 18)
      ..quadraticBezierTo(s.width - 4, s.height - 2, s.width - 20, s.height - 2)
      ..lineTo(20, s.height - 2)
      ..quadraticBezierTo(4, s.height - 2, 4, s.height - 18)
      ..lineTo(4, shoulder + 8)
      ..quadraticBezierTo(4, shoulder - 6, nx, shoulder - 8)
      ..close();
    // CR-051: a contact shadow on the card, then the glass.
    canvas.drawOval(
      Rect.fromLTWH(6, s.height - 6, s.width - 12, 9),
      Paint()
        ..color = const Color(0x33203040)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x33A9C8E8), Color(0x1AE3F0FF), Color(0x40A9C8E8)],
        ).createShader(Offset.zero & s),
    );
    canvas.save();
    canvas.clipPath(body);
    // Marbles pack from the bottom in offset rows; the newest drops in last.
    const r = 9.0;
    final inner = s.width - 12;
    final perRow = (inner / (r * 2)).floor();
    final n = math.min(moods.length, 24);
    for (var i = 0; i < n; i++) {
      final row = i ~/ perRow, col = i % perRow;
      final drop = (shown - i).clamp(0.0, 1.0);
      if (drop == 0) continue;
      final used = row.isOdd ? perRow - 1 : perRow;
      if (row.isOdd && col >= used) continue;
      final left = (s.width - used * r * 2) / 2;
      final x = left + r + col * r * 2;
      final yEnd = s.height - 4 - r - row * r * 1.72;
      final y = top + (yEnd - top) * Curves.bounceOut.transform(drop);
      final c = Brand.mood(moods[moods.length - n + i]);
      final rect = Rect.fromCircle(center: Offset(x, y), radius: r);
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.35, -.4),
            colors: [
              Colors.white.withValues(alpha: .95),
              c,
              Color.lerp(c, Colors.black, .3)!,
            ],
            stops: const [0, .4, 1],
          ).createShader(rect),
      );
    }
    // Light through the glass pools on the floor of the jar.
    canvas.drawOval(
      Rect.fromLTWH(14, s.height - 14, s.width - 28, 8),
      Paint()
        ..color = const Color(0x40FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.restore();
    // Thick glass: a darker outer wall and a light inner wall.
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..shader = const LinearGradient(
          colors: [Color(0xFF8AA6C2), Color(0xFFB9CCE0), Color(0xFF7E9AB8)],
        ).createShader(Offset.zero & s),
    );
    canvas.save();
    canvas.translate(s.width / 2, s.height / 2);
    canvas.scale((s.width - 6) / s.width, (s.height - 6) / s.height);
    canvas.translate(-s.width / 2, -s.height / 2);
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = const Color(0x99FFFFFF),
    );
    canvas.restore();
    // Shine: a long highlight on the left, a short one on the right shoulder.
    final shine = Paint()
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xEEFFFFFF), Color(0x55FFFFFF), Color(0x00FFFFFF)],
      ).createShader(Rect.fromLTWH(0, shoulder, s.width, s.height - shoulder));
    canvas.drawLine(
      Offset(11, shoulder + 10),
      Offset(11, s.height - 24),
      shine..strokeWidth = 3.2,
    );
    canvas.drawLine(
      Offset(s.width - 12, shoulder + 12),
      Offset(s.width - 12, shoulder + 26),
      Paint()
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x99FFFFFF),
    );
    // Rim of the neck.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(nx - 2, top + 2, s.width - 2 * nx + 4, 5),
        const Radius.circular(2.5),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFA9BED4),
    );
    // Cork, seated in the neck, with pores and a soft top light.
    final cork = RRect.fromRectAndRadius(
      Rect.fromLTWH(nx - 3, 2, s.width - 2 * nx + 6, 16),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      cork,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE2B47C), Color(0xFFC08A50), Color(0xFFA06C38)],
        ).createShader(cork.outerRect),
    );
    final pore = Paint()..color = const Color(0x557A4A20);
    final pr = math.Random(3);
    for (var i = 0; i < 22; i++) {
      canvas.drawCircle(
        Offset(
          cork.left + 3 + pr.nextDouble() * (cork.width - 6),
          cork.top + 3 + pr.nextDouble() * (cork.height - 6),
        ),
        .5 + pr.nextDouble() * .7,
        pore,
      );
    }
    canvas.drawLine(
      Offset(cork.left + 5, cork.top + 2.5),
      Offset(cork.right - 5, cork.top + 2.5),
      Paint()
        ..color = const Color(0x66FFFFFF)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
    // Twine tied round the neck, with a small bow.
    final twine = Paint()
      ..color = const Color(0xFFC79A6A)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final ty = top + 9.0;
    canvas.drawLine(Offset(nx - 1, ty), Offset(s.width - nx + 1, ty), twine);
    canvas.drawLine(
      Offset(nx - 1, ty + 2.2),
      Offset(s.width - nx + 1, ty + 2.2),
      twine,
    );
    final bx = s.width - nx - 4;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(bx - 4, ty), width: 7, height: 4.5),
      twine,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(bx + 4, ty), width: 7, height: 4.5),
      twine,
    );
    canvas.drawLine(Offset(bx, ty + 1), Offset(bx - 2, ty + 8), twine);
    canvas.drawLine(Offset(bx, ty + 1), Offset(bx + 3, ty + 7), twine);
  }

  @override
  bool shouldRepaint(_JarPainter old) =>
      old.shown != shown || old.moods.length != moods.length;
}

// ───────────────────────── Keepsake ─────────────────────────

class _Keepsake extends StatelessWidget {
  const _Keepsake(this.h);
  final TodayHero h;

  @override
  Widget build(BuildContext context) {
    final today = localDateKey(h.now);
    return StreamBuilder<List<EntryRow>>(
      stream: h.entries.watchDateRange(today, today),
      builder: (context, snap) {
        final pages = snap.data ?? const <EntryRow>[];
        final latest = pages.isEmpty ? null : pages.first;
        return SizedBox(
          height: 330,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Align(
                alignment: const Alignment(-.15, 0),
                child: _Polaroid(
                  entry: latest,
                  onTap: latest == null
                      ? h.onNewPage
                      : () => h.onOpenEntry(latest.id),
                ),
              ),
              Positioned(right: 0, top: 0, child: _Stamp(now: h.now)),
            ],
          ),
        );
      },
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFFD2456F);
    const small = TextStyle(
      fontSize: 9,
      letterSpacing: 2,
      fontWeight: FontWeight.w800,
      color: ink,
    );
    return Semantics(
      label: DateFormat.yMMMMEEEEd().format(now),
      excludeSemantics: true,
      child: Transform.rotate(
        key: TodayHero.stampKey,
        angle: -.24,
        child: Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ink.withValues(alpha: .85), width: 3),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(DateFormat.E().format(now).toUpperCase(), style: small),
              Text(
                '${now.day}',
                style: const TextStyle(
                  fontSize: 26,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              Text(
                DateFormat('MMM yy').format(now).toUpperCase(),
                style: small,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today's latest page as a polaroid that develops once (motion level 2).
class _Polaroid extends StatelessWidget {
  const _Polaroid({required this.entry, required this.onTap});
  final EntryRow? entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final e = entry;
    final mood = e == null ? Brand.violet : Brand.mood(e.mood);
    final caption = e == null
        ? l10n.todayKeepsakeEmpty
        : (_line(e).isEmpty ? l10n.todayKeepsakeUntitled : _line(e));
    return Semantics(
      button: true,
      label: caption,
      excludeSemantics: true,
      child: GestureDetector(
        key: TodayHero.polaroidKey,
        onTap: onTap,
        child: Transform.rotate(
          angle: -.05,
          child: Container(
            width: 236,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x337A3A4A),
                  blurRadius: 26,
                  offset: Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 210,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(e?.id),
                    tween: Tween(begin: .62, end: e == null ? .62 : 0),
                    duration: Motion.of(
                      context,
                      const Duration(milliseconds: 1400),
                    ),
                    curve: Curves.easeOut,
                    builder: (_, dark, _) => DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color.lerp(mood, Colors.white, .35)!,
                            mood,
                            Color.lerp(mood, const Color(0xFFD9668F), .5)!,
                          ],
                        ),
                      ),
                      child: Container(
                        color: const Color(0xFF3A2A40).withValues(alpha: dark),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(16),
                        child: e == null
                            ? Text(
                                caption,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: Center(
                    child: Text(
                      e == null ? '' : caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: handFont,
                        fontWeight: FontWeight.w600,
                        fontSize: 24,
                        color: Color(0xFF5A2A40),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Bullet ─────────────────────────

int _isoWeek(DateTime d) {
  final thursday = d.add(Duration(days: 4 - d.weekday));
  final jan1 = DateTime(thursday.year);
  return thursday.difference(jan1).inDays ~/ 7 + 1;
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.h);
  final TodayHero h;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final day = DateTime(h.now.year, h.now.month, h.now.day);
    final monday = day.subtract(Duration(days: day.weekday - 1));
    final days = [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))];
    final today = localDateKey(day);
    const ink = Color(0xFF2C2F4A);
    return Container(
      key: TodayHero.weekKey,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF7F0).withValues(alpha: .96),
        borderRadius: Brand.signature(22),
      ),
      child: CustomPaint(
        painter: const _DotsPainter(),
        child: StreamBuilder<List<EntryRow>>(
          stream: h.entries.watchDateRange(
            localDateKey(days.first),
            localDateKey(days.last),
          ),
          builder: (context, snap) {
            final byDay = <String, List<EntryRow>>{};
            for (final e in (snap.data ?? const <EntryRow>[]).reversed) {
              byDay.putIfAbsent(e.localDate, () => []).add(e);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.todayWeekTitle(_isoWeek(day)),
                  style: const TextStyle(
                    fontFamily: handFont,
                    fontWeight: FontWeight.w600,
                    fontSize: 34,
                    color: ink,
                  ),
                ),
                for (final d in days)
                  _WeekRow(
                    key: TodayHero.dayKey(localDateKey(d)),
                    day: d,
                    pages: byDay[localDateKey(d)] ?? const [],
                    isToday: localDateKey(d) == today,
                    future: d.isAfter(day),
                    emptyToday: l10n.todayWeekWrite,
                    onTap: localDateKey(d) == today
                        ? ((byDay[today]?.isNotEmpty ?? false)
                              ? () => h.onOpenEntry(byDay[today]!.last.id)
                              : h.onNewPage)
                        : (byDay[localDateKey(d)]?.isNotEmpty ?? false)
                        ? () => h.onOpenEntry(byDay[localDateKey(d)]!.last.id)
                        : null,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({
    super.key,
    required this.day,
    required this.pages,
    required this.isToday,
    required this.future,
    required this.emptyToday,
    required this.onTap,
  });

  final DateTime day;
  final List<EntryRow> pages;
  final bool isToday;
  final bool future;
  final String emptyToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF2C2F4A);
    final lines = [for (final p in pages.take(2)) _line(p)];
    final text = pages.isEmpty
        ? (isToday ? emptyToday : '')
        : lines.map((l) => '• $l').join('   ');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: isToday
            ? BoxDecoration(
                color: const Color(0xFFFFE3EC),
                borderRadius: BorderRadius.circular(12),
              )
            : null,
        child: Row(
          children: [
            SizedBox(
              width: 52,
              child: Text(
                DateFormat.E().format(day),
                style: TextStyle(
                  fontFamily: handFont,
                  fontWeight: FontWeight.w600,
                  fontSize: 24,
                  color: ink.withValues(alpha: future ? .35 : 1),
                ),
              ),
            ),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: handFont,
                  fontWeight: FontWeight.w600,
                  fontSize: 21,
                  color: Color(0xFF3A3D5C),
                ),
              ),
            ),
            for (final p in pages.take(3))
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(left: 4),
                decoration: BoxDecoration(
                  color: Brand.mood(p.mood),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = const Color(0x33A89580);
    for (var y = 8.0; y < s.height; y += 20) {
      for (var x = 8.0; x < s.width; x += 20) {
        canvas.drawCircle(Offset(x, y), 1.1, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => false;
}
