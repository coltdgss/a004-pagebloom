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

/// One placed piece (isometric room). Floor pieces: [x], [y] are the
/// centre of the footprint on the floor (u along the right wall, v along the
/// left wall, 0..1). Wall pieces: [x] runs along both walls (0 = front end of
/// the left wall, .5 = the corner, 1 = front end of the right wall) and [y]
/// is the height of the centre (0 = top, 1 = floor). [size]: 0 small,
/// 1 normal, 2 big. [flipped]: floor pieces turn to face the other wall.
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

  /// Wall height in floor units (the floor side is 1).
  static const wallHeight = .8;

  /// Store format: 1 was the front view (replaced 2026-12-31).
  static const version = 2;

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
    'v': version,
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
      if (m is! Map || m['v'] != version) return starter(RoomStart.home);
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

  /// Keeps a piece where it belongs: floor pieces inside the floor, wall
  /// pieces on one wall (never across the corner) and below the top.
  static RoomPiece place(RoomPiece p) {
    final f = furnitureById(p.id);
    if (f == null) return p;
    final sc = const [.78, 1.0, 1.28][p.size.clamp(0, 2)];
    double fit(double v, double lo, double hi) =>
        lo > hi ? (lo + hi) / 2 : v.clamp(lo, hi);
    switch (f.zone) {
      case RoomZone.floor:
        final (fu, fv) = p.flipped ? (f.depth, f.width) : (f.width, f.depth);
        final hu = fu * sc / 2, hv = fv * sc / 2;
        return p.copyWith(x: fit(p.x, hu, 1 - hu), y: fit(p.y, hv, 1 - hv));
      case RoomZone.wall:
        // One wall is .5 of x; its screen length is sqrt(1.25) floor units.
        final hs = f.width * sc / 4 + .005;
        final x = p.x < .5 ? fit(p.x, hs, .5 - hs) : fit(p.x, .5 + hs, 1 - hs);
        final hh =
            f.width * sc * f.aspect * 1.118 / (wallHeight * .92) / 2 + .02;
        return p.copyWith(x: x, y: fit(p.y, hh, 1 - hh));
    }
  }

  /// The three starts, each with its own colours and a few pieces.
  static RoomLayout starter(RoomStart s) => switch (s) {
    RoomStart.home => RoomLayout(
      start: RoomStart.home,
      wall: 0,
      floor: 0,
      pieces: _placed(const [
        RoomPiece('picture', x: .16, y: .42),
        RoomPiece('wallShelf', x: .34, y: .36),
        RoomPiece('window', x: .72, y: .4),
        RoomPiece('rug', x: .55, y: .58),
        RoomPiece('sofa', x: .52, y: .12),
        RoomPiece('floorLamp', x: .08, y: .08),
        RoomPiece('plant', x: .92, y: .08),
        RoomPiece('bookshelf', x: .06, y: .62, flipped: true),
        RoomPiece('coffeeTable', x: .52, y: .45),
        RoomPiece('armchair', x: .86, y: .55, flipped: true),
      ]),
    ),
    RoomStart.classroom => RoomLayout(
      start: RoomStart.classroom,
      wall: 2,
      floor: 2,
      pieces: _placed(const [
        RoomPiece('clock', x: .12, y: .3),
        RoomPiece('worldMap', x: .3, y: .45),
        RoomPiece('blackboard', x: .74, y: .42),
        RoomPiece('lockers', x: .06, y: .72, flipped: true),
        RoomPiece('globe', x: .1, y: .1),
        RoomPiece('teacherDesk', x: .55, y: .2),
        RoomPiece('schoolDesk', x: .42, y: .58),
        RoomPiece('schoolDesk', x: .74, y: .58),
        RoomPiece('schoolDesk', x: .42, y: .84),
        RoomPiece('schoolDesk', x: .74, y: .84),
      ]),
    ),
    RoomStart.workspace => RoomLayout(
      start: RoomStart.workspace,
      wall: 3,
      floor: 3,
      pieces: _placed(const [
        RoomPiece('corkBoard', x: .3, y: .4),
        RoomPiece('whiteboard', x: .64, y: .4),
        RoomPiece('window', x: .88, y: .4),
        RoomPiece('bigPlant', x: .08, y: .08),
        RoomPiece('printer', x: .08, y: .5, flipped: true),
        RoomPiece('workDesk', x: .5, y: .1),
        RoomPiece('filingCabinet', x: .9, y: .12),
        RoomPiece('officeChair', x: .5, y: .28),
        RoomPiece('plant', x: .9, y: .9),
      ]),
    ),
  };

  static List<RoomPiece> _placed(List<RoomPiece> l) =>
      List.unmodifiable(l.map(place));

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
