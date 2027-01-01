// © 2026 G-SS CO.,LTD
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/features/ink/shape_snap.dart';

/// A hand-drawn version of [path]: resampled, with a steady wobble.
List<Offset> wobble(List<Offset> path, {double amp = .006, int seed = 1}) {
  final r = math.Random(seed);
  final out = <Offset>[];
  for (var i = 1; i < path.length; i++) {
    final a = path[i - 1], b = path[i];
    final n = math.max(1, ((b - a).distance / .01).ceil());
    for (var k = 0; k < n; k++) {
      final p = Offset.lerp(a, b, k / n)!;
      out.add(
        p + Offset((r.nextDouble() - .5) * amp, (r.nextDouble() - .5) * amp),
      );
    }
  }
  out.add(path.last);
  return out;
}

List<Offset> ring(
  Offset c,
  double rx,
  double ry, {
  double start = 0,
  double sweep = 2 * math.pi,
}) => [
  for (var i = 0; i <= 60; i++)
    c +
        Offset(
          rx * math.cos(start + sweep * i / 60),
          ry * math.sin(start + sweep * i / 60),
        ),
];

List<Offset> heart(Offset c, double s) => [
  for (var i = 0; i <= 60; i++)
    () {
      final t = math.pi + i * 2 * math.pi / 60;
      final x = 16 * math.pow(math.sin(t), 3);
      final y =
          -(13 * math.cos(t) -
              5 * math.cos(2 * t) -
              2 * math.cos(3 * t) -
              math.cos(4 * t));
      return c + Offset(x * s, y * s);
    }(),
];

List<Offset> star(Offset c, double r) => [
  for (var i = 0; i <= 10; i++)
    c +
        Offset.fromDirection(
          -math.pi / 2 + i * math.pi / 5,
          i.isEven ? r : r * .4,
        ),
];

List<Offset> roundedPath() {
  final out = <Offset>[];
  for (final (c, a) in [
    (const Offset(.7, .3), -math.pi / 2),
    (const Offset(.7, .5), 0.0),
    (const Offset(.3, .5), math.pi / 2),
    (const Offset(.3, .3), math.pi),
  ]) {
    for (var i = 0; i <= 6; i++) {
      out.add(c + Offset.fromDirection(a + i * math.pi / 12, .08));
    }
  }
  return [...out, out.first];
}

void main() {
  InkShape? kind(List<Offset> pts) => snapShape(pts)?.shape;

  final cases = <String, (List<Offset>, InkShape)>{
    'line': ([const Offset(.1, .2), const Offset(.7, .5)], InkShape.line),
    'arrow': (
      [
        const Offset(.1, .5),
        const Offset(.7, .5),
        const Offset(.6, .42),
        const Offset(.7, .5),
        const Offset(.6, .58),
      ],
      InkShape.arrow,
    ),
    'curve': (
      ring(const Offset(.4, .5), .3, .2, start: math.pi, sweep: math.pi),
      InkShape.curve,
    ),
    'circle': (ring(const Offset(.5, .5), .2, .2, start: -1), InkShape.circle),
    'ellipse': (
      ring(const Offset(.5, .5), .3, .15, start: 2),
      InkShape.ellipse,
    ),
    'square': (
      [
        const Offset(.3, .2),
        const Offset(.6, .2),
        const Offset(.6, .5),
        const Offset(.3, .5),
        const Offset(.3, .2),
      ],
      InkShape.square,
    ),
    'rectangle (from mid-edge)': (
      [
        const Offset(.4, .2),
        const Offset(.8, .2),
        const Offset(.8, .4),
        const Offset(.2, .4),
        const Offset(.2, .2),
        const Offset(.38, .2),
      ],
      InkShape.rectangle,
    ),
    'rounded box': (roundedPath(), InkShape.rounded),
    'triangle': (
      [
        const Offset(.5, .2),
        const Offset(.75, .6),
        const Offset(.25, .6),
        const Offset(.5, .2),
      ],
      InkShape.triangle,
    ),
    'star': (star(const Offset(.5, .5), .25), InkShape.star),
    'heart': (heart(const Offset(.5, .5), .012), InkShape.heart),
    'tick': (
      [const Offset(.2, .5), const Offset(.3, .62), const Offset(.55, .3)],
      InkShape.check,
    ),
  };

  for (final MapEntry(key: name, value: (path, want)) in cases.entries) {
    test(
      'A004-CR-050 ITEM-SCR06-40: a hand-drawn $name snaps to ${want.name}',
      () {
        for (final seed in [1, 2, 3]) {
          final got = snapShape(wobble(path, seed: seed));
          expect(got?.shape, want, reason: 'seed $seed');
          expect(got!.points.length, greaterThan(4));
        }
      },
    );
  }

  test('A004-CR-050: scribbles and words are left as drawn', () {
    final zig = [
      for (var i = 0; i < 12; i++) Offset(.1 + i * .05, i.isEven ? .3 : .45),
    ];
    expect(kind(wobble(zig)), isNull);
    final loops = [
      for (var i = 0; i <= 80; i++)
        Offset(
          .1 + i * .008 + .04 * math.cos(i / 4),
          .5 + .06 * math.sin(i / 4),
        ),
    ];
    expect(kind(wobble(loops)), isNull);
    expect(kind([const Offset(.1, .1), const Offset(.1001, .1)]), isNull);
  });
}
