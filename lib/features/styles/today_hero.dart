// © 2026 G-SS CO.,LTD
// A004-CR-035: the top of Today in the Notebook, Keepsake and Bullet styles.
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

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
                  boxShadow: const [
                    BoxShadow(color: Color(0x22000000), blurRadius: 3),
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

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // Page block under the cover, then its shadow on the desk.
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(6, 8, w, h),
        topRight: const Radius.circular(14),
        bottomRight: const Radius.circular(14),
      ),
      Paint()
        ..color = const Color(0x55301018)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    final pages = RRect.fromRectAndCorners(
      Rect.fromLTWH(4, 5, w, h),
      topLeft: const Radius.circular(4),
      bottomLeft: const Radius.circular(4),
      topRight: const Radius.circular(12),
      bottomRight: const Radius.circular(12),
    );
    canvas.drawRRect(pages, Paint()..color = const Color(0xFFF6EBDD));
    for (var y = 9.0; y < h + 4; y += 3) {
      canvas.drawLine(
        Offset(w - 2, y),
        Offset(w + 3, y),
        Paint()
          ..color = const Color(0xFFE2D2BE)
          ..strokeWidth = 1,
      );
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
          colors: [Color(0xFFF7AAC4), Color(0xFFE8789F), Color(0xFFC95A83)],
        ).createShader(Offset.zero & s),
    );
    // Spine.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, 12, h),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRect(
      Rect.fromLTWH(12, 0, 2, h),
      Paint()..color = const Color(0x40FFFFFF),
    );
    // Washi tape across the top left corner.
    canvas.save();
    canvas.translate(4, 24);
    canvas.rotate(-.22);
    final tape = Rect.fromLTWH(-12, 0, 84, 18);
    canvas.clipRect(tape);
    canvas.drawRect(tape, Paint()..color = const Color(0xE6BFE6D2));
    for (var x = -24.0; x < 84; x += 12) {
      canvas.drawLine(
        Offset(x, 18),
        Offset(x + 12, 0),
        Paint()
          ..color = const Color(0x66FFFFFF)
          ..strokeWidth = 4,
      );
    }
    canvas.restore();
    // Two little drawn stickers: a cherry blossom and a star.
    _flower(canvas, Offset(w * .32, h * .78), 13);
    _star(canvas, Offset(w * .7, h * .84), 10);
    // Elastic band and ribbon.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w - 24, -3, 9, h + 6),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF5B2F45),
    );
    final ribbon = Path()
      ..moveTo(w * .52, h - 2)
      ..lineTo(w * .52 + 9, h - 2)
      ..lineTo(w * .52 + 9, h + 40)
      ..lineTo(w * .52 + 4.5, h + 33)
      ..lineTo(w * .52, h + 40)
      ..close();
    canvas.drawPath(ribbon, Paint()..color = const Color(0xFFE04A6A));
  }

  static void _flower(Canvas canvas, Offset c, double r) {
    final p = Paint()..color = const Color(0xFFFFF1F6);
    for (var k = 0; k < 5; k++) {
      final a = k * math.pi * 2 / 5 - math.pi / 2;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r * .55,
        r * .5,
        p,
      );
    }
    canvas.drawCircle(c, r * .32, Paint()..color = const Color(0xFFFFD66B));
  }

  static void _star(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var k = 0; k < 10; k++) {
      final a = k * math.pi / 5 - math.pi / 2;
      final rr = k.isEven ? r : r * .45;
      final o = c + Offset(math.cos(a), math.sin(a)) * rr;
      k == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = const Color(0xFFFFE26B));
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
    canvas.restore();
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF9DB4CC),
    );
    // Glass shine.
    canvas.drawLine(
      Offset(11, shoulder + 10),
      Offset(11, s.height - 24),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xCCFFFFFF),
    );
    // Cork, seated in the neck.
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
          colors: [Color(0xFFDDAA6E), Color(0xFFB07A42)],
        ).createShader(cork.outerRect),
    );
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
