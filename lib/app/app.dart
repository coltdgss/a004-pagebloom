// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'package:flutter/foundation.dart' show ValueListenable;

import '../features/language/app_language.dart';
import '../features/templates/themes.dart';
import '../l10n/gen/app_localizations.dart';
import '../theme/app_theme.dart';
import '../theme/calm_night.dart';
import '../theme/ui_kit.dart';
import 'shell/app_shell.dart';
import 'flavor.dart';

/// Root widget (A004-T-001). Screens, theme and gss_core wiring arrive in later tasks.
/// Every visible string comes from AppLocalizations (NFR-ENV-03).
class PagebloomApp extends StatelessWidget {
  const PagebloomApp({
    super.key,
    this.flavor = Flavor.dev,
    this.home,
    this.appearance,
    this.language,
    this.kit,
    this.look,
  });

  /// CR-052 Calm Night switch; null keeps Pagebloom's own look.
  final ValueListenable<AppLook>? look;

  /// CR-048 interface style; null keeps Modern.
  final ValueListenable<UiKit>? kit;

  /// CR-046 app language tag; null follows the phone.
  final AppLanguageSetting? language;

  /// CR-010 theme; null keeps Classic (tests and the first frame).
  final ValueListenable<PagebloomTheme>? appearance;

  final Flavor flavor;

  /// First screen. Defaults to the tab shell; the entry gate (T-005) and Lock (SCR-01)
  /// will sit in front of it.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    final a = appearance;
    final lang = language;
    final k = kit;
    final l = look;
    return ListenableBuilder(
      listenable: Listenable.merge([a, lang, k, l]),
      builder: (_, _) => _app(
        a?.value ?? PagebloomTheme.classic,
        lang?.locale,
        k?.value ?? UiKit.modern,
        l?.value ?? AppLook.pagebloom,
      ),
    );
  }

  Widget _app(PagebloomTheme t, Locale? locale, UiKit kit, AppLook look) {
    final calm = look == AppLook.calmNight;
    return MaterialApp(
      locale: locale,
      debugShowCheckedModeBanner: flavor == Flavor.dev,
      // CR-046: the plural list adds Cupertino, which other locales need.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: calm ? AppTheme.calm() : AppTheme.of(t, Brightness.light, kit),
      darkTheme: calm ? AppTheme.calm() : AppTheme.of(t, Brightness.dark, kit),
      themeMode: calm ? ThemeMode.dark : ThemeMode.system,
      home: home ?? const AppShell(),
    );
  }
}
