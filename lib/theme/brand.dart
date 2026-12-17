// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

/// Pagebloom brand pack (J1: navy #0A1C2A + 7 accents; mockup tokens in
/// docs/spec/joryu/41_mockups/_base.css).
abstract final class Brand {
  static const navy = Color(0xFF0A1C2A);
  static const paper = Color(0xFFF7FBF6);
  static const violet = Color(0xFF8944F8);
  static const blue = Color(0xFF2D7AF9);
  static const mint = Color(0xFF5AF2D2);
  static const yellow = Color(0xFFF8C126);
  static const orange = Color(0xFFF08C29);
  static const pink = Color(0xFFF0517E);
  static const magenta = Color(0xFFCF217A);
  static const line = Color(0xFFE3E8EE);
  static const mute = Color(0xFF6B7885);
  static const chip = Color(0xFFF1F4F8);

  /// Dark mode counterparts (CR-030: no colour written inline in themes).
  static const darkLine = Color(0xFF243746);
  static const darkChip = Color(0xFF1C3243);
  static const darkMute = Color(0xFF9FB0BE);

  /// Text on a light accent (CR-010 themes).
  static const ink = Color(0xFF14101C);

  /// CR-030: paper-like lift for page cards: a near shadow and a soft far one.
  static List<BoxShadow> pageShadow(bool dark) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: dark ? .28 : .06),
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: dark ? .22 : .07),
      blurRadius: 14,
      offset: const Offset(0, 6),
    ),
  ];

  /// Mood level 1..5 (mockup classes m1..m5). Always shown with a text label or
  /// symbol, never colour alone (AC FN06-03, FN17-03).
  static const moods = [violet, blue, mint, yellow, orange];
  static Color mood(int level) => moods[(level.clamp(1, 5)) - 1];

  static const fontFamily = 'PlusJakartaSans';

  /// GSS signature corner (UI-1.1): one corner is smaller than the others. In the
  /// Pagebloom mockups it is the bottom-left corner.
  static BorderRadius signature(double r) => BorderRadius.only(
    topLeft: Radius.circular(r),
    topRight: Radius.circular(r),
    bottomRight: Radius.circular(r),
    bottomLeft: Radius.circular(r / 4),
  );

  /// Tab bar height (UI-1.5 space budget: 64 dp).
  static const tabBarHeight = 64.0;
}
