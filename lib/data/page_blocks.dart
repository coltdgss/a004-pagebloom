// © 2026 G-SS CO.,LTD
import 'dart:convert';
import 'dart:math' as math;

import 'ink.dart';

export 'ink.dart';

/// CR-016 block kinds. Stored by [name]; never rename a value.
enum BlockKind {
  text,
  photo,
  voice,
  mood,
  checklist,
  quote,
  divider,
  heading,
  ink,

  /// CR-036 bullet list: lines in [PageBlock.items], icon in [PageBlock.marker].
  bullets,

  /// CR-036 numbered list: lines in [PageBlock.items].
  numbers,
}

/// One checklist line.
class CheckItem {
  const CheckItem(this.text, {this.done = false});
  final String text;
  final bool done;

  CheckItem copyWith({String? text, bool? done}) =>
      CheckItem(text ?? this.text, done: done ?? this.done);

  Map<String, Object?> toJson() => {'t': text, if (done) 'd': true};
  static CheckItem fromJson(Map<String, Object?> j) =>
      CheckItem(j['t'] as String? ?? '', done: j['d'] == true);

  @override
  bool operator ==(Object other) =>
      other is CheckItem && other.text == text && other.done == done;
  @override
  int get hashCode => Object.hash(text, done);
}

/// One block of a page (CR-016). Photo and voice blocks point at a media row.
class PageBlock {
  const PageBlock({
    required this.id,
    required this.kind,
    this.text = '',
    this.mediaId,
    this.items = const [],
    this.strokes = const [],
    this.marker,
  });

  final String id;
  final BlockKind kind;

  /// Text and quote content.
  final String text;

  /// TBL-02 media_item id for photo and voice blocks.
  final String? mediaId;

  /// Checklist lines.
  final List<CheckItem> items;

  /// Handwriting strokes (CR-019).
  final List<InkStroke> strokes;

  /// CR-036 bullet icon id (dot, heart, star, flower, cloud, sparkle, check,
  /// arrow); null = the user's default.
  final String? marker;

  /// Blocks whose lines live in [items].
  bool get isList =>
      kind == BlockKind.checklist ||
      kind == BlockKind.bullets ||
      kind == BlockKind.numbers;

  bool get isMedia => kind == BlockKind.photo || kind == BlockKind.voice;

  PageBlock copyWith({
    String? text,
    String? mediaId,
    List<CheckItem>? items,
    List<InkStroke>? strokes,
    String? marker,
    BlockKind? kind,
    String? id,
  }) => PageBlock(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    marker: marker ?? this.marker,
    text: text ?? this.text,
    mediaId: mediaId ?? this.mediaId,
    items: items ?? this.items,
    strokes: strokes ?? this.strokes,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'k': kind.name,
    if (text.isNotEmpty) 't': text,
    if (mediaId != null) 'm': mediaId,
    if (items.isNotEmpty) 'i': [for (final i in items) i.toJson()],
    if (strokes.isNotEmpty) 's': [for (final s in strokes) s.toJson()],
    if (marker != null) 'mk': marker,
  };

  /// Unknown kinds from a newer app version are kept as empty text blocks
  /// with the same id, so nothing crashes and the id stays stable.
  static PageBlock fromJson(Map<String, Object?> j) {
    final kind = BlockKind.values.where((k) => k.name == j['k']).firstOrNull;
    return PageBlock(
      id: j['id'] as String? ?? '',
      kind: kind ?? BlockKind.text,
      text: j['t'] as String? ?? '',
      mediaId: j['m'] as String?,
      marker: j['mk'] as String?,
      items: [
        for (final i in (j['i'] as List<Object?>? ?? const []))
          CheckItem.fromJson((i as Map).cast<String, Object?>()),
      ],
      strokes: [
        for (final s in (j['s'] as List<Object?>? ?? const []))
          InkStroke.fromJson((s as Map).cast<String, Object?>()),
      ],
    );
  }
}

/// The legacy media a page had before blocks (TBL-02 rows, in slot order).
typedef LegacyMedia = ({String id, String kind});

/// Block list codec and the rules that keep `entry.body` in step.
abstract final class PageBlocks {
  static const formatVersion = 1;

  /// [pen] is the CR-023 page pen layer: strokes over the whole page, x in
  /// page widths (0..1) and y from the page top in page widths, like
  /// stickers. It sits next to the blocks under its own key, so a reader
  /// that does not know it still reads the blocks unchanged.
  static String encode(
    List<PageBlock> blocks, {
    List<InkStroke> pen = const [],
  }) => jsonEncode({
    'v': formatVersion,
    'b': [for (final b in blocks) b.toJson()],
    if (pen.isNotEmpty) 'p': [for (final s in pen) s.toJson()],
  });

  /// The page pen layer of a stored page (empty for older pages or bad JSON).
  static List<InkStroke> decodePen(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      final j = jsonDecode(json);
      if (j is! Map) return const [];
      return [
        for (final s in (j['p'] as List<Object?>? ?? const []))
          InkStroke.fromJson((s as Map).cast<String, Object?>()),
      ];
    } on FormatException {
      return const [];
    }
  }

  static List<PageBlock> decode(String json) {
    final j = jsonDecode(json);
    if (j is! Map) return const [];
    return [
      for (final b in (j['b'] as List<Object?>? ?? const []))
        PageBlock.fromJson((b as Map).cast<String, Object?>()),
    ];
  }

  /// A page saved before CR-016: one text block with the body, then one block
  /// per photo, scan or voice item. Nothing is lost (NFR-MIG-01).
  static List<PageBlock> fromLegacy(String body, List<LegacyMedia> media) => [
    PageBlock(id: 'legacy-text', kind: BlockKind.text, text: body),
    for (final m in media)
      PageBlock(
        id: 'legacy-${m.id}',
        kind: m.kind == 'voice' ? BlockKind.voice : BlockKind.photo,
        mediaId: m.id,
      ),
  ];

  /// Blocks of a stored page: the saved list, or the legacy shape.
  static List<PageBlock> load({
    required String? blocksJson,
    required String body,
    required List<LegacyMedia> media,
  }) {
    if (blocksJson == null || blocksJson.isEmpty) {
      return fromLegacy(body, media);
    }
    return decode(blocksJson);
  }

  /// Plain text of a page, kept in `entry.body` so search, insights counts,
  /// text export and backup keep working. Text, quote and checklist only.
  static String plainText(List<PageBlock> blocks) {
    final parts = <String>[];
    for (final b in blocks) {
      switch (b.kind) {
        case BlockKind.text:
        case BlockKind.quote:
        case BlockKind.heading:
          if (b.text.trim().isNotEmpty) parts.add(b.text.trim());
        case BlockKind.checklist:
          final lines = [
            for (final i in b.items)
              if (i.text.trim().isNotEmpty) i.text.trim(),
          ];
          if (lines.isNotEmpty) parts.add(lines.join('\n'));
        case BlockKind.bullets:
        case BlockKind.numbers:
          final lines = [
            for (final i in b.items)
              if (i.text.trim().isNotEmpty) i.text.trim(),
          ];
          if (lines.isNotEmpty) {
            parts.add(
              [
                for (final (n, t) in lines.indexed)
                  b.kind == BlockKind.numbers ? '${n + 1}. $t' : '• $t',
              ].join('\n'),
            );
          }
        case BlockKind.photo:
        case BlockKind.voice:
        case BlockKind.mood:
        case BlockKind.ink:
        case BlockKind.divider:
          break;
      }
    }
    return parts.join('\n\n');
  }

  /// Moves the block at [from] to [to] (indexes in the list after removal,
  /// as Flutter's reorderable list reports them once adjusted).
  static List<PageBlock> move(List<PageBlock> blocks, int from, int to) {
    final out = [...blocks];
    final b = out.removeAt(from);
    out.insert(to.clamp(0, out.length), b);
    return out;
  }
}

/// One sticker on the free layer above the blocks (CR-016). [x] is a
/// fraction of the page width. [y] is the distance from the top of the page
/// in page widths (CR-022), so a sticker stays glued to the spot on the page
/// where it was put: it scrolls with the page and does not move when the
/// page grows, on every screen size.
class StickerPlacement {
  const StickerPlacement({
    required this.id,
    required this.stickerId,
    this.x = 0.5,
    this.y = 0.2,
    this.scale = 1,
    this.rotation = 0,
    this.flipped = false,
  });

  static const minScale = 0.5;
  static const maxScale = 3.0;

  /// Lowest point a sticker may sit, in page widths (a very long page).
  static const maxY = 40.0;

  /// Old placements (before CR-022) stored [y] as a fraction of a 3:4 page.
  static const legacyPageRatio = 4 / 3;

  final String id;
  final String stickerId;
  final double x;
  final double y;
  final double scale;

  /// Radians.
  final double rotation;

  /// CR-037: mirrored left to right.
  final bool flipped;

  StickerPlacement copyWith({
    double? x,
    double? y,
    double? scale,
    double? rotation,
    bool? flipped,
  }) => StickerPlacement(
    id: id,
    stickerId: stickerId,
    x: (x ?? this.x).clamp(0.0, 1.0),
    y: (y ?? this.y).clamp(0.0, maxY),
    scale: (scale ?? this.scale).clamp(minScale, maxScale),
    rotation: (rotation ?? this.rotation) % (2 * math.pi),
    flipped: flipped ?? this.flipped,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    's': stickerId,
    'x': x,
    'yw': y,
    'z': scale,
    'r': rotation,
    if (flipped) 'f': true,
  };

  static StickerPlacement fromJson(Map<String, Object?> j) => StickerPlacement(
    id: j['id'] as String? ?? '',
    stickerId: j['s'] as String? ?? '',
    x: (j['x'] as num?)?.toDouble() ?? 0.5,
    y:
        (j['yw'] as num?)?.toDouble() ??
        ((j['y'] as num?)?.toDouble() ?? 0.15) * legacyPageRatio,
    scale: (j['z'] as num?)?.toDouble() ?? 1,
    rotation: (j['r'] as num?)?.toDouble() ?? 0,
    flipped: j['f'] == true,
  );

  /// Stored in `entry.sticker_json` (TBL-01, existing column).
  static String encode(List<StickerPlacement> s) =>
      jsonEncode([for (final p in s) p.toJson()]);

  static List<StickerPlacement> decode(String? json) {
    if (json == null || json.isEmpty) return const [];
    final j = jsonDecode(json);
    if (j is! List) return const [];
    return [
      for (final p in j)
        if (p is Map) StickerPlacement.fromJson(p.cast<String, Object?>()),
    ];
  }
}
