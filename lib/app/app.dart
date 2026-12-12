// © 2026 G-SS CO.,LTD
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../theme/app_theme.dart';
import 'shell/app_shell.dart';
import 'flavor.dart';

/// Root widget (A004-T-001). Screens, theme and gss_core wiring arrive in later tasks.
/// Every visible string comes from AppLocalizations (NFR-ENV-03).
class PagebloomApp extends StatelessWidget {
  const PagebloomApp({super.key, this.flavor = Flavor.dev, this.home});

  final Flavor flavor;

  /// First screen. Defaults to the tab shell; the entry gate (T-005) and Lock (SCR-01)
  /// will sit in front of it.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: flavor == Flavor.dev,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: home ?? const AppShell(),
    );
  }
}
