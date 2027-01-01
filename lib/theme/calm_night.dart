// © 2026 G-SS CO.,LTD
// A004-CR-052: one switch that turns the whole app to the Calm Night look
// (UI KB v7.19 family ho-thien-ngu). It sits over the Space and the
// interface style: turning it off brings both back exactly as they were.
import 'package:material_ui/material_ui.dart';

import '../data/repos/settings_repository.dart';
import '../features/spaces/night_sky.dart';
import '../features/spaces/space_layer.dart';
import 'swipe_back.dart';

/// The app's design language.
enum AppLook {
  /// Pagebloom's own paper look: the chosen Space and interface style.
  pagebloom,

  /// Calm Night: night sky, Lora headings, Quicksand text, glass cards.
  calmNight,
}

/// SCR-13 Appearance > Calm Night look (TBL-07 `ui.look`).
class AppLookSetting extends ValueNotifier<AppLook> {
  AppLookSetting([super.value = AppLook.pagebloom]);

  static const key = 'ui.look';

  Future<void> load(SettingsRepository settings) async {
    final raw = await settings.read(key);
    value = AppLook.values.firstWhere(
      (l) => l.name == raw,
      orElse: () => AppLook.pagebloom,
    );
  }

  Future<void> choose(SettingsRepository settings, AppLook look) async {
    value = look;
    await settings.write(key, look.name);
  }
}

/// Puts the night sky behind every route, as [BackdropPageTransitions] does
/// for Spaces; the writing page gets the quiet sky.
class NightBackdropTransitions extends PageTransitionsBuilder {
  const NightBackdropTransitions();
  static const _inner = FadeForwardsPageTransitionsBuilder();

  /// True when the Calm Night theme is in force (its builder is installed).
  static bool isOn(BuildContext context) =>
      Theme.of(context).pageTransitionsTheme.builders.values
          .any((b) => b is NightBackdropTransitions);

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
    EdgeSwipeBack(
      route: route,
      child: NightSkyLayer(
        quiet: route.settings.name == SpaceLayer.quietRoute,
        child: child,
      ),
    ),
  );
}
