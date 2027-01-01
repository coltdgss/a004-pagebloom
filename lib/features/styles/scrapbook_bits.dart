// © 2026 G-SS CO.,LTD
// A004-CR-039: patterns from the Owner's UI pack P-KQ6X, rebuilt for phones
// (mobile-offline-ads, motion ≤ 2, nothing runs on its own):
//   diary3d/dong-dau-ngay-thang          DateStamp: red ink date on the page
//   diary3d/lo-tam-trang-bang-bi-thuy-tinh MoodJar: a marble per page this
//                                        month, a tap shakes the jar
//   pay/bien-lai-in-ra                   MonthReceipt: the month as a till
//                                        receipt (a summary, never a purchase)
//   diary3d/trang-tuan-kieu-bullet-journal WeekSpread: Bullet week, two pages
// Every movement follows a tap or plays once, and none plays when the
// person asked for fewer animations (Motion.of).
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/app_database.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../../theme/motion.dart';
import '../insights/mood.dart';
import '../insights/streak.dart' show localDateKey;
import '../stats/stats.dart' show bestStreak;
import 'diary_style.dart';

DateTime _dateOf(String key) {
  final p = key.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

String _titleOf(EntryRow e) {
  final t = e.title?.trim();
  if (t != null && t.isNotEmpty) return t;
  final b = e.body.trim();
  final nl = b.indexOf('\n');
  return nl < 0 ? b : b.substring(0, nl);
}

int _words(String s) =>
    s.trim().isEmpty ? 0 : s.trim().split(RegExp(r'\s+')).length;

/// This month's live pages, oldest first.
List<EntryRow> _thisMonth(List<EntryRow> all, DateTime today) {
  final out = [
    for (final e in all)
      if (_dateOf(e.localDate) case final d
          when d.year == today.year && d.month == today.month)
        e,
  ]..sort((a, b) => a.localDate.compareTo(b.localDate));
  return out;
}

// ───────────────────────── Date stamp ─────────────────────────

/// A rubber date stamp in red ink, slightly tilted and a little smudged.
/// It presses down once when it appears or when the date changes.
class DateStamp extends StatelessWidget {
  const DateStamp({super.key, required this.date, this.size = 76});
  final DateTime date;
  final double size;

  static const stampKey = ValueKey('page.dateStamp');
  static const ink = Color(0xFFC23B32);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final month = DateFormat.MMM(locale).format(date).toUpperCase();
    final day = DateFormat.d(locale).format(date);
    final year = DateFormat.y(locale).format(date);
    final style = TextStyle(
      fontFamily: typeFont,
      color: ink.withValues(alpha: .82),
      height: 1,
      fontWeight: FontWeight.w700,
    );
    final face = Container(
      width: size,
      height: size * .78,
      decoration: BoxDecoration(
        border: Border.all(color: ink.withValues(alpha: .75), width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(3),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: ink.withValues(alpha: .55)),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(month, style: style.copyWith(fontSize: size * .15)),
            Text(day, style: style.copyWith(fontSize: size * .3)),
            Text(year, style: style.copyWith(fontSize: size * .13)),
          ],
        ),
      ),
    );
    return Semantics(
      key: stampKey,
      label: l10n.stampLabel(DateFormat.yMMMd(locale).format(date)),
      container: true,
      excludeSemantics: true,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          // A new date presses the stamp again.
          key: ValueKey(localDateKey(date)),
          tween: Tween(begin: 0, end: 1),
          duration: Motion.of(context, const Duration(milliseconds: 280)),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Opacity(
            opacity: t.clamp(0, 1),
            child: Transform.scale(scale: 1.3 - .3 * t, child: child),
          ),
          child: Transform.rotate(
            angle: -.12,
            child: Stack(
              children: [
                // A faint second print: ink that did not land evenly.
                Transform.translate(
                  offset: const Offset(.8, .6),
                  child: Opacity(opacity: .35, child: face),
                ),
                face,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Mood jar ─────────────────────────

/// A glass jar with a marble for each page this month, in its mood colour.
/// A tap shakes the jar once; the marbles settle back.
class MoodJar extends StatefulWidget {
  const MoodJar({
    super.key,
    required this.entries,
    required this.today,
    required this.mode,
  });
  final List<EntryRow> entries;
  final DateTime today;
  final String mode;

  static const jarKey = ValueKey('review.moodJar');

  @override
  State<MoodJar> createState() => _MoodJarState();
}

class _MoodJarState extends State<MoodJar> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _tap() {
    if (Motion.reduced(context)) return;
    _shake.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final pages = _thisMonth(widget.entries, widget.today);
    final moods = [for (final e in pages) e.mood];
    final counts = List<int>.filled(5, 0);
    for (final m in moods) {
      counts[m.clamp(1, 5) - 1]++;
    }
    var top = -1;
    for (var i = 0; i < 5; i++) {
      if (counts[i] > 0 && (top < 0 || counts[i] >= counts[top])) top = i;
    }
    return Row(
      key: MoodJar.jarKey,
      children: [
        GestureDetector(
          onTap: _tap,
          child: Semantics(
            button: true,
            label: l10n.moodJarLabel(pages.length),
            container: true,
      excludeSemantics: true,
            child: AnimatedBuilder(
              animation: _shake,
              builder: (context, _) => CustomPaint(
                size: const Size(120, 150),
                painter: _JarPainter(
                  moods: moods,
                  shake: _shake.value,
                  glass: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.moodJarCount(pages.length),
                style: theme.textTheme.titleMedium,
              ),
              if (top >= 0) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Brand.mood(top + 1),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.moodJarMost(
                          moodWord(l10n, widget.mode, top + 1),
                        ),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 6),
              Text(
                l10n.moodJarHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _JarPainter extends CustomPainter {
  _JarPainter({required this.moods, required this.shake, required this.glass});
  final List<int> moods;
  final double shake;
  final Color glass;

  @override
  void paint(Canvas canvas, Size s) {
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(10, 30, s.width - 20, s.height - 34),
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: const Radius.circular(22),
      bottomRight: const Radius.circular(22),
    );
    // Shake: a damped sway of the whole jar.
    final sway = math.sin(shake * math.pi * 6) * (1 - shake) * .08;
    canvas.save();
    canvas.translate(s.width / 2, s.height);
    canvas.rotate(sway);
    canvas.translate(-s.width / 2, -s.height);

    canvas.drawRRect(body, Paint()..color = glass.withValues(alpha: .05));
    // Marbles from the bottom up, 5 to a row, odd rows shifted.
    final r = (body.width - 12) / 10;
    final perRow = 5;
    final rnd = math.Random(7);
    for (var i = 0; i < moods.length && i < 45; i++) {
      final row = i ~/ perRow, col = i % perRow;
      final jitter = (rnd.nextDouble() - .5) * 2;
      final bounce = math.sin(shake * math.pi * 5 + i) * (1 - shake) * 5;
      final x =
          body.left + 6 + r + col * 2 * r + (row.isOdd ? r * .5 : 0) + jitter;
      final y = body.bottom - 4 - r - row * r * 1.75 - bounce.abs();
      if (x + r > body.right - 2) continue;
      final c = Brand.mood(moods[i]);
      final o = Offset(x, y);
      canvas.drawCircle(
        o,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.4, -.5),
            colors: [Color.lerp(c, Colors.white, .55)!, c],
          ).createShader(Rect.fromCircle(center: o, radius: r)),
      );
      canvas.drawCircle(
        o + Offset(-r * .35, -r * .4),
        r * .22,
        Paint()..color = Colors.white.withValues(alpha: .8),
      );
    }
    // Glass outline, shine and the cork.
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = glass.withValues(alpha: .35),
    );
    canvas.drawLine(
      Offset(body.left + 8, body.top + 16),
      Offset(body.left + 8, body.bottom - 20),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: .6),
    );
    final neck = Rect.fromLTWH(s.width * .28, 14, s.width * .44, 18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(neck, const Radius.circular(4)),
      Paint()..color = const Color(0xFFC89B6A),
    );
    final dots = Paint()..color = const Color(0xFF9E7448);
    for (var k = 0; k < 6; k++) {
      canvas.drawCircle(
        Offset(neck.left + 6 + k * (neck.width - 12) / 5, neck.center.dy +
            (k.isOdd ? 3 : -3)),
        1.2,
        dots,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_JarPainter old) =>
      old.shake != shake || old.moods.length != moods.length;
}

// ───────────────────────── Month receipt ─────────────────────────

/// The month printed as a till receipt: pages, days, words, longest page,
/// most felt mood, best run of days. It slides out of the printer once.
class MonthReceipt extends StatelessWidget {
  const MonthReceipt({
    super.key,
    required this.entries,
    required this.today,
    required this.mode,
  });
  final List<EntryRow> entries;
  final DateTime today;
  final String mode;

  static const receiptKey = ValueKey('review.receipt');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final pages = _thisMonth(entries, today);
    final days = {for (final e in pages) e.localDate};
    final words = [for (final e in pages) _words('${e.title ?? ''} ${e.body}')];
    final total = words.fold(0, (a, b) => a + b);
    var longest = 0;
    for (final w in words) {
      longest = math.max(longest, w);
    }
    final counts = List<int>.filled(5, 0);
    for (final e in pages) {
      counts[e.mood.clamp(1, 5) - 1]++;
    }
    var top = -1;
    for (var i = 0; i < 5; i++) {
      if (counts[i] > 0 && (top < 0 || counts[i] >= counts[top])) top = i;
    }
    final num = NumberFormat.decimalPattern(locale);
    const inkColor = Color(0xFF2E2A33);
    const type = TextStyle(
      fontFamily: typeFont,
      fontSize: 14,
      height: 1.5,
      color: inkColor,
    );
    Widget line(String a, String b) => Row(
      children: [
        Expanded(child: Text(a, style: type)),
        Text(b, style: type.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
    Widget rule() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: CustomPaint(
        size: const Size(double.infinity, 1),
        painter: _DashPainter(inkColor.withValues(alpha: .5)),
      ),
    );
    final paper = Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
      color: const Color(0xFFFFFDF8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.receiptHeader(DateFormat.yMMMM(locale).format(today)),
            textAlign: TextAlign.center,
            style: type.copyWith(fontWeight: FontWeight.w700),
          ),
          rule(),
          line(l10n.receiptPages, num.format(pages.length)),
          line(l10n.receiptDays, num.format(days.length)),
          line(l10n.receiptWords, num.format(total)),
          line(l10n.receiptLongest, num.format(longest)),
          line(l10n.receiptStreak, num.format(bestStreak(days))),
          if (top >= 0)
            line(l10n.receiptMood, moodWord(l10n, mode, top + 1)),
          rule(),
          Text(
            l10n.receiptThanks,
            textAlign: TextAlign.center,
            style: type.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
    return Semantics(
      key: receiptKey,
      label: l10n.receiptLabel(
        DateFormat.yMMMM(locale).format(today),
        pages.length,
        total,
      ),
      container: true,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The printer slot.
          Container(
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF3B3644),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          ClipRect(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Motion.of(context, const Duration(milliseconds: 650)),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => Align(
                alignment: Alignment.bottomCenter,
                heightFactor: t,
                child: child,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: PhysicalShape(
                  clipper: const _ZigzagClipper(),
                  color: const Color(0xFFFFFDF8),
                  elevation: 2,
                  child: paper,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < s.width; x += 6) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + 3, s.width), 0), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Torn, saw-tooth bottom edge of a receipt.
class _ZigzagClipper extends CustomClipper<Path> {
  const _ZigzagClipper();

  @override
  Path getClip(Size s) {
    const tooth = 8.0;
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width, 0)
      ..lineTo(s.width, s.height - tooth);
    var x = s.width;
    var down = true;
    while (x > 0) {
      x = math.max(0, x - tooth);
      p.lineTo(x, down ? s.height : s.height - tooth);
      down = !down;
    }
    return p..close();
  }

  @override
  bool shouldReclip(_ZigzagClipper old) => false;
}

// ───────────────────────── Week spread ─────────────────────────

/// Bullet style History: this week on an open dot-grid notebook. Monday to
/// Thursday on the left page, Friday to Sunday on the right. Each page of a
/// day is a line with a mood dot; a tap opens it. Arrows go a week back or
/// forward.
class WeekSpread extends StatefulWidget {
  const WeekSpread({
    super.key,
    required this.entries,
    required this.today,
    required this.onOpenEntry,
  });
  final List<EntryRow> entries;
  final DateTime today;
  final void Function(String entryId) onOpenEntry;

  static const spreadKey = ValueKey('review.week');
  static const backKey = ValueKey('review.week.back');
  static const nextKey = ValueKey('review.week.next');
  static ValueKey<String> rowKey(String id) => ValueKey('review.week.$id');

  @override
  State<WeekSpread> createState() => _WeekSpreadState();
}

class _WeekSpreadState extends State<WeekSpread> {
  int _back = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final t = widget.today;
    final monday = DateTime(
      t.year,
      t.month,
      t.day - (t.weekday - 1) - 7 * _back,
    );
    final days = [
      for (var i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
    final byDay = <String, List<EntryRow>>{};
    for (final e in widget.entries) {
      byDay.putIfAbsent(e.localDate, () => []).add(e);
    }
    const ink = Color(0xFF2E2A33);
    Widget day(DateTime d) {
      final key = localDateKey(d);
      final list = byDay[key] ?? const <EntryRow>[];
      final isToday = key == localDateKey(t);
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat.MMMEd(locale).format(d),
              style: TextStyle(
                fontFamily: handFont,
                fontSize: 18,
                color: isToday ? DateStamp.ink : ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (list.isEmpty)
              Text(
                '·',
                style: TextStyle(color: ink.withValues(alpha: .4)),
              ),
            for (final e in list.take(3))
              InkWell(
                key: WeekSpread.rowKey(e.id),
                onTap: () => widget.onOpenEntry(e.id),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Brand.mood(e.mood),
                          border: Border.all(color: ink, width: 1.2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _titleOf(e),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    Widget page(List<DateTime> ds, {required bool left}) => Expanded(
      child: CustomPaint(
        painter: _DotPagePainter(left: left),
        child: Padding(
          padding: EdgeInsets.fromLTRB(left ? 12 : 16, 12, left ? 16 : 12, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final d in ds) day(d)],
          ),
        ),
      ),
    );

    return Column(
      key: WeekSpread.spreadKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              key: WeekSpread.backKey,
              tooltip: l10n.weekBack,
              onPressed: () => setState(() => _back++),
              icon: const GlyphIcon(GssGlyph.chevronLeft),
            ),
            Expanded(
              child: Text(
                l10n.weekOf(DateFormat.MMMd(locale).format(monday)),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              key: WeekSpread.nextKey,
              tooltip: l10n.weekNext,
              onPressed: _back == 0 ? null : () => setState(() => _back--),
              icon: const GlyphIcon(GssGlyph.chevronRight),
            ),
          ],
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            boxShadow: Brand.pageShadow(theme.brightness == Brightness.dark),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  page(days.sublist(0, 4), left: true),
                  page(days.sublist(4), left: false),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DotPagePainter extends CustomPainter {
  _DotPagePainter({required this.left});
  final bool left;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(r, Paint()..color = const Color(0xFFFFFDF7));
    final dot = Paint()..color = const Color(0x33594A66);
    for (var y = 14.0; y < s.height; y += 16) {
      for (var x = 10.0; x < s.width; x += 16) {
        canvas.drawCircle(Offset(x, y), .9, dot);
      }
    }
    // The fold in the middle of the spread.
    final fold = left
        ? Rect.fromLTWH(s.width - 14, 0, 14, s.height)
        : Rect.fromLTWH(0, 0, 14, s.height);
    canvas.drawRect(
      fold,
      Paint()
        ..shader = LinearGradient(
          begin: left ? Alignment.centerLeft : Alignment.centerRight,
          end: left ? Alignment.centerRight : Alignment.centerLeft,
          colors: const [Color(0x00000000), Color(0x1F000000)],
        ).createShader(fold),
    );
  }

  @override
  bool shouldRepaint(_DotPagePainter old) => old.left != left;
}
