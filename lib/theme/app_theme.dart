// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'glyphs.dart';

/// Light and dark themes (M3 + brand pack). Dark mode follows the system.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: Brand.navy, brightness: b)
        .copyWith(
          primary: dark ? Brand.mint : Brand.navy,
          onPrimary: dark ? Brand.navy : Colors.white,
          secondary: Brand.violet,
          surface: dark ? Brand.navy : Colors.white,
          onSurface: dark ? Brand.paper : Brand.navy,
          outlineVariant: dark ? const Color(0xFF243746) : Brand.line,
        );
    final shape = RoundedRectangleBorder(borderRadius: Brand.signature(12));
    return ThemeData(
      // Back/close buttons draw GSS Glyphs; no icon font ships (UI-1.1).
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const GlyphIcon(GssGlyph.back),
        closeButtonIconBuilder: (_) => const GlyphIcon(GssGlyph.close),
      ),
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: Brand.fontFamily,
      scaffoldBackgroundColor: scheme.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded, // >= 48 dp
      navigationBarTheme: NavigationBarThemeData(
        height: Brand.tabBarHeight,
        backgroundColor: scheme.surface,
        indicatorColor: dark ? const Color(0xFF1C3243) : Brand.chip,
        indicatorShape: shape,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: Brand.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: s.contains(WidgetState.selected)
                ? scheme.onSurface
                : (dark ? const Color(0xFF9FB0BE) : Brand.mute),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: shape,
          textStyle: const TextStyle(
            fontFamily: Brand.fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: Brand.signature(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}
