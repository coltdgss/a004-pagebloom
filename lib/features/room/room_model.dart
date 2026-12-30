// © 2026 G-SS CO.,LTD
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repos/settings_repository.dart';
import 'room_furniture.dart';

/// A004-CR-056 ITEM-SCR13-24: the room the user builds and writes inside.
/// Stored on the phone only, TBL-07 `room.layout` (JSON, never sent).
enum RoomStart {
  home('home'),
  classroom('classroom'),
  workspace('workspace');

  const RoomStart(this.id);
  final String id;

  static RoomStart fromId(Object? id) =>
      values.firstWhere((s) => s.id == id, orElse: () => home);
}

/// Wall paints: warm cream, blush, sage, sky, slate, night ink.
const roomWalls = <Color>[
  Color(0xFFF1E4D0),
  Color(0xFFF2D9D3),
  Color(0xFFD9E6D2),
  Color(0xFFD5E2EE),
  Color(0xFFC9CED8),
  Color(0xFF3A4660),
];

/// Floors: oak, walnut, pale tile, grey carpet, tatami green.
const roomFloors = <Color>[
  Color(0xFFC79A69),
  Color(0xFF8A5E3C),
  Color(0xFFDCD6C9),
  Color(0xFF8E95A3),
  Color(0xFFC9C58E),
];

/// One placed piece. [x], [y]: the piece's centre as a share of the room's
/// width and height. [size]: 0 small, 1 normal, 2 big.
@immutable
class RoomPiece {
  const RoomPiece(
    this.id, {
    required this.x,
    required this.y,
    this.size = 1,
    this.flipped = false,
  });

  final String id;
  final double x;
  final double y;
  final int size;
  final bool flipped;

  RoomPiece copyWith({double? x, double? y, int? size, bool? flipped}) =>
      RoomPiece(
        id,
        x: x ?? this.x,
        y: y ?? this.y,
        size: size ?? this.size,
        flipped: flipped ?? this.flipped,
      );

  Map<String, Object> toJson() => {
    'id': id,
    'x': double.parse(x.toStringAsFixed(4)),
    'y': double.parse(y.toStringAsFixed(4)),
    's': size,
    'f': flipped,
  };

  @override
  bool operator ==(Object other) =>
      other is RoomPiece &&
      other.id == id &&
      other.x == x &&
      other.y == y &&
      other.size == size &&
      other.flipped == flipped;

  @override
  int get hashCode => Object.hash(id, x, y, size, flipped);
}

@immutable
class RoomLayout {
  const RoomLayout({
    required this.start,
    required this.wall,
    required this.floor,
    required this.pieces,
  });

  static const maxPieces = 40;

  /// Where the back wall meets the floor, as a share of the room height.
  static const horizon = .58;

  final RoomStart start;
  final int wall;
  final int floor;

  /// Back to front: later pieces are drawn over earlier ones.
  final List<RoomPiece> pieces;

  Color get wallColor => roomWalls[wall.clamp(0, roomWalls.length - 1)];
  Color get floorColor => roomFloors[floor.clamp(0, roomFloors.length - 1)];

  RoomLayout copyWith({int? wall, int? floor, List<RoomPiece>? pieces}) =>
      RoomLayout(
        start: start,
        wall: wall ?? this.wall,
        floor: floor ?? this.floor,
        pieces: pieces ?? this.pieces,
      );

  String encode() => jsonEncode({
    'v': 1,
    'start': start.id,
    'wall': wall,
    'floor': floor,
    'items': [for (final p in pieces) p.toJson()],
  });

  /// Bad or unknown data gives the Home start; unknown piece ids are skipped.
  static RoomLayout decode(String? raw) {
    if (raw == null) return starter(RoomStart.home);
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return starter(RoomStart.home);
      final items = <RoomPiece>[];
      for (final it in (m['items'] as List?) ?? const []) {
        if (it is! Map) continue;
        final id = it['id'];
        if (id is! String || furnitureById(id) == null) continue;
        final x = it['x'], y = it['y'], s = it['s'];
        if (x is! num || y is! num) continue;
        items.add(
          place(
            RoomPiece(
              id,
              x: x.toDouble(),
              y: y.toDouble(),
              size: s is int ? s.clamp(0, 2) : 1,
              flipped: it['f'] == true,
            ),
          ),
        );
        if (items.length >= maxPieces) break;
      }
      int pick(Object? v, int n) => v is int && v >= 0 && v < n ? v : 0;
      return RoomLayout(
        start: RoomStart.fromId(m['start']),
        wall: pick(m['wall'], roomWalls.length),
        floor: pick(m['floor'], roomFloors.length),
        pieces: List.unmodifiable(items),
      );
    } on FormatException {
      return starter(RoomStart.home);
    }
  }

  /// Keeps a piece where it belongs: wall pieces on the wall, floor pieces
  /// with their feet on the floor, everything inside the room.
  static RoomPiece place(RoomPiece p) {
    final f = furnitureById(p.id);
    final x = p.x.clamp(.04, .96);
    if (f == null) return p.copyWith(x: x, y: p.y.clamp(0, 1));
    final y = switch (f.zone) {
      RoomZone.wall => p.y.clamp(.06, horizon - .06),
      RoomZone.floor => p.y.clamp(horizon + .04, .97),
    };
    return p.copyWith(x: x, y: y);
  }

  /// The three starts, each with its own colours and a few pieces.
  static RoomLayout starter(RoomStart s) => switch (s) {
    RoomStart.home => const RoomLayout(
      start: RoomStart.home,
      wall: 0,
      floor: 0,
      pieces: [
        RoomPiece('window', x: .5, y: .26),
        RoomPiece('picture', x: .2, y: .24),
        RoomPiece('wallShelf', x: .8, y: .3),
        RoomPiece('rug', x: .5, y: .86),
        RoomPiece('floorLamp', x: .14, y: .74),
        RoomPiece('sofa', x: .5, y: .76),
        RoomPiece('plant', x: .87, y: .8),
        RoomPiece('coffeeTable', x: .5, y: .9),
      ],
    ),
    RoomStart.classroom => const RoomLayout(
      start: RoomStart.classroom,
      wall: 2,
      floor: 2,
      pieces: [
        RoomPiece('blackboard', x: .45, y: .26),
        RoomPiece('clock', x: .86, y: .16),
        RoomPiece('worldMap', x: .85, y: .38),
        RoomPiece('globe', x: .86, y: .72),
        RoomPiece('teacherDesk', x: .25, y: .72),
        RoomPiece('schoolDesk', x: .38, y: .88),
        RoomPiece('schoolDesk', x: .72, y: .88),
      ],
    ),
    RoomStart.workspace => const RoomLayout(
      start: RoomStart.workspace,
      wall: 3,
      floor: 3,
      pieces: [
        RoomPiece('whiteboard', x: .32, y: .26),
        RoomPiece('window', x: .76, y: .26),
        RoomPiece('bigPlant', x: .1, y: .74),
        RoomPiece('filingCabinet', x: .87, y: .74),
        RoomPiece('workDesk', x: .48, y: .78),
        RoomPiece('officeChair', x: .52, y: .9),
      ],
    ),
  };

  @override
  bool operator ==(Object other) =>
      other is RoomLayout &&
      other.start == start &&
      other.wall == wall &&
      other.floor == floor &&
      listEquals(other.pieces, pieces);

  @override
  int get hashCode => Object.hash(start, wall, floor, Object.hashAll(pieces));
}

/// The room the whole app shows; the builder writes it, the page reads it.
abstract final class MyRoom {
  static const key = 'room.layout';

  static final layout = ValueNotifier<RoomLayout>(
    RoomLayout.starter(RoomStart.home),
  );

  /// True once the user opened the builder (or a layout is stored).
  static bool arranged = false;

  static Future<void> load(SettingsRepository settings) async {
    final raw = await settings.read(key);
    arranged = raw != null;
    layout.value = RoomLayout.decode(raw);
  }

  static Future<void> save(SettingsRepository settings, RoomLayout l) async {
    layout.value = l;
    arranged = true;
    await settings.write(key, l.encode());
  }
}
