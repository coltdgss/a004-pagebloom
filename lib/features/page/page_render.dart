// © 2026 G-SS CO.,LTD
// A004-T-014 SCR-09 ITEM-02/06: the read-only page, shared by Page view and export.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/db/app_database.dart';
import '../../data/media/media_store.dart';
import '../../data/page_blocks.dart';
import '../../data/repos/entry_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../editor/list_markers.dart';
import '../editor/sticker_layer.dart' show PlacedSticker;
import '../photos/free_photo.dart';
import '../ink/ink_canvas.dart';
import '../ink/page_pen_layer.dart' show PageInkPainter;
import '../insights/mood.dart';
import '../photos/photo_grid.dart';
import '../stickers/sticker_picker.dart';
import '../templates/frames.dart';
import '../templates/template_catalog.dart';

/// Everything one page needs to draw, read once from TBL-01/02.
class PageData {
  const PageData({
    required this.entry,
    required this.blocks,
    this.voiceMs = const {},
    this.photos = const {},
    this.scans = const {},
    this.stickers = const [],
    this.pen = const [],
  });

  final EntryRow entry;
  final List<PageBlock> blocks;

  /// media_item id → voice length.
  final Map<String, int> voiceMs;

  /// media_item id → decrypted photo or scan (memory only, never written out).
  final Map<String, Uint8List> photos;

  /// media ids of scanned paper pages (labelled "Scan · date", FN-03).
  final Set<String> scans;
  final List<StickerPlacement> stickers;

  /// CR-023 page pen layer (page widths, from the Editor's page top).
  final List<InkStroke> pen;

  /// Null when the page is gone or in Trash.
  static Future<PageData?> load(
    EntryReader reader,
    String id, {
    MediaStore? media,
  }) async {
    final e = await reader.byId(id);
    if (e == null || e.deletedAt != null) return null;
    final rows = await reader.media(id);
    final photos = <String, Uint8List>{};
    if (media != null) {
      for (final m in rows.where((m) => m.kind != 'voice')) {
        try {
          photos[m.id] = await media.read(m.fileName);
        } on Object {
          // A missing or damaged photo is left out of the page.
        }
      }
    }
    return PageData(
      entry: e,
      blocks: PageBlocks.load(
        blocksJson: e.blocksJson,
        body: e.body,
        media: [for (final m in rows) (id: m.id, kind: m.kind)],
      ),
      voiceMs: {
        for (final m in rows)
          if (m.kind == 'voice') m.id: m.durationMs ?? 0,
      },
      photos: photos,
      scans: {
        for (final m in rows)
          if (m.kind == 'scan') m.id,
      },
      stickers: StickerPlacement.decode(e.stickerJson),
      pen: PageBlocks.decodePen(e.blocksJson),
    );
  }
}

/// "0:32" for a voice note.
String voiceLength(int ms) {
  final s = (ms / 1000).round();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// The page as saved: frame and colour (Personal), mood chip and date, blocks
/// and stickers. Voice notes show as "voice 0:32" (AC FN07-02).
class PageRender extends StatelessWidget {
  const PageRender({super.key, required this.data});
  final PageData data;

  static const voiceKey = ValueKey('page.voice');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final e = data.entry;
    final personal = e.mode != 'work';
    final frame = personal ? frameById(e.frameId) : null;
    final colour = personal ? colourById(e.colour) : null;
    final light = theme.brightness == Brightness.light;
    final paper = colour?.color ?? frame?.base ?? theme.colorScheme.surface;
    final ink =
        colour?.onColor ??
        frame?.onColor ??
        (light ? Brand.navy : theme.colorScheme.onSurface);
    final text = theme.textTheme.apply(bodyColor: ink, displayColor: ink);
    final ml = MaterialLocalizations.of(context);
    final when = e.createdAt.toLocal();
    final date = [
      ml.formatFullDate(when),
      ml.formatTimeOfDay(TimeOfDay.fromDateTime(when)),
    ].join(' · ');
    final mood = Brand.mood(e.mood);

    Widget body(double w) {
      // A framed page is at least 3:4 so the art keeps its proportions, and
      // the text sits inside the frame's content area.
      final h0 = w * 4 / 3;
      final i = frame?.contentInsets;
      final pad = i == null
          ? const EdgeInsets.fromLTRB(20, 20, 20, 24)
          : EdgeInsets.fromLTRB(
              w * i.left,
              h0 * i.top,
              w * i.right,
              h0 * i.bottom,
            );
      // Stickers are placed in the Editor relative to the top of its page,
      // which starts with the blocks (the mood and date sit above it there).
      // So here they are placed relative to the blocks too, below the mood
      // chip and date, never on top of them. editorTop matches the Editor's
      // own top padding (EditorScreen._contentPadding).
      final editorTop = i == null ? 4.0 : h0 * i.top;
      double top(StickerPlacement s) => s.y * w - editorTop - 48 * s.scale;
      var low = 0.0;
      for (final s in data.stickers) {
        final bottom = top(s) + 96 * s.scale;
        if (bottom > low) low = bottom;
      }
      for (final s in data.pen) {
        for (final p in s.points) {
          final bottom = p.y * w - editorTop + 8;
          if (bottom > low) low = bottom;
        }
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(pad.left, pad.top, pad.right, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ITEM-SCR09-06: same chip as Today, colour + word (RULE-01).
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(mood.withValues(alpha: .28), paper),
                    border: Border.all(color: mood),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: mood,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        moodWord(l10n, e.mode, e.mood),
                        style: text.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(date, style: text.titleMedium),
              ],
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox(height: low),
              // Ruled frames: rules from the top of the text, one under
              // each line, as in the Editor (Android check 13/12).
              if (frame?.ruleGap(w) case final gap?)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  // Under all the text however long, and one page more so a
                  // short page is ruled to its bottom; the card clips the rest.
                  bottom: -w * 4 / 3,
                  child: CustomPaint(
                    painter: RulesPainter(
                      gap,
                      fontSize: text.bodyLarge?.fontSize ?? 16,
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  pad.left,
                  0,
                  pad.right,
                  pad.bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ..._blocks(
                      context,
                      l10n,
                      frame?.ruleGap(w) == null
                          ? text
                          : text.copyWith(
                              bodyLarge: ruledStyle(
                                text.bodyLarge,
                                frame!.ruleGap(w),
                              ),
                            ),
                      ink,
                      rule: frame?.ruleGap(w),
                    ),
                  ],
                ),
              ),
              // The pen layer uses the same page top as the stickers.
              if (data.pen.isNotEmpty)
                Positioned(
                  left: 0,
                  top: -editorTop,
                  width: w,
                  height: math.max(low + editorTop, w),
                  child: Semantics(
                    container: true,
                    label: l10n.penLayer(data.pen.length),
                    child: CustomPaint(painter: PageInkPainter(data.pen, ink)),
                  ),
                ),
              for (final s in data.stickers)
                Positioned(
                  left: s.x * w - 48 * s.scale,
                  top: top(s),
                  width: 96 * s.scale,
                  height: 96 * s.scale,
                  child: Transform.rotate(
                    angle: s.rotation,
                    child: PlacedSticker(
                      flipped: s.flipped,
                      child: switch (freePhotoMedia(s.stickerId)) {
                        final m? => FreePhotoView(bytes: data.photos[m]),
                        null => stickerArt(s.stickerId),
                      },
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
    }

    return ClipRRect(
      borderRadius: Brand.signature(20),
      child: Stack(
        children: [
          Positioned.fill(
            child: frame != null
                ? CustomPaint(
                    painter: FramePainter(
                      frame,
                      base: colour?.color,
                      rules: false,
                    ),
                  )
                : ColoredBox(color: paper),
          ),
          LayoutBuilder(
            builder: (context, c) => ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: c.maxWidth,
                minHeight: frame == null ? 0 : c.maxWidth * 4 / 3,
              ),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: ink),
                child: IconTheme.merge(
                  data: IconThemeData(color: ink),
                  child: body(c.maxWidth),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// All blocks in order; photos next to each other share one collage
  /// (T-011), the same as in the editor.
  Iterable<Widget> _blocks(
    BuildContext context,
    AppLocalizations l10n,
    TextTheme text,
    Color ink, {
    double? rule,
  }) sync* {
    final blocks = data.blocks;
    for (var i = 0; i < blocks.length; i++) {
      if (blocks[i].kind != BlockKind.photo) {
        yield* _block(context, l10n, text, ink, blocks[i], rule: rule);
        continue;
      }
      final run = <Uint8List>[];
      final captions = <String?>[];
      final scanTag = l10n.scanTag(
        MaterialLocalizations.of(context)
            .formatShortMonthDay(data.entry.createdAt.toLocal()),
      );
      // CR-043: photos placed freely on the page are drawn with the
      // stickers, not in the collage.
      final free = freePhotoIds(data.stickers.map((s) => s.stickerId));
      while (i < blocks.length && blocks[i].kind == BlockKind.photo) {
        final id = blocks[i].mediaId;
        final bytes = free.contains(id) ? null : data.photos[id];
        if (bytes != null) {
          run.add(bytes);
          captions.add(data.scans.contains(id) ? scanTag : null);
        }
        i++;
      }
      i--;
      for (var k = 0; k < run.length; k += 6) {
        final end = math.min(k + 6, run.length);
        yield PhotoGrid(
          photos: run.sublist(k, end),
          captions: captions.sublist(k, end),
        );
        yield SizedBox(height: rule ?? 12);
      }
    }
  }

  Iterable<Widget> _block(
    BuildContext context,
    AppLocalizations l10n,
    TextTheme text,
    Color ink,
    PageBlock b, {
    double? rule,
  }) sync* {
    // On ruled pages a paragraph gap is one whole line, so the next
    // paragraph still sits on the rules.
    final gap = SizedBox(height: rule ?? 12);
    switch (b.kind) {
      case BlockKind.text:
        if (b.text.trim().isEmpty) return;
        yield Text(b.text, style: text.bodyLarge);
        yield gap;
      case BlockKind.heading:
        if (b.text.trim().isEmpty) return;
        yield Text(
          b.text,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        );
        yield const SizedBox(height: 4);
      case BlockKind.quote:
        if (b.text.trim().isEmpty) return;
        yield Container(
          padding: const EdgeInsets.only(left: 12),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: ink, width: 3)),
          ),
          child: Text(
            b.text,
            style: text.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
          ),
        );
        yield gap;
      case BlockKind.checklist:
        final items = b.items.where((i) => i.text.trim().isNotEmpty);
        if (items.isEmpty) return;
        for (final i in items) {
          yield Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.only(top: 3, right: 10),
                  decoration: BoxDecoration(
                    color: i.done ? Brand.mint : null,
                    border: Border.all(color: ink, width: 1.5),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                Expanded(
                  child: Text(
                    i.text,
                    style: text.bodyLarge?.copyWith(
                      decoration: i.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        yield const SizedBox(height: 6);
      case BlockKind.bullets:
      case BlockKind.numbers:
        // CR-036: bullet icons and numbers as the writer chose them.
        final lines = [
          for (final i in b.items)
            if (i.text.trim().isNotEmpty) i.text.trim(),
        ];
        if (lines.isEmpty) return;
        final marker = ListMarker.fromId(b.marker);
        for (final (n, t) in lines.indexed) {
          yield Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 32,
                  child: b.kind == BlockKind.bullets
                      ? Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: MarkerIcon(marker, size: 18),
                        )
                      : Text(
                          '${n + 1}.',
                          style: text.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
                Expanded(child: Text(t, style: text.bodyLarge)),
              ],
            ),
          );
        }
        yield const SizedBox(height: 6);
      case BlockKind.divider:
        yield Divider(color: ink.withValues(alpha: .4), height: 24);
      case BlockKind.voice:
        final ms = data.voiceMs[b.mediaId] ?? 0;
        yield Container(
          key: voiceKey,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: ink.withValues(alpha: .5)),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GlyphIcon(GssGlyph.mic, size: 18),
              const SizedBox(width: 6),
              Text(l10n.pageVoiceNote(voiceLength(ms)), style: text.labelLarge),
            ],
          ),
        );
        yield gap;
      case BlockKind.photo:
        return; // laid out by [_blocks] as a collage
      case BlockKind.ink:
        if (b.strokes.isEmpty) return;
        yield InkView(strokes: b.strokes, ink: ink);
        yield gap;
      case BlockKind.mood:
        return; // the mood chip at the top already shows it
    }
  }
}
