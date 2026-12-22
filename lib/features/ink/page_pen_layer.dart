// © 2026 G-SS CO.,LTD
// A004-CR-023 phase B: a pen layer over the whole page (pen, highlighter,
// stroke and area eraser, lasso move and resize). Positions are in page
// widths, like stickers, so the drawing stays on its spot when the page
// scrolls, and Page view and export draw it the same way.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/ink.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import 'ink_canvas.dart' show paintStroke;
import 'page_ink_ops.dart';
import 'shape_snap.dart';

/// What a one-finger (or stylus) touch does in pen mode.
enum PenTool { pen, highlighter, eraseStroke, eraseArea, lasso }

/// Eraser radius in dp; turned into page widths at the page's width.
const penEraserDp = 14.0;

/// CR-050: hold the pen this still (dp) for this long and the line snaps.
const penHoldDp = 4.0;
const penHoldTime = Duration(milliseconds: 500);

String inkShapeName(AppLocalizations l, InkShape s) => switch (s) {
  InkShape.line => l.penShapeLine,
  InkShape.arrow => l.penShapeArrow,
  InkShape.curve => l.penShapeCurve,
  InkShape.circle => l.penShapeCircle,
  InkShape.ellipse => l.penShapeEllipse,
  InkShape.square => l.penShapeSquare,
  InkShape.rectangle => l.penShapeRectangle,
  InkShape.rounded => l.penShapeRounded,
  InkShape.triangle => l.penShapeTriangle,
  InkShape.star => l.penShapeStar,
  InkShape.heart => l.penShapeHeart,
  InkShape.check => l.penShapeCheck,
};

/// Paints page-layer strokes: x × w, y × w.
class PageInkPainter extends CustomPainter {
  const PageInkPainter(
    this.strokes,
    this.ink, {
    this.live,
    this.loop = const [],
    this.selection,
  });
  final List<InkStroke> strokes;
  final Color ink;
  final InkStroke? live;
  final List<Offset> loop;

  /// Selection box in page widths.
  final Rect? selection;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final unit = Size(w, w);
    // Highlighter first, so pen lines stay crisp on top of it.
    for (final s in strokes) {
      if (s.tool == InkTool.highlighter) paintStroke(canvas, unit, s, ink);
    }
    for (final s in strokes) {
      if (s.tool != InkTool.highlighter) paintStroke(canvas, unit, s, ink);
    }
    if (live != null) paintStroke(canvas, unit, live!, ink);
    final guide = Paint()
      ..color = Brand.violet
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    if (loop.length > 1) {
      final path = Path()..moveTo(loop.first.dx * w, loop.first.dy * w);
      for (final p in loop.skip(1)) {
        path.lineTo(p.dx * w, p.dy * w);
      }
      canvas.drawPath(path, guide);
    }
    final sel = selection;
    if (sel != null) {
      final r = _box(sel, w);
      canvas.drawRect(r, guide);
      canvas.drawCircle(r.bottomRight, 10, Paint()..color = Brand.violet);
      canvas.drawCircle(r.bottomRight, 10, guide..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(PageInkPainter old) =>
      old.strokes != strokes ||
      old.ink != ink ||
      old.live != live ||
      old.loop != loop ||
      old.selection != selection;
}

/// Selection box on screen, padded so thin lines are easy to grab.
Rect _box(Rect sel, double w) => Rect.fromLTRB(
  sel.left * w - 12,
  sel.top * w - 12,
  sel.right * w + 12,
  sel.bottom * w + 12,
);

class PagePenLayer extends StatefulWidget {
  const PagePenLayer({
    super.key,
    required this.strokes,
    required this.onChanged,
    required this.ink,
    required this.label,
    this.active = false,
    this.tool = PenTool.pen,
    this.pen = InkPen.ink,
    this.width = InkWidth.medium,
    this.selection = const {},
    this.onSelection,
    this.onTwoFinger,
    this.clock,
  });

  final List<InkStroke> strokes;

  /// One call per finished gesture (one Undo step).
  final ValueChanged<List<InkStroke>> onChanged;
  final Color ink;

  /// Screen reader label for the drawing.
  final String label;
  final bool active;
  final PenTool tool;
  final InkPen pen;
  final InkWidth width;

  /// Indexes of lasso-selected strokes.
  final Set<int> selection;
  final ValueChanged<Set<int>>? onSelection;

  /// Two fingers: [pan] in dp since the last call, [scale] ratio since the
  /// last call, [focal] in this layer's coordinates. Two fingers never draw.
  final void Function(Offset pan, double scale, Offset focal)? onTwoFinger;

  /// Test hook for stroke times.
  final Duration Function()? clock;

  static const layerKey = ValueKey('pen.layer');

  @override
  State<PagePenLayer> createState() => _PagePenLayerState();
}

enum _Drag { none, draw, erase, loop, move, resize }

class _PagePenLayerState extends State<PagePenLayer> {
  final _pointers = <int, Offset>{};
  final _sw = Stopwatch();
  bool _stylusSeen = false;
  int? _owner;
  _Drag _drag = _Drag.none;
  List<InkPoint> _live = const [];
  List<Offset> _loop = const [];

  /// Strokes while an erase, move or resize gesture runs.
  List<InkStroke>? _working;
  Offset _start = Offset.zero;
  Rect? _startBox;

  // CR-050 hold-to-snap.
  Timer? _hold;
  Offset _holdAt = Offset.zero;
  bool _snapped = false;

  // Two-finger state.
  Offset? _lastFocal;
  double? _lastSpan;

  double get _w => (context.size?.width ?? 1).clamp(1, double.infinity);

  Offset _unit(Offset local) => Offset(local.dx / _w, local.dy / _w);

  bool _stylus(PointerEvent e) =>
      e.kind == PointerDeviceKind.stylus ||
      e.kind == PointerDeviceKind.invertedStylus;

  InkPoint _point(PointerEvent e) {
    final p = e.pressureMax > e.pressureMin
        ? ((e.pressure - e.pressureMin) / (e.pressureMax - e.pressureMin))
        : 1.0;
    final u = _unit(e.localPosition);
    return InkPoint(
      u.dx.clamp(0.0, 1.0),
      math.max(0, u.dy),
      p: p.clamp(0.0, 1.0),
      t: widget.clock?.call().inMilliseconds ?? _sw.elapsedMilliseconds,
    );
  }

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  void _armHold(Offset local) {
    _holdAt = local;
    _hold?.cancel();
    _hold = Timer(penHoldTime, _snap);
  }

  void _snap() {
    if (!mounted || _drag != _Drag.draw || _snapped || _live.length < 5) {
      return;
    }
    final fit = snapShape([for (final p in _live) Offset(p.x, p.y)]);
    if (fit == null) return;
    final t0 = _live.first.t, t1 = _live.last.t;
    final n = fit.points.length;
    setState(() {
      _snapped = true;
      _live = [
        for (var i = 0; i < n; i++)
          InkPoint(
            fit.points[i].dx.clamp(0.0, 1.0),
            math.max(0, fit.points[i].dy),
            p: .6,
            t: t0 + ((t1 - t0) * i / math.max(1, n - 1)).round(),
          ),
      ];
    });
    HapticFeedback.selectionClick();
    final l10n = AppLocalizations.of(context);
    SemanticsService.sendAnnouncement(
      View.of(context),
      l10n.penShapeMade(inkShapeName(l10n, fit.shape)),
      Directionality.of(context),
    );
  }

  void _cancelOne() {
    _hold?.cancel();
    setState(() {
      _owner = null;
      _drag = _Drag.none;
      _live = const [];
      _loop = const [];
      _working = null;
    });
  }

  void _down(PointerDownEvent e) {
    _pointers[e.pointer] = e.localPosition;
    if (_stylus(e)) _stylusSeen = true;
    if (_pointers.length >= 2) {
      // A second finger turns the gesture into pan and zoom; the line that
      // was starting is dropped, never saved.
      if (_owner != null) _cancelOne();
      _lastFocal = _focal();
      _lastSpan = _span();
      return;
    }
    // Palm rejection: once a stylus has touched, fingers only pan and zoom.
    if (_stylusSeen && !_stylus(e)) return;
    _owner = e.pointer;
    _start = _unit(e.localPosition);
    final tool = widget.tool;
    final sel = boundsOf(widget.strokes, widget.selection);
    if (tool == PenTool.lasso && sel != null) {
      final box = _box(sel, _w);
      if ((e.localPosition - box.bottomRight).distance <= 24) {
        _drag = _Drag.resize;
        _startBox = sel;
        _working = widget.strokes;
        return;
      }
      if (box.contains(e.localPosition)) {
        _drag = _Drag.move;
        _working = widget.strokes;
        return;
      }
      widget.onSelection?.call(const {});
    }
    switch (tool) {
      case PenTool.pen:
      case PenTool.highlighter:
        _sw
          ..reset()
          ..start();
        _drag = _Drag.draw;
        _snapped = false;
        _armHold(e.localPosition);
        setState(() => _live = [_point(e)]);
      case PenTool.eraseStroke:
      case PenTool.eraseArea:
        _drag = _Drag.erase;
        _working = widget.strokes;
        _erase(e.localPosition);
      case PenTool.lasso:
        _drag = _Drag.loop;
        setState(() => _loop = [_start]);
    }
  }

  void _erase(Offset local) {
    final c = _unit(local);
    final r = penEraserDp / _w;
    final cur = _working ?? widget.strokes;
    final next = widget.tool == PenTool.eraseArea
        ? eraseArea(cur, c, r)
        : eraseStrokes(cur, c, r);
    if (!identical(next, cur)) setState(() => _working = next);
  }

  Offset _focal() {
    final ps = _pointers.values.take(2).toList();
    return Offset((ps[0].dx + ps[1].dx) / 2, (ps[0].dy + ps[1].dy) / 2);
  }

  double _span() {
    final ps = _pointers.values.take(2).toList();
    return math.max(1, (ps[0] - ps[1]).distance);
  }

  void _move(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.localPosition;
    if (_pointers.length >= 2) {
      final f = _focal(), s = _span();
      final lf = _lastFocal ?? f, ls = _lastSpan ?? s;
      _lastFocal = f;
      _lastSpan = s;
      widget.onTwoFinger?.call(f - lf, s / ls, f);
      return;
    }
    if (e.pointer != _owner) return;
    final u = _unit(e.localPosition);
    switch (_drag) {
      case _Drag.draw:
        // Once snapped, the shape stays until the pen lifts.
        if (_snapped) return;
        if ((e.localPosition - _holdAt).distance > penHoldDp) {
          _armHold(e.localPosition);
        }
        setState(() => _live = [..._live, _point(e)]);
      case _Drag.erase:
        _erase(e.localPosition);
      case _Drag.loop:
        setState(() => _loop = [..._loop, u]);
      case _Drag.move:
        setState(
          () => _working = transformChosen(
            widget.strokes,
            widget.selection,
            delta: u - _start,
          ),
        );
      case _Drag.resize:
        final b = _startBox!;
        final from = (_start - b.topLeft).distance;
        final to = (u - b.topLeft).distance;
        setState(
          () => _working = transformChosen(
            widget.strokes,
            widget.selection,
            scale: from <= 0 ? 1 : to / from,
            origin: b.topLeft,
          ),
        );
      case _Drag.none:
        break;
    }
  }

  void _up(PointerEvent e) {
    _pointers.remove(e.pointer);
    if (_pointers.length < 2) {
      _lastFocal = null;
      _lastSpan = null;
    }
    if (e.pointer != _owner) return;
    final cancelled = e is PointerCancelEvent;
    final drag = _drag;
    final live = _live;
    final loop = _loop;
    final working = _working;
    _cancelOne();
    if (cancelled) return;
    switch (drag) {
      case _Drag.draw:
        if (live.isEmpty) return;
        widget.onChanged([
          ...widget.strokes,
          InkStroke(
            live,
            pen: widget.pen,
            width: widget.width,
            tool: widget.tool == PenTool.highlighter
                ? InkTool.highlighter
                : InkTool.pen,
          ),
        ]);
      case _Drag.erase:
      case _Drag.move:
      case _Drag.resize:
        if (working != null && !identical(working, widget.strokes)) {
          widget.onChanged(working);
        }
      case _Drag.loop:
        widget.onSelection?.call(lassoSelect(widget.strokes, loop));
      case _Drag.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strokes = _working ?? widget.strokes;
    final painter = PageInkPainter(
      strokes,
      widget.ink,
      live: _live.isEmpty
          ? null
          : InkStroke(
              _live,
              pen: widget.pen,
              width: widget.width,
              tool: widget.tool == PenTool.highlighter
                  ? InkTool.highlighter
                  : InkTool.pen,
            ),
      loop: _loop,
      selection: widget.active && widget.tool == PenTool.lasso
          ? boundsOf(strokes, widget.selection)
          : null,
    );
    final paint = RepaintBoundary(
      child: CustomPaint(painter: painter, size: Size.infinite),
    );
    final labelled = Semantics(
      label: strokes.isEmpty ? null : widget.label,
      container: true,
      child: paint,
    );
    if (!widget.active) {
      return IgnorePointer(key: PagePenLayer.layerKey, child: labelled);
    }
    // In pen mode the layer wins every touch on the page, so drawing never
    // scrolls it; two fingers pan and zoom through onTwoFinger.
    return RawGestureDetector(
      key: PagePenLayer.layerKey,
      gestures: {
        EagerGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
              EagerGestureRecognizer.new,
              (_) {},
            ),
      },
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: labelled,
      ),
    );
  }
}
