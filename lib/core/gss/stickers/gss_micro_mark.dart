// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

/// The G-SS company mark (18-piece ring, 02_SHARED/brand/logo, mono outline)
/// as unit-square polygons. Used ONLY as the micro mark drawn into sticker,
/// character and frame art (BRM-09b): one tint from the item, at most 6% of
/// the item's short edge, same spot in every item of a pack. Never on the app
/// icon, splash, ads or screens for users under 13.
const gssMarkPolygons = <List<Offset>>[
  [
    Offset(0.3576, 0.0629),
    Offset(0.3595, 0.0685),
    Offset(0.4378, 0.1456),
    Offset(0.4453, 0.1487),
    Offset(0.4720, 0.1499),
    Offset(0.4807, 0.1412),
    Offset(0.5149, 0.0840),
    Offset(0.5099, 0.0753),
    Offset(0.5000, 0.0704),
    Offset(0.4471, 0.0617),
    Offset(0.3638, 0.0536),
  ],
  [
    Offset(0.2389, 0.1493),
    Offset(0.2401, 0.1580),
    Offset(0.2507, 0.1680),
    Offset(0.4217, 0.1705),
    Offset(0.4316, 0.1555),
    Offset(0.3502, 0.0710),
    Offset(0.3247, 0.0635),
    Offset(0.2967, 0.0853),
  ],
  [
    Offset(0.5603, 0.0865),
    Offset(0.5616, 0.0977),
    Offset(0.6393, 0.1723),
    Offset(0.6623, 0.1754),
    Offset(0.6679, 0.1711),
    Offset(0.6778, 0.1251),
    Offset(0.6673, 0.1126),
    Offset(0.6536, 0.1058),
    Offset(0.5703, 0.0840),
  ],
  [
    Offset(0.4869, 0.1518),
    Offset(0.4894, 0.1642),
    Offset(0.5012, 0.1754),
    Offset(0.5746, 0.1829),
    Offset(0.6007, 0.1897),
    Offset(0.6299, 0.1904),
    Offset(0.6368, 0.1866),
    Offset(0.6362, 0.1779),
    Offset(0.5740, 0.1157),
    Offset(0.5429, 0.0909),
    Offset(0.5292, 0.0903),
    Offset(0.5242, 0.0940),
  ],
  [
    Offset(0.6884, 0.1319),
    Offset(0.6834, 0.1388),
    Offset(0.6747, 0.1767),
    Offset(0.6760, 0.1860),
    Offset(0.6946, 0.2047),
    Offset(0.7070, 0.2053),
    Offset(0.7531, 0.2190),
    Offset(0.7786, 0.2233),
    Offset(0.7798, 0.2127),
    Offset(0.7052, 0.1356),
    Offset(0.6940, 0.1307),
  ],
  [
    Offset(0.2544, 0.1829),
    Offset(0.2395, 0.2053),
    Offset(0.3396, 0.3271),
    Offset(0.3744, 0.3271),
    Offset(0.3800, 0.3228),
    Offset(0.4422, 0.2022),
    Offset(0.4260, 0.1829),
  ],
  [
    Offset(0.3240, 0.3346),
    Offset(0.2239, 0.2152),
    Offset(0.1866, 0.2140),
    Offset(0.0735, 0.3744),
    Offset(0.0971, 0.3968),
    Offset(0.2979, 0.3713),
    Offset(0.3122, 0.3657),
  ],
  [
    Offset(0.6959, 0.2152),
    Offset(0.6927, 0.2252),
    Offset(0.7848, 0.3303),
    Offset(0.7960, 0.3296),
    Offset(0.7984, 0.2544),
    Offset(0.7910, 0.2413),
    Offset(0.7829, 0.2345),
  ],
  [
    Offset(0.8109, 0.2569),
    Offset(0.8078, 0.2625),
    Offset(0.8090, 0.3359),
    Offset(0.8264, 0.3570),
    Offset(0.8930, 0.3638),
    Offset(0.8917, 0.3520),
    Offset(0.8208, 0.2625),
  ],
  [
    Offset(0.8326, 0.3688),
    Offset(0.8277, 0.3812),
    Offset(0.8308, 0.3893),
    Offset(0.9104, 0.4950),
    Offset(0.9184, 0.4950),
    Offset(0.9172, 0.4496),
    Offset(0.9104, 0.3949),
    Offset(0.9066, 0.3862),
    Offset(0.8961, 0.3756),
  ],
  [
    Offset(0.3141, 0.3856),
    Offset(0.0946, 0.4161),
    Offset(0.0735, 0.4521),
    Offset(0.2047, 0.6355),
    Offset(0.2494, 0.6219),
    Offset(0.3359, 0.4173),
  ],
  [
    Offset(0.8103, 0.3931),
    Offset(0.8016, 0.5230),
    Offset(0.8258, 0.5460),
    Offset(0.9023, 0.5286),
    Offset(0.9023, 0.5006),
    Offset(0.8270, 0.3980),
    Offset(0.8177, 0.3918),
  ],
  [
    Offset(0.3912, 0.4185),
    Offset(0.3533, 0.4210),
    Offset(0.2675, 0.6331),
    Offset(0.2967, 0.6666),
    Offset(0.4963, 0.6212),
    Offset(0.5106, 0.6113),
    Offset(0.5193, 0.5696),
  ],
  [
    Offset(0.8289, 0.5603),
    Offset(0.8239, 0.5933),
    Offset(0.9091, 0.7126),
    Offset(0.9222, 0.7108),
    Offset(0.9259, 0.7058),
    Offset(0.9247, 0.5616),
    Offset(0.9066, 0.5423),
  ],
  [
    Offset(0.7618, 0.5759),
    Offset(0.6206, 0.6094),
    Offset(0.6101, 0.6517),
    Offset(0.7319, 0.8047),
    Offset(0.7605, 0.7929),
    Offset(0.7835, 0.6013),
  ],
  [
    Offset(0.8146, 0.6020),
    Offset(0.7935, 0.6088),
    Offset(0.7748, 0.8003),
    Offset(0.7947, 0.8215),
    Offset(0.9054, 0.7580),
    Offset(0.9060, 0.7257),
  ],
  [
    Offset(0.5118, 0.6355),
    Offset(0.3004, 0.6878),
    Offset(0.2818, 0.7319),
    Offset(0.4440, 0.9247),
    Offset(0.4851, 0.9066),
    Offset(0.5410, 0.6685),
  ],
  [
    Offset(0.5982, 0.6660),
    Offset(0.5597, 0.6772),
    Offset(0.5025, 0.9097),
    Offset(0.5298, 0.9464),
    Offset(0.7195, 0.8575),
    Offset(0.7232, 0.8190),
  ],
];

/// Paints the micro mark into [rect] (square) in one [colour].
void paintGssMicroMark(Canvas canvas, Rect rect, Color colour) {
  final paint = Paint()
    ..color = colour
    ..isAntiAlias = true;
  for (final poly in gssMarkPolygons) {
    final path = Path()
      ..addPolygon([
        for (final p in poly)
          Offset(rect.left + p.dx * rect.width, rect.top + p.dy * rect.height),
      ], true);
    canvas.drawPath(path, paint);
  }
}
