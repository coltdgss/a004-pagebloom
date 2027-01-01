// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import 'swipe_back.dart';

import '../data/repos/settings_repository.dart';
import '../features/spaces/space_layer.dart';
import '../features/templates/themes.dart';

/// CR-010 app theme picked in SCR-13 Appearance, stored in TBL-07 `theme`.
/// The whole app listens, so a pick shows at once without a restart.
class Appearance extends ValueNotifier<PagebloomTheme> {
  Appearance([super.value = PagebloomTheme.classic]);

  static const key = 'theme';

  static Future<Appearance> load(SettingsRepository settings) async =>
      Appearance(PagebloomTheme.fromId(await settings.read(key)));

  Future<void> choose(SettingsRepository settings, PagebloomTheme t) async {
    value = t;
    await settings.write(key, t.id);
  }
}

/// Paints the theme's backdrop behind every full screen. Each route carries
/// its own backdrop, so two screens never show through each other while one
/// slides in. Since CR-032 the backdrop is a live [SpaceLayer]; the writing
/// page (route name [SpaceLayer.quietRoute]) gets its calm version.
class BackdropPageTransitions extends PageTransitionsBuilder {
  const BackdropPageTransitions(this.theme);
  final PagebloomTheme theme;
  static const _inner = FadeForwardsPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _inner.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    // CR-040: every screen after the first goes back with a swipe from the
    // left edge.
    EdgeSwipeBack(
      route: route,
      child: SpaceLayer(
        theme: theme,
        quiet: route.settings.name == SpaceLayer.quietRoute,
        child: child,
      ),
    ),
  );
}
