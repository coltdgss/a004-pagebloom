// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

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
  static const frontKey = ValueKey('room.front');
  static const removeKey = ValueKey('room.remove');
  static const hintKey = ValueKey('room.hint');
  static ValueKey<String> startKey(String id) => ValueKey('room.start.$id');
  static ValueKey<String> wallKey(int i) => ValueKey('room.wall.$i');
  static ValueKey<String> floorKey(int i) => ValueKey('room.floor.$i');
  static ValueKey<String> shelfKey(String id) => ValueKey('room.shelf.$id');
  static ValueKey<String> pieceKey(String id) => ValueKey('room.piece.$id');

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
  RoomShelf _shelf = RoomShelf.home;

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
  }

  void _changeSelected(RoomPiece Function(RoomPiece) f) {
    final i = _selected;
    if (i == null || i >= _room.pieces.length) return;
    final list = [..._room.pieces];
    list[i] = RoomLayout.place(f(list[i]));
    _commit(_room.copyWith(pieces: List.unmodifiable(list)));
  }

  void _front() {
    final i = _selected;
    if (i == null || i >= _room.pieces.length) return;
    final list = [..._room.pieces];
    final p = list.removeAt(i);
    list.add(p);
    _commit(_room.copyWith(pieces: List.unmodifiable(list)));
    setState(() => _selected = list.length - 1);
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
    setState(() => _selected = null);
    _commit(RoomLayout.starter(s));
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
  Offset _share(Offset d) => Offset(
    d.dx / math.max(1, _canvas.width),
    d.dy / math.max(1, _canvas.height),
  );

  void _tap(TapUpDetails d) =>
      setState(() => _selected = roomHit(_room, _canvas, d.localPosition));

  void _dragStart(DragStartDetails d) {
    final i = roomHit(_room, _canvas, d.localPosition);
    setState(() => _selected = i);
    _dragFrom = i == null ? null : _room;
  }

  void _dragMove(DragUpdateDetails d) {
    final i = _selected;
    if (_dragFrom == null || i == null) return;
    final s = _share(d.delta);
    final list = [..._room.pieces];
    final p = list[i];
    list[i] = RoomLayout.place(p.copyWith(x: p.x + s.dx, y: p.y + s.dy));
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
    final selPiece = sel != null && sel < _room.pieces.length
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
            final w = math.min(box.maxWidth - 32, box.maxHeight * .44 * 3 / 4);
            return Column(
              children: [
                const SizedBox(height: 8),
                Center(
                  child: Semantics(
                    label: l10n.roomCanvas(_room.pieces.length),
                    child: SizedBox(
                      width: w,
                      height: w * 4 / 3,
                      child: LayoutBuilder(
                        builder: (context, c) {
                          _canvas = c.biggest;
                          return GestureDetector(
                            key: RoomBuilderScreen.canvasKey,
                            behavior: HitTestBehavior.opaque,
                            onTapUp: _tap,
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
                                  selected: sel,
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
                              l10n.roomHint,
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
                          front: sel == _room.pieces.length - 1 ? null : _front,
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
                      _Label(l10n.roomFurniture),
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
    required this.front,
    required this.remove,
  });

  final VoidCallback flip;
  final VoidCallback size;
  final VoidCallback? front;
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
            key: RoomBuilderScreen.frontKey,
            onPressed: front,
            child: Text(l10n.roomFront),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            key: RoomBuilderScreen.removeKey,
            onPressed: remove,
            icon: const GlyphIcon(GssGlyph.trash, size: 18),
            label: Text(l10n.roomRemove),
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
  });

  final Furniture furniture;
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
                      painter: PiecePreviewPainter(furniture),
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
