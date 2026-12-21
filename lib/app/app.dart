// © 2026 G-SS CO.,LTD
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'package:flutter/foundation.dart' show ValueListenable;

import '../features/language/app_language.dart';
import '../features/templates/themes.dart';
import '../l10n/gen/app_localizations.dart';
import '../theme/app_theme.dart';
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
  });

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
    return ListenableBuilder(
      listenable: Listenable.merge([a, lang]),
      builder: (_, _) => _app(a?.value ?? PagebloomTheme.classic, lang?.locale),
    );
  }

  Widget _app(PagebloomTheme t, Locale? locale) {
    return MaterialApp(
      locale: locale,
      debugShowCheckedModeBanner: flavor == Flavor.dev,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.of(t, Brightness.light),
      darkTheme: AppTheme.of(t, Brightness.dark),
      themeMode: ThemeMode.system,
      home: home ?? const AppShell(),
    );
  }
}
