// © 2026 G-SS CO.,LTD
// A004-CR-035 wave 3: History and Stats in the paper diary styles.
// UI/UX KB diary3d (mobile-offline-ads), rebuilt for touch where the gallery
// used a mouse or heavy 3D:
//   ke-sach-nhat-ky-qua-cac-nam   Bookshelf: one leather book per year
//   ngan-keo-ky-vat               Keepsake drawer: photos, scans, voice notes
//   bieu-do-tuan-bang-nui-giay-cat Paper hills: the last 7 days (✗ mouse → tap)
//   lich-tam-trang-3d             Mood blocks: this month (⚠ 3D → one fixed
//                                 isometric view, tap lifts a block)
//   vong-12-thang-xoay-tron       12-month ring: swipe, snaps to one month
// No continuous motion: every movement follows a tap or a swipe, so these
// sit safely on screens that carry an ad (A004-CR-034 rule).
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/app_database.dart';
import '../../data/repos/entry_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../../theme/motion.dart';
import '../insights/mood.dart';
import 'diary_style.dart';
import 'scrapbook_bits.dart';

/// First line of a page, for small previews (never sent anywhere).
String firstLine(EntryRow e) {
  final t = e.title?.trim();
  if (t != null && t.isNotEmpty) return t;
  final b = e.body.trim();
  final nl = b.indexOf('\n');
  return nl < 0 ? b : b.substring(0, nl);
}

DateTime _dateOf(String key) {
  final p = key.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

// ───────────────────────── Bookshelf ─────────────────────────

/// One book per year with pages; a tap slides the book out and shows the
/// year: pages, days written, most common mood.
class Bookshelf extends StatefulWidget {
  const Bookshelf({super.key, required this.entries});
  final List<EntryRow> entries;

  static const shelfKey = ValueKey('review.shelf');
  static ValueKey<String> bookKey(int year) => ValueKey('review.book.$year');

  @override
  State<Bookshelf> createState() => _BookshelfState();
}

class _BookshelfState extends State<Bookshelf> {
  int? _out;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final byYear = <int, List<EntryRow>>{};
    for (final e in widget.entries) {
      byYear.putIfAbsent(_dateOf(e.localDate).year, () => []).add(e);
    }
    final years = byYear.keys.toList()..sort();
    final out = _out ?? (years.isEmpty ? null : years.last);
    final sel = out == null ? const <EntryRow>[] : byYear[out] ?? const [];
    final moods = List<int>.filled(5, 0);
    for (final e in sel) {
      moods[e.mood - 1]++;
    }
    var top = 0;
    for (var i = 1; i < 5; i++) {
      if (moods[i] > moods[top]) top = i;
    }
    final days = {for (final e in sel) e.localDate}.length;
    return Column(
      key: Bookshelf.shelfKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.reviewShelfTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 132,
          child: CustomPaint(
            painter: const _ShelfPainter(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, y) in years.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Semantics(
                        button: true,
                        selected: y == out,
                        label: l10n.reviewBookLabel('$y', byYear[y]!.length),
                        child: GestureDetector(
                          key: Bookshelf.bookKey(y),
                          onTap: () => setState(() => _out = y),
                          child: AnimatedSlide(
                            offset: Offset(0, y == out ? -.1 : 0),
                            duration: Motion.of(context, Motion.fold),
                            curve: Motion.enter,
                            child: _Book(year: y, index: i),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (out != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.reviewYearSummary(
                '$out',
                sel.length,
                days,
                moodWord(l10n, 'personal', top + 1),
              ),
              style: theme.textTheme.bodyMedium,
            ),
          ),
      ],
    );
  }
}

class _Book extends StatelessWidget {
  const _Book({required this.year, required this.index});
  final int year;
  final int index;

  static const _leather = [
    Color(0xFF7A3B4E),
    Color(0xFF2F4F6B),
    Color(0xFF4E6B3A),
    Color(0xFF8A5A2B),
    Color(0xFF5B3D7A),
  ];

  @override
  Widget build(BuildContext context) {
    final c = _leather[index % _leather.length];
    return Container(
      width: 38,
      height: 104 - (index % 3) * 6,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: LinearGradient(
          colors: [
            Color.lerp(c, Colors.black, .25)!,
            c,
            Color.lerp(c, Colors.white, .12)!,
            c,
          ],
          stops: const [0, .2, .5, 1],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(1, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(height: 2, color: const Color(0xFFE2C077)),
          const Spacer(),
          RotatedBox(
            quarterTurns: 3,
            child: Text(
              '$year',
              style: const TextStyle(
                color: Color(0xFFF2D58F),
                fontWeight: FontWeight.w800,
                fontSize: 13,
                letterSpacing: 1,
              ),
            ),
          ),
          const Spacer(),
          Container(height: 2, color: const Color(0xFFE2C077)),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _ShelfPainter extends CustomPainter {
  const _ShelfPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final board = Rect.fromLTWH(0, s.height - 14, s.width, 14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(3)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC79A6B), Color(0xFF8E6440)],
        ).createShader(board),
    );
  }

  @override
  bool shouldRepaint(_ShelfPainter old) => false;
}

// ───────────────────────── Keepsake drawer ─────────────────────────

/// One kept thing: a photo, a scanned page or a voice note, with its page.
class Keepsake {
  const Keepsake({required this.entry, required this.kind});
  final EntryRow entry;
  final String kind; // CODE-MEDIA: photo | scan | voice
}

/// A wooden drawer; a tap pulls it out to show the last kept things, and a
/// tap on one opens its page.
class KeepsakeDrawer extends StatefulWidget {
  const KeepsakeDrawer({
    super.key,
    required this.items,
    required this.onOpenEntry,
  });
  final List<Keepsake> items;
  final void Function(String entryId) onOpenEntry;

  static const drawerKey = ValueKey('review.drawer');
  static ValueKey<String> itemKey(String entryId, String kind) =>
      ValueKey('review.keep.$entryId.$kind');

  @override
  State<KeepsakeDrawer> createState() => _KeepsakeDrawerState();
}

class _KeepsakeDrawerState extends State<KeepsakeDrawer> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final items = widget.items.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: _open,
          label: l10n.reviewDrawerTitle,
          child: GestureDetector(
            key: KeepsakeDrawer.drawerKey,
            onTap: () => setState(() => _open = !_open),
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFB4835A), Color(0xFF8B5E3B)],
                ),
                boxShadow: Brand.pageShadow(false),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8C98F),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    l10n.reviewDrawerTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: const Color(0xFFFFF4E2),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: Motion.of(context, Motion.count),
          curve: Motion.enter,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFF6E4A2F),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(10),
                    ),
                  ),
                  child: items.isEmpty
                      ? Text(
                          l10n.reviewDrawerEmpty,
                          style: const TextStyle(color: Color(0xFFFFF4E2)),
                        )
                      : Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final k in items)
                              _Token(
                                key: KeepsakeDrawer.itemKey(k.entry.id, k.kind),
                                keepsake: k,
                                onTap: () => widget.onOpenEntry(k.entry.id),
                              ),
                          ],
                        ),
                ),
        ),
      ],
    );
  }
}

class _Token extends StatelessWidget {
  const _Token({super.key, required this.keepsake, required this.onTap});
  final Keepsake keepsake;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = DateFormat.MMMd().format(_dateOf(keepsake.entry.localDate));
    final voice = keepsake.kind == 'voice';
    final label = voice
        ? l10n.reviewKeepVoice(date)
        : l10n.reviewKeepPhoto(date);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Transform.rotate(
          // A steady tilt from the day and kind (ids are random).
          angle:
              ('${keepsake.entry.localDate}${keepsake.kind}'.codeUnits.fold(
                        0,
                        (a, c) => a * 31 + c,
                      ) %
                      7 -
                  3) *
              .03,
          child: Container(
            width: 84,
            padding: const EdgeInsets.fromLTRB(5, 5, 5, 4),
            decoration: BoxDecoration(
              color: voice ? const Color(0xFF2E2A33) : const Color(0xFFFFFDF8),
              borderRadius: BorderRadius.circular(voice ? 6 : 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 3,
                  offset: Offset(1, 2),
                ),
              ],
            ),
            child: ExcludeSemantics(
              child: Column(
                children: [
                  SizedBox(
                    height: 48,
                    child: voice
                        ? const CustomPaint(
                            size: Size(74, 48),
                            painter: _CassettePainter(),
                          )
                        : Container(
                            color: Brand.mood(keepsake.entry.mood)
                                .withValues(alpha: .35),
                            child: const Center(
                              child: IconTheme(
                                data: IconThemeData(color: Color(0x99000000)),
                                child: GlyphIcon(GssGlyph.photo, size: 22),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    date,
                    style: TextStyle(
                      fontFamily: handFont,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: voice
                          ? const Color(0xFFFFF4E2)
                          : const Color(0xFF3A2E2A),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small cassette: label strip and two reels.
class _CassettePainter extends CustomPainter {
  const _CassettePainter();

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 6, s.width - 8, 12),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFF2C14E),
    );
    final reel = Paint()..color = const Color(0xFFE9E4EF);
    final hub = Paint()..color = const Color(0xFF2E2A33);
    for (final x in [s.width * .3, s.width * .7]) {
      canvas.drawCircle(Offset(x, 32), 9, reel);
      canvas.drawCircle(Offset(x, 32), 3.5, hub);
    }
  }

  @override
  bool shouldRepaint(_CassettePainter old) => false;
}

// ───────────────────────── Paper hills ─────────────────────────

/// The last 7 days as layered paper hills: higher is a better mood; a day
/// with no page is a low grey ridge. A tap on a day shows its mood.
class PaperHills extends StatefulWidget {
  const PaperHills({super.key, required this.entries, required this.today});
  final List<EntryRow> entries;
  final DateTime today;

  static const hillsKey = ValueKey('review.hills');
  static ValueKey<int> dayKey(int i) => ValueKey('review.hill.$i'.hashCode);

  @override
  State<PaperHills> createState() => _PaperHillsState();
}

class _PaperHillsState extends State<PaperHills> {
  int _picked = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final days = [
      for (var i = 6; i >= 0; i--)
        DateTime(widget.today.year, widget.today.month, widget.today.day - i),
    ];
    final mood = <int?>[
      for (final d in days)
        () {
          final key = DateFormat('yyyy-MM-dd').format(d);
          final of = widget.entries.where((e) => e.localDate == key);
          if (of.isEmpty) return null;
          return (of.map((e) => e.mood).reduce((a, b) => a + b) / of.length)
              .round();
        }(),
    ];
    final m = mood[_picked];
    return Column(
      key: PaperHills.hillsKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 120,
          child: CustomPaint(painter: _HillsPainter(mood, _picked)),
        ),
        Row(
          children: [
            for (final (i, d) in days.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == _picked,
                  label: DateFormat.EEEE().format(d),
                  child: InkWell(
                    key: PaperHills.dayKey(i),
                    onTap: () => setState(() => _picked = i),
                    child: SizedBox(
                      height: 40,
                      child: Center(
                        child: ExcludeSemantics(
                          child: Text(
                            DateFormat.E().format(d).substring(0, 1),
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: i == _picked
                                  ? FontWeight.w900
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Text(
          m == null
              ? l10n.reviewHillNone(DateFormat.EEEE().format(days[_picked]))
              : l10n.reviewHillMood(
                  DateFormat.EEEE().format(days[_picked]),
                  moodWord(l10n, 'personal', m),
                ),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _HillsPainter extends CustomPainter {
  _HillsPainter(this.mood, this.picked);
  final List<int?> mood;
  final int picked;

  @override
  void paint(Canvas canvas, Size s) {
    final step = s.width / 7;
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(10)),
    );
    // Back to front: each day is one paper layer with a soft drop shadow.
    for (var i = 0; i < 7; i++) {
      final m = mood[i];
      final peak = s.height * (m == null ? .18 : .25 + .15 * m);
      final cx = step * (i + .5);
      final path = Path()
        ..moveTo(cx - step * 1.6, s.height)
        ..quadraticBezierTo(
          cx - step * .5,
          s.height - peak,
          cx,
          s.height - peak,
        )
        ..quadraticBezierTo(
          cx + step * .5,
          s.height - peak,
          cx + step * 1.6,
          s.height,
        )
        ..close();
      final c = m == null ? const Color(0xFFD9D4DE) : Brand.mood(m);
      canvas.drawShadow(path, Colors.black, 3, false);
      canvas.drawPath(
        path,
        Paint()..color = Color.lerp(c, Colors.white, i == picked ? 0 : .35)!,
      );
    }
  }

  @override
  bool shouldRepaint(_HillsPainter old) =>
      old.picked != picked || old.mood.toString() != mood.toString();
}

// ───────────────────────── Mood blocks ─────────────────────────

/// This month as isometric blocks, one per day, taller for a better mood.
/// A tap on a day lifts its block and shows the first line of that page.
class MoodBlocks extends StatefulWidget {
  const MoodBlocks({super.key, required this.entries, required this.today});
  final List<EntryRow> entries;
  final DateTime today;

  static const blocksKey = ValueKey('review.blocks');

  @override
  State<MoodBlocks> createState() => _MoodBlocksState();
}

class _MoodBlocksState extends State<MoodBlocks> {
  int? _day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final t = widget.today;
    final n = DateUtils.getDaysInMonth(t.year, t.month);
    final byDay = <int, EntryRow>{};
    for (final e in widget.entries) {
      final d = _day0(e.localDate);
      if (d.year == t.year && d.month == t.month) {
        byDay.putIfAbsent(d.day, () => e);
      }
    }
    final picked = _day == null ? null : byDay[_day];
    return Column(
      key: MoodBlocks.blocksKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            const cols = 7;
            final cell = w / (cols + 2.5);
            final rows = ((n + _offset(t)) / cols).ceil();
            final h = rows * cell * .58 + cell * 2.4;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) {
                final hit = _hit(d.localPosition, cell, t, n);
                if (hit != null) setState(() => _day = hit);
              },
              child: Semantics(
                label: l10n.reviewBlocksLabel(byDay.length),
                child: CustomPaint(
                  size: Size(w, h),
                  painter: _BlocksPainter(
                    byDay: {for (final e in byDay.entries) e.key: e.value.mood},
                    days: n,
                    offset: _offset(t),
                    cell: cell,
                    lifted: _day,
                  ),
                ),
              ),
            );
          },
        ),
        Text(
          _day == null
              ? l10n.reviewBlocksHint
              : picked == null
              ? l10n.reviewBlocksEmpty
              : firstLine(picked),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }

  static DateTime _day0(String key) => _dateOf(key);

  /// Monday-first offset of the 1st.
  static int _offset(DateTime t) => DateTime(t.year, t.month).weekday - 1;

  static Offset _origin(double cell) => Offset(cell * 1.2, cell * 1.6);

  /// Iso position of a grid cell's top face centre.
  static Offset _iso(int col, int row, double cell) =>
      _origin(cell) + Offset(col * cell + row * cell * .3, row * cell * .58);

  int? _hit(Offset p, double cell, DateTime t, int n) {
    final off = _offset(t);
    for (var d = 1; d <= n; d++) {
      final i = d - 1 + off;
      final c = _iso(i % 7, i ~/ 7, cell);
      if ((p - c).distance < cell * .55) return d;
    }
    return null;
  }
}

class _BlocksPainter extends CustomPainter {
  _BlocksPainter({
    required this.byDay,
    required this.days,
    required this.offset,
    required this.cell,
    required this.lifted,
  });
  final Map<int, int> byDay;
  final int days;
  final int offset;
  final double cell;
  final int? lifted;

  @override
  void paint(Canvas canvas, Size s) {
    for (var d = 1; d <= days; d++) {
      final i = d - 1 + offset;
      final top = _MoodBlocksState._iso(i % 7, i ~/ 7, cell);
      final m = byDay[d];
      final hgt =
          (m == null ? .12 : .2 + .14 * m) * cell +
          (d == lifted ? cell * .35 : 0);
      final c = m == null ? const Color(0xFFE4E0EA) : Brand.mood(m);
      final w = cell * .42, dz = cell * .22;
      final t = top - Offset(0, hgt);
      final topFace = Path()
        ..moveTo(t.dx - w, t.dy)
        ..lineTo(t.dx, t.dy - dz)
        ..lineTo(t.dx + w, t.dy)
        ..lineTo(t.dx, t.dy + dz)
        ..close();
      final left = Path()
        ..moveTo(t.dx - w, t.dy)
        ..lineTo(t.dx, t.dy + dz)
        ..lineTo(t.dx, t.dy + dz + hgt)
        ..lineTo(t.dx - w, t.dy + hgt)
        ..close();
      final right = Path()
        ..moveTo(t.dx + w, t.dy)
        ..lineTo(t.dx, t.dy + dz)
        ..lineTo(t.dx, t.dy + dz + hgt)
        ..lineTo(t.dx + w, t.dy + hgt)
        ..close();
      canvas.drawPath(left, Paint()..color = Color.lerp(c, Colors.black, .18)!);
      canvas.drawPath(
        right,
        Paint()..color = Color.lerp(c, Colors.black, .32)!,
      );
      canvas.drawPath(
        topFace,
        Paint()..color = Color.lerp(c, Colors.white, .12)!,
      );
    }
  }

  @override
  bool shouldRepaint(_BlocksPainter old) =>
      old.lifted != lifted ||
      old.cell != cell ||
      old.byDay.length != byDay.length;
}

// ───────────────────────── 12-month ring ─────────────────────────

/// The twelve months of this year as pages around a drum; swipe turns it and
/// it settles on one month (snap). Each page shows pages written and a strip
/// of mood colours.
class MonthRing extends StatefulWidget {
  const MonthRing({super.key, required this.entries, required this.today});
  final List<EntryRow> entries;
  final DateTime today;

  static const ringKey = ValueKey('review.ring');

  @override
  State<MonthRing> createState() => _MonthRingState();
}

class _MonthRingState extends State<MonthRing> {
  late final PageController _pages = PageController(
    initialPage: widget.today.month - 1,
    viewportFraction: .42,
  );

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final y = widget.today.year;
    final byMonth = List.generate(12, (_) => <int>[]);
    for (final e in widget.entries) {
      final d = _dateOf(e.localDate);
      if (d.year == y) byMonth[d.month - 1].add(e.mood);
    }
    return SizedBox(
      key: MonthRing.ringKey,
      height: 150,
      child: PageView.builder(
        controller: _pages,
        itemCount: 12,
        itemBuilder: (context, i) => AnimatedBuilder(
          animation: _pages,
          builder: (context, child) {
            final page = _pages.hasClients && _pages.position.haveDimensions
                ? _pages.page ?? i.toDouble()
                : (widget.today.month - 1).toDouble();
            final d = (i - page).clamp(-2.0, 2.0);
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .0018)
                ..rotateY(-d * math.pi / 5)
                ..scaleByDouble(1 - d.abs() * .08, 1 - d.abs() * .08, 1, 1),
              child: Opacity(
                opacity: (1 - d.abs() * .3).clamp(.3, 1),
                child: child,
              ),
            );
          },
          child: _MonthPage(
            name: DateFormat.MMMM().format(DateTime(y, i + 1)),
            moods: byMonth[i],
            label: l10n.reviewMonthPages(byMonth[i].length),
          ),
        ),
      ),
    );
  }
}

class _MonthPage extends StatelessWidget {
  const _MonthPage({
    required this.name,
    required this.moods,
    required this.label,
  });
  final String name;
  final List<int> moods;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF2),
        borderRadius: BorderRadius.circular(10),
        boxShadow: Brand.pageShadow(false),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(
              fontFamily: handFont,
              fontWeight: FontWeight.w600,
              fontSize: 24,
              color: Color(0xFF3A2E40),
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: const Color(0xFF5A4E60),
            ),
          ),
          const Spacer(),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 10,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: moods.isEmpty
                      ? [
                          const Expanded(
                            child: ColoredBox(color: Color(0xFFE9E4EF)),
                          ),
                        ]
                      : [
                          for (final m in moods)
                            Expanded(child: ColoredBox(color: Brand.mood(m))),
                        ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// History in a paper style: the bookshelf and the keepsake drawer.
class HistoryPaperHeader extends StatefulWidget {
  const HistoryPaperHeader({
    super.key,
    required this.entries,
    required this.onOpenEntry,
    this.bullet = false,
    this.today,
  });
  final EntryReader entries;
  final void Function(String entryId) onOpenEntry;

  /// CR-039: the Bullet style opens on this week's spread.
  final bool bullet;
  final DateTime? today;

  @override
  State<HistoryPaperHeader> createState() => _HistoryPaperHeaderState();
}

class _HistoryPaperHeaderState extends State<HistoryPaperHeader> {
  late final Stream<List<EntryRow>> _live = widget.entries.watchLive();
  late final Stream<List<({EntryRow entry, String kind})>> _kept = widget
      .entries
      .watchKept();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.bullet)
        StreamBuilder<List<EntryRow>>(
          stream: _live,
          builder: (context, snap) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: WeekSpread(
              entries: snap.data ?? const [],
              today: widget.today ?? DateTime.now(),
              onOpenEntry: widget.onOpenEntry,
            ),
          ),
        ),
      StreamBuilder<List<EntryRow>>(
        stream: _live,
        builder: (context, snap) => Bookshelf(entries: snap.data ?? const []),
      ),
      const SizedBox(height: 16),
      StreamBuilder<List<({EntryRow entry, String kind})>>(
        stream: _kept,
        builder: (context, snap) => KeepsakeDrawer(
          items: [
            for (final k
                in snap.data ?? const <({EntryRow entry, String kind})>[])
              Keepsake(entry: k.entry, kind: k.kind),
          ],
          onOpenEntry: widget.onOpenEntry,
        ),
      ),
    ],
  );
}
