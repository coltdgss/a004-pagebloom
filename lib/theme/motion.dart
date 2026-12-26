// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

/// A004-CR-030: one place for motion timings (98_UIUX motion spec, rewritten
/// for Flutter). Every animation reads its length through [Motion.of], so the
/// system "remove animations" setting turns all of them off at once.
abstract final class Motion {
  /// Things that fold or open (bars, rows): quick in, quicker out.
  static const fold = Duration(milliseconds: 180);

  /// Small state changes (chevrons, toggles).
  static const quick = Duration(milliseconds: 150);

  /// Scroll that follows the cursor.
  static const follow = Duration(milliseconds: 250);

  /// "Wrong" feedback (shake): 0.36 s.
  static const shake = Duration(milliseconds: 360);

  /// A number rolling to its new value, or a bar growing.
  static const count = Duration(milliseconds: 420);

  /// The tick drawn when a page is saved, then the editor closes.
  static const check = Duration(milliseconds: 450);

  /// The flower that opens on Today after a save (CR-031), under 1 s.
  static const bloom = Duration(milliseconds: 900);

  static const enter = Curves.easeOutCubic;

  /// True when the person asked the system for fewer animations.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or zero when animations are turned off.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}
