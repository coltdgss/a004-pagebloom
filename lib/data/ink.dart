// © 2026 G-SS CO.,LTD
// A004-CR-019 FN-26: handwriting strokes kept as vector ink.

/// One sample: x and y are fractions of the block (0..1), [p] is pressure
/// 0..1 (1 when the device reports none), [t] is ms since the stroke began.
class InkPoint {
  const InkPoint(this.x, this.y, {this.p = 1, this.t = 0});
  final double x;
  final double y;
  final double p;
  final int t;
}

/// Pen colours (index into the block palette) and widths. Stored by index:
/// never reorder; CR-050 appended 12 more (16 in all).
enum InkPen {
  ink,
  violet,
  blue,
  pink,
  red,
  coral,
  orange,
  yellow,
  lime,
  green,
  teal,
  sky,
  navy,
  lavender,
  brown,
  grey,
}

enum InkWidth { thin, medium, thick }

/// CR-023: a pen line, or a see-through highlighter line drawn under ink.
/// Stored by index; never reorder.
enum InkTool { pen, highlighter }

class InkStroke {
  const InkStroke(
    this.points, {
    this.pen = InkPen.ink,
    this.width = InkWidth.medium,
    this.tool = InkTool.pen,
  });
  final List<InkPoint> points;
  final InkPen pen;
  final InkWidth width;
  final InkTool tool;

  InkStroke withPoints(List<InkPoint> next) =>
      InkStroke(next, pen: pen, width: width, tool: tool);

  /// Compact JSON: positions in 1/10000 of the block, pressure in 1/100.
  Map<String, Object?> toJson() => {
    if (pen != InkPen.ink) 'c': pen.index,
    if (width != InkWidth.medium) 'w': width.index,
    if (tool != InkTool.pen) 'h': tool.index,
    'p': [
      for (final q in points) ...[
        (q.x * 10000).round(),
        (q.y * 10000).round(),
        (q.p * 100).round(),
        q.t,
      ],
    ],
  };

  static InkStroke fromJson(Map<String, Object?> j) {
    final flat = [
      for (final v in (j['p'] as List<Object?>? ?? const [])) (v! as num),
    ];
    final pts = <InkPoint>[];
    for (var i = 0; i + 3 < flat.length; i += 4) {
      pts.add(
        InkPoint(
          flat[i] / 10000,
          flat[i + 1] / 10000,
          p: flat[i + 2] / 100,
          t: flat[i + 3].toInt(),
        ),
      );
    }
    int idx(Object? v, int len, int dflt) {
      final n = (v as num?)?.toInt() ?? dflt;
      return n >= 0 && n < len ? n : dflt;
    }

    return InkStroke(
      pts,
      pen: InkPen.values[idx(j['c'], InkPen.values.length, 0)],
      width: InkWidth.values[idx(j['w'], InkWidth.values.length, 1)],
      tool: InkTool.values[idx(j['h'], InkTool.values.length, 0)],
    );
  }
}
