// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/glyphs.dart';
import 'room_furniture.dart';
import 'room_model.dart';
import 'room_painter.dart';

/// A004-CR-056 ITEM-SCR13-24: build My room from furniture. Every change is
/// saved at once (TBL-07 room.layout); Undo walks back one step at a time.
class RoomBuilderScreen extends StatefulWidget {
  const RoomBuilderScreen({super.key, required this.settings});

  final SettingsRepository settings;

  static const canvasKey = ValueKey('room.canvas');
  static const undoKey = ValueKey('room.undo');
  static const flipKey = ValueKey('room.flip');
  static const sizeKey = ValueKey('room.size');
  static const removeKey = ValueKey('room.remove');
  static const hintKey = ValueKey('room.hint');
  static ValueKey<String> startKey(String id) => ValueKey('room.start.$id');
  static ValueKey<String> wallKey(int i) => ValueKey('room.wall.$i');
  static ValueKey<String> floorKey(int i) => ValueKey('room.floor.$i');
  static ValueKey<String> shelfKey(String id) => ValueKey('room.shelf.$id');
  static ValueKey<String> pieceKey(String id) => ValueKey('room.piece.$id');
  static const lookColourKey = ValueKey('room.look.colour');
  static const lookLineKey = ValueKey('room.look.line');
  static const moveKey = ValueKey('room.move');
  static const eraserKey = ValueKey('room.eraser');
  static ValueKey<String> crayonKey(int i) => ValueKey('room.crayon.$i');
  static ValueKey<String> recentKey(String id) => ValueKey('room.recent.$id');
  static const anotherKey = ValueKey('room.another');

  static Future<void> open(BuildContext context, SettingsRepository s) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => RoomBuilderScreen(settings: s)),
      );

  @override
  State<RoomBuilderScreen> createState() => _RoomBuilderScreenState();
}

class _RoomBuilderScreenState extends State<RoomBuilderScreen> {
  late RoomLayout _room = MyRoom.layout.value;
  final _undo = <RoomLayout>[];
  int? _selected;

  /// CR-060: the tray opens on the tab that fits the room's start.
  late RoomShelf _shelf = shelfFor(_room.start);

  /// Line art (CR-057): the crayon in hand, [eraser] for the eraser; a tap
  /// on the room then colours instead of selecting.
  static const eraser = -1;
  int? _crayon;

  /// While a finger drags a piece: the layout before the drag.
  RoomLayout? _dragFrom;
  Size _canvas = Size.zero;

  @override
  void initState() {
    super.initState();
    // Opening the builder counts as arranging: the starter room is saved.
    if (!MyRoom.arranged) MyRoom.save(widget.settings, _room);
  }

  void _commit(RoomLayout next, {RoomLayout? from}) {
    final before = from ?? _room;
    if (next == before) return;
    setState(() {
      _undo.add(before);
      if (_undo.length > 50) _undo.removeAt(0);
      _room = next;
    });
    MyRoom.save(widget.settings, next);
  }

  void _undoStep() {
    if (_undo.isEmpty) return;
    final prev = _undo.removeLast();
    setState(() {
      _room = prev;
      _selected = null;
    });
    MyRoom.save(widget.settings, prev);
  }

  void _add(Furniture f) {
    final l10n = AppLocalizations.of(context);
    if (_room.pieces.length >= RoomLayout.maxPieces) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(l10n.roomFull(RoomLayout.maxPieces)),
          ),
        );
      return;
    }
    final n = _room.pieces.length;
    final dx = ((n % 5) - 2) * .07;
    final p = RoomLayout.place(
      RoomPiece(f.id, x: .5 + dx, y: f.zone == RoomZone.wall ? .28 : .86),
    );
    _commit(_room.copyWith(pieces: List.unmodifiable([..._room.pieces, p])));
    setState(() => _selected = _room.pieces.length - 1);
    MyRoom.noteRecent(widget.settings, f.id);
  }

  /// CR-060: the same piece again, just beside the selected one.
  void _another([int? at]) {
    final i = at ?? _selected;
    if (i == null || i >= _room.pieces.length) return;
    if (_room.pieces.length >= RoomLayout.maxPieces) {
      _add(furnitureById(_room.pieces[i].id)!);
      return;
    }
    final src = _room.pieces[i];
    final dx = src.x > .8 ? -.08 : .08;
    final p = RoomLayout.place(src.copyWith(x: src.x + dx));
    _commit(_room.copyWith(pieces: List.unmodifiable([..._room.pieces, p])));
    setState(() => _selected = _room.pieces.length - 1);
    MyRoom.noteRecent(widget.settings, src.id);
  }

  void _changeSelected(RoomPiece Function(RoomPiece) f) {
    final i = _selected;
    if (i == null || i >= _room.pieces.length) return;
    final list = [..._room.pieces];
    list[i] = RoomLayout.place(f(list[i]));
    _commit(_room.copyWith(pieces: List.unmodifiable(list)));
  }

  void _remove() {
    final i = _selected;
    if (i == null || i >= _room.pieces.length) return;
    final list = [..._room.pieces]..removeAt(i);
    setState(() => _selected = null);
    _commit(_room.copyWith(pieces: List.unmodifiable(list)));
  }

  void _start(RoomStart s) {
    final l10n = AppLocalizations.of(context);
    final before = _room;
    setState(() {
      _selected = null;
      _shelf = shelfFor(s);
    });
    // A new start keeps the style; its crayons start over.
    _commit(RoomLayout.starter(s).withLook(lineArt: before.lineArt));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          // Toasts with an action stay 10 s (UI KB v7.23 rule).
          duration: const Duration(seconds: 10),
          persist: false,
          content: Text(l10n.roomStartSet(_startName(l10n, s))),
          action: SnackBarAction(
            label: l10n.roomUndo,
            onPressed: () {
              if (!mounted) return;
              _commit(before);
            },
          ),
        ),
      );
  }

  // ---- gestures on the canvas ---------------------------------------------
  void _tap(TapUpDetails d) {
    final crayon = _room.lineArt ? _crayon : null;
    final i = roomHit(_room, _canvas, d.localPosition);
    if (crayon == null) {
      setState(() => _selected = i);
      return;
    }
    final t = crayon == eraser ? null : crayon;
    if (i != null) {
      final list = [..._room.pieces];
      list[i] = list[i].withTint(t);
      _commit(_room.copyWith(pieces: List.unmodifiable(list)));
      return;
    }
    final part = roomPartAt(_canvas, d.localPosition, inside: true);
    if (part != null) _commit(_room.withPartTint(part, t));
  }

  void _longPress(LongPressStartDetails d) {
    if (_room.lineArt && _crayon != null) return;
    final i = roomHit(_room, _canvas, d.localPosition);
    if (i != null) _another(i);
  }

  void _look(bool line) {
    setState(() {
      _selected = null;
      _crayon = null;
    });
    _commit(_room.withLook(lineArt: line));
  }

  void _dragStart(DragStartDetails d) {
    final i = roomHit(_room, _canvas, d.localPosition);
    setState(() => _selected = i);
    _dragFrom = i == null ? null : _room;
  }

  void _dragMove(DragUpdateDetails d) {
    final i = _selected;
    if (_dragFrom == null || i == null) return;
    final list = [..._room.pieces];
    list[i] = roomDrag(list[i], d.delta, _canvas, inside: _room.lineArt);
    setState(() => _room = _room.copyWith(pieces: List.unmodifiable(list)));
  }

  void _dragEnd([Object? _]) {
    final from = _dragFrom;
    _dragFrom = null;
    if (from == null) return;
    final now = _room;
    _room = from;
    _commit(now, from: from);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sel = _selected;
    final colouring = _room.lineArt && _crayon != null;
    final selPiece = !colouring && sel != null && sel < _room.pieces.length
        ? _room.pieces[sel]
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.roomTitle),
        actions: [
          IconButton(
            key: RoomBuilderScreen.undoKey,
            tooltip: l10n.roomUndo,
            onPressed: _undo.isEmpty ? null : _undoStep,
            icon: const GlyphIcon(GssGlyph.undo),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) {
            // The isometric room is about as tall as it is wide: a square canvas.
            final w = math.min(box.maxWidth - 32, box.maxHeight * .42);
            return Column(
              children: [
                const SizedBox(height: 8),
                Center(
                  child: Semantics(
                    label: l10n.roomCanvas(_room.pieces.length),
                    child: SizedBox(
                      width: w,
                      height: w,
                      child: LayoutBuilder(
                        builder: (context, c) {
                          _canvas = c.biggest;
                          return GestureDetector(
                            key: RoomBuilderScreen.canvasKey,
                            behavior: HitTestBehavior.opaque,
                            // Pick the piece where the finger went down.
                            dragStartBehavior: DragStartBehavior.down,
                            onTapUp: _tap,
                            onLongPressStart: _longPress,
                            onPanStart: _dragStart,
                            onPanUpdate: _dragMove,
                            onPanEnd: _dragEnd,
                            onPanCancel: _dragEnd,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: CustomPaint(
                                size: c.biggest,
                                painter: RoomPainter(
                                  _room,
                                  selected: colouring ? null : sel,
                                  selectColor: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 56,
                  child: selPiece == null
                      ? Center(
                          key: RoomBuilderScreen.hintKey,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              colouring ? l10n.roomColourHint : l10n.roomHint,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        )
                      : _Tools(
                          flip: () => _changeSelected(
                            (p) => p.copyWith(flipped: !p.flipped),
                          ),
                          size: () => _changeSelected(
                            (p) => p.copyWith(size: (p.size + 1) % 3),
                          ),
                          another: () => _another(),
                          remove: _remove,
                        ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      _Label(l10n.roomStart),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final s in RoomStart.values)
                            ChoiceChip(
                              key: RoomBuilderScreen.startKey(s.id),
                              label: Text(_startName(l10n, s)),
                              selected: _room.start == s,
                              onSelected: (_) => _start(s),
                            ),
                        ],
                      ),
                      _Label(l10n.roomLook),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            key: RoomBuilderScreen.lookColourKey,
                            label: Text(l10n.roomLookColour),
                            selected: !_room.lineArt,
                            onSelected: (_) => _look(false),
                          ),
                          ChoiceChip(
                            key: RoomBuilderScreen.lookLineKey,
                            label: Text(l10n.roomLookLine),
                            selected: _room.lineArt,
                            onSelected: (_) => _look(true),
                          ),
                        ],
                      ),
                      if (_room.lineArt) ...[
                        _Label(l10n.roomCrayons),
                        _Crayons(
                          selected: _crayon,
                          onPick: (i) => setState(() {
                            _crayon = i;
                            _selected = null;
                          }),
                        ),
                      ] else ...[
                        _Label(l10n.roomWall),
                        _Swatches(
                          colors: roomWalls,
                          selected: _room.wall,
                          keyOf: RoomBuilderScreen.wallKey,
                          label: (i) => l10n.roomWallColour(i + 1),
                          onPick: (i) => _commit(_room.copyWith(wall: i)),
                        ),
                        _Label(l10n.roomFloor),
                        _Swatches(
                          colors: roomFloors,
                          selected: _room.floor,
                          keyOf: RoomBuilderScreen.floorKey,
                          label: (i) => l10n.roomFloorColour(i + 1),
                          onPick: (i) => _commit(_room.copyWith(floor: i)),
                        ),
                      ],
                      _Label(l10n.roomFurniture),
                      ValueListenableBuilder<List<String>>(
                        valueListenable: MyRoom.recent,
                        builder: (context, ids, _) => ids.isEmpty
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.roomRecent,
                                      style: theme.textTheme.labelLarge,
                                    ),
                                    const SizedBox(height: 6),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: [
                                          for (final id in ids)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                right: 8,
                                              ),
                                              child: _PieceTile(
                                                key:
                                                    RoomBuilderScreen.recentKey(
                                                      id,
                                                    ),
                                                furniture: furnitureById(id)!,
                                                lineArt: _room.lineArt,
                                                label: furnitureName(l10n, id),
                                                onTap: () =>
                                                    _add(furnitureById(id)!),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final s in RoomShelf.values)
                            ChoiceChip(
                              key: RoomBuilderScreen.shelfKey(s.name),
                              label: Text(_shelfName(l10n, s)),
                              selected: _shelf == s,
                              onSelected: (_) => setState(() => _shelf = s),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final f in furnitureOn(_shelf))
                            _PieceTile(
                              key: RoomBuilderScreen.pieceKey(f.id),
                              furniture: f,
                              lineArt: _room.lineArt,
                              label: furnitureName(l10n, f.id),
                              onTap: () => _add(f),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

String _startName(AppLocalizations l, RoomStart s) => switch (s) {
  RoomStart.home => l.roomStartHome,
  RoomStart.classroom => l.roomStartClassroom,
  RoomStart.workspace => l.roomStartWorkspace,
};

/// CR-060: the furniture tab that fits a start.
RoomShelf shelfFor(RoomStart s) => switch (s) {
  RoomStart.home => RoomShelf.home,
  RoomStart.classroom => RoomShelf.classroom,
  RoomStart.workspace => RoomShelf.work,
};

String _shelfName(AppLocalizations l, RoomShelf s) => switch (s) {
  RoomShelf.home => l.roomStartHome,
  RoomShelf.classroom => l.roomShelfClass,
  RoomShelf.work => l.roomShelfWork,
  RoomShelf.decor => l.roomShelfDecor,
};

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

class _Tools extends StatelessWidget {
  const _Tools({
    required this.flip,
    required this.size,
    required this.another,
    required this.remove,
  });

  final VoidCallback flip;
  final VoidCallback size;
  final VoidCallback another;
  final VoidCallback remove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          OutlinedButton(
            key: RoomBuilderScreen.flipKey,
            onPressed: flip,
            child: Text(l10n.roomFlip),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            key: RoomBuilderScreen.sizeKey,
            onPressed: size,
            child: Text(l10n.roomSize),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            key: RoomBuilderScreen.anotherKey,
            onPressed: another,
            child: Text(l10n.roomAnother),
          ),
          const SizedBox(width: 8),
          // CR-060: icon only, so all four tools fit one row at 360 dp.
          IconButton.outlined(
            key: RoomBuilderScreen.removeKey,
            tooltip: l10n.roomRemove,
            onPressed: remove,
            icon: const GlyphIcon(GssGlyph.trash, size: 20),
          ),
        ],
      ),
    );
  }
}

class _Swatches extends StatelessWidget {
  const _Swatches({
    required this.colors,
    required this.selected,
    required this.keyOf,
    required this.label,
    required this.onPick,
  });

  final List<Color> colors;
  final int selected;
  final ValueKey<String> Function(int) keyOf;
  final String Function(int) label;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final ring = Theme.of(context).colorScheme.primary;
    return Wrap(
      spacing: 4,
      children: [
        for (var i = 0; i < colors.length; i++)
          Semantics(
            button: true,
            selected: i == selected,
            label: label(i),
            child: InkResponse(
              key: keyOf(i),
              onTap: () => onPick(i),
              radius: 26,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: i == selected ? ring : const Color(0x33000000),
                        width: i == selected ? 3 : 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PieceTile extends StatelessWidget {
  const _PieceTile({
    super.key,
    required this.furniture,
    required this.label,
    required this.onTap,
    this.lineArt = false,
  });

  final Furniture furniture;
  final bool lineArt;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 76,
            height: 92,
            child: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: PiecePreviewPainter(furniture, lineArt: lineArt),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium,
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

/// Line art (CR-057): Move, the crayons and the eraser.
class _Crayons extends StatelessWidget {
  const _Crayons({required this.selected, required this.onPick});

  final int? selected;
  final ValueChanged<int?> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ring = Theme.of(context).colorScheme.primary;
    Widget dot(Key key, String label, int value, Widget face) {
      final on = selected == value;
      return Semantics(
        button: true,
        selected: on,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          key: key,
          onTap: () => onPick(value),
          radius: 26,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 36,
                height: 36,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: on ? ring : const Color(0x33000000),
                    width: on ? 3 : 1,
                  ),
                ),
                child: face,
              ),
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: ChoiceChip(
            key: RoomBuilderScreen.moveKey,
            label: Text(l10n.roomMove),
            selected: selected == null,
            onSelected: (_) => onPick(null),
          ),
        ),
        for (var i = 0; i < roomCrayons.length; i++)
          dot(
            RoomBuilderScreen.crayonKey(i),
            l10n.roomCrayon(i + 1),
            i,
            ColoredBox(color: roomCrayons[i]),
          ),
        dot(
          RoomBuilderScreen.eraserKey,
          l10n.roomEraser,
          _RoomBuilderScreenState.eraser,
          const CustomPaint(painter: _EraserFace()),
        ),
      ],
    );
  }
}

/// White with a slash: "no colour".
class _EraserFace extends CustomPainter {
  const _EraserFace();

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFFFFFFF));
    c.drawLine(
      Offset(s.width * .22, s.height * .78),
      Offset(s.width * .78, s.height * .22),
      Paint()
        ..color = const Color(0xFFD0453A)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_EraserFace old) => false;
}
