// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

/// SCR-07 ITEM-04 page colours (CR-008 item 2, proposed). Page colours are not mood
/// colours. Values from the SCR-07 mockup. Stored in TBL-01.colour by [id].
enum PageColour {
  paper('paper', Color(0xFFFFF8EC)),
  blush('blush', Color(0xFFFDE4EA)),
  sky('sky', Color(0xFFE3EEFF)),
  sage('sage', Color(0xFFE4F2E8)),
  sand('sand', Color(0xFFF3E6CF)),
  lilac('lilac', Color(0xFFEEE6FF)),
  night('night', Color(0xFF1B1F3A));

  const PageColour(this.id, this.color);
  final String id;
  final Color color;

  bool get isDark => this == night;

  /// Text colour with at least 4.5:1 contrast on this page colour.
  Color get onColor =>
      isDark ? const Color(0xFFF7FBF6) : const Color(0xFF0A1C2A);
}
