// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../features/templates/themes.dart';
import 'appearance.dart';
import 'brand.dart';
import 'glyphs.dart';

/// Light and dark themes (M3 + brand pack). Dark mode follows the system.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  /// CR-010: Classic follows the system light or dark mode; the other themes
  /// have one fixed look and draw their backdrop behind every screen.
  static ThemeData of(PagebloomTheme t, Brightness system) {
    if (t == PagebloomTheme.classic) return _build(system);
    final b = t.isDark ? Brightness.dark : Brightness.light;
    final base = _build(b);
    final onAccent = t.accent.computeLuminance() > .4
        ? const Color(0xFF14101C)
        : Colors.white;
    final scheme = base.colorScheme.copyWith(
      primary: t.accent,
      onPrimary: onAccent,
      secondary: t.accent2,
      surface: t.surface,
      onSurface: t.ink,
      surfaceContainer: Color.lerp(t.surface, t.ink, .06),
      surfaceContainerHighest: Color.lerp(t.surface, t.ink, .12),
      outlineVariant: t.ink.withValues(alpha: .18),
    );
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: t.surface,
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values) p: BackdropPageTransitions(t),
        },
      ),
      navigationBarTheme: base.navigationBarTheme.copyWith(
        backgroundColor: t.surface.withValues(alpha: .94),
        indicatorColor: t.accent.withValues(alpha: .28),
      ),
      cardTheme: base.cardTheme.copyWith(color: t.surface),
    );
  }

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
