// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'swipe_back.dart';

import '../features/templates/themes.dart';
import 'appearance.dart';
import 'brand.dart';
import 'glyphs.dart';
import 'ui_kit.dart';

/// Light and dark themes (M3 + brand pack). Dark mode follows the system.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  /// CR-010: Classic follows the system light or dark mode; the other themes
  /// have one fixed look and draw their backdrop behind every screen.
  /// CR-048: [kit] then shapes buttons, frames, spacing and headings.
  static ThemeData of(
    PagebloomTheme t,
    Brightness system, [
    UiKit kit = UiKit.modern,
  ]) => applyKit(_colours(t, system), kit);

  static ThemeData _colours(PagebloomTheme t, Brightness system) {
    if (t == PagebloomTheme.classic) return _build(system);
    final b = t.isDark ? Brightness.dark : Brightness.light;
    final base = _build(b);
    final onAccent = t.accent.computeLuminance() > .4
        ? Brand.ink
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
      // CR-051: cards read as sheets of paper resting on the scene: a soft
      // shadow tinted by the Space's ink, and a light paper edge.
      cardTheme: base.cardTheme.copyWith(
        color: t.surface,
        elevation: 2,
        shadowColor: t.ink.withValues(alpha: t.isDark ? .5 : .22),
        surfaceTintColor: Colors.transparent,
        shape: base.cardTheme.shape is RoundedRectangleBorder
            ? (base.cardTheme.shape! as RoundedRectangleBorder).copyWith(
                side: BorderSide(
                  color: t.isDark
                      ? Colors.white.withValues(alpha: .10)
                      : Colors.white.withValues(alpha: .85),
                ),
              )
            : base.cardTheme.shape,
      ),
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
          outlineVariant: dark ? Brand.darkLine : Brand.line,
        );
    final shape = RoundedRectangleBorder(borderRadius: Brand.signature(12));
    return ThemeData(
      // CR-040: the left-edge back swipe on every screen (Classic too).
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SwipeBackTransitions(),
          TargetPlatform.iOS: SwipeBackTransitions(),
          TargetPlatform.fuchsia: SwipeBackTransitions(),
          TargetPlatform.linux: SwipeBackTransitions(),
          TargetPlatform.macOS: SwipeBackTransitions(),
          TargetPlatform.windows: SwipeBackTransitions(),
        },
      ),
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
        indicatorColor: dark ? Brand.darkChip : Brand.chip,
        indicatorShape: shape,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: Brand.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: s.contains(WidgetState.selected)
                ? scheme.onSurface
                : (dark ? Brand.darkMute : Brand.mute),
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
