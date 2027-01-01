// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'swipe_back.dart';

import '../features/templates/themes.dart';
import 'appearance.dart';
import 'calm_night.dart';
import '../features/spaces/night_sky.dart';
import 'brand.dart';
import 'glyphs.dart';
import 'ui_kit.dart';

/// Light and dark themes (M3 + brand pack). Dark mode follows the system.
abstract final class AppTheme {
  static const _ivory = Color(0xFFEDE3D1);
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

  /// CR-052: the Calm Night look (UI KB v7.19 ho-thien-ngu): always dark,
  /// Lora headings over Quicksand text, glass cards with no border (radius
  /// 24), pill controls, accent #a5b0ff. Space and interface style are set
  /// aside while it is on.
  static ThemeData calm() {
    final base = _build(Brightness.dark);
    final scheme = base.colorScheme.copyWith(
      primary: NightTokens.accent,
      onPrimary: NightTokens.bg,
      primaryContainer: NightTokens.accent.withValues(alpha: .22),
      onPrimaryContainer: NightTokens.ink,
      secondary: NightTokens.accent2,
      secondaryContainer: NightTokens.accent.withValues(alpha: .18),
      onSecondaryContainer: NightTokens.ink,
      tertiary: NightTokens.c3,
      error: NightTokens.bad,
      surface: NightTokens.solid,
      onSurface: NightTokens.ink,
      onSurfaceVariant: NightTokens.ink2,
      surfaceContainerLowest: NightTokens.bg,
      surfaceContainerLow: const Color(0xFF151933),
      surfaceContainer: const Color(0xFF1A1E3A),
      surfaceContainerHigh: const Color(0xFF222746),
      surfaceContainerHighest: const Color(0xFF2A2F52),
      outline: NightTokens.ink3,
      outlineVariant: NightTokens.line,
    );
    const body = 'CalmText', head = 'CalmHead';
    TextStyle? h(TextStyle? t) =>
        t?.copyWith(fontFamily: head, fontWeight: FontWeight.w500);
    final text = base.textTheme.apply(
      fontFamily: body,
      bodyColor: NightTokens.ink,
      displayColor: NightTokens.ink,
    );
    final heads = text.copyWith(
      displayLarge: h(text.displayLarge),
      displayMedium: h(text.displayMedium),
      displaySmall: h(text.displaySmall),
      headlineLarge: h(text.headlineLarge),
      headlineMedium: h(text.headlineMedium),
      headlineSmall: h(text.headlineSmall),
      titleLarge: h(text.titleLarge),
    );
    final shaped = applyKit(
      base.copyWith(colorScheme: scheme),
      const UiKit(preset: KitPreset.custom, button: KitButton.pill),
    );
    return shaped.copyWith(
      textTheme: heads,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: NightTokens.solid,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: NightBackdropTransitions(),
          TargetPlatform.iOS: NightBackdropTransitions(),
          TargetPlatform.fuchsia: NightBackdropTransitions(),
          TargetPlatform.linux: NightBackdropTransitions(),
          TargetPlatform.macOS: NightBackdropTransitions(),
          TargetPlatform.windows: NightBackdropTransitions(),
        },
      ),
      appBarTheme: shaped.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        foregroundColor: NightTokens.ink,
        titleTextStyle: h(text.titleLarge),
      ),
      navigationBarTheme: shaped.navigationBarTheme.copyWith(
        backgroundColor: const Color(0xFF12152E).withValues(alpha: .92),
        indicatorColor: NightTokens.accent.withValues(alpha: .22),
      ),
      cardTheme: shaped.cardTheme.copyWith(
        color: NightTokens.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: shaped.bottomSheetTheme.copyWith(
        backgroundColor: NightTokens.solid,
      ),
      dialogTheme: shaped.dialogTheme.copyWith(
        backgroundColor: NightTokens.solid,
      ),
      snackBarTheme: shaped.snackBarTheme.copyWith(
        backgroundColor: const Color(0xFF2A2F52),
        contentTextStyle: text.bodyMedium?.copyWith(color: NightTokens.ink),
        actionTextColor: NightTokens.accent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected)
              ? NightTokens.bg
              : NightTokens.ink2,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected)
              ? NightTokens.accent
              : NightTokens.surface,
        ),
      ),
    );
  }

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
      // Owner 23/12 ("chói mắt"): light Spaces get an ivory paper card
      // instead of near-white, so the page does not glare.
      cardTheme: base.cardTheme.copyWith(
        color: t.isDark ? t.surface : Color.lerp(t.surface, _ivory, .5),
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
