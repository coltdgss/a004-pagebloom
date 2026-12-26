// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/flavor.dart';
import 'app/home.dart';
import 'app/restart.dart';
import 'features/lock/lock_gate.dart';
import 'features/lock/lock_ports.dart';
import 'features/onboarding/entry_gate.dart';
import 'features/profile/photo_source.dart';
import 'features/profile/profile_gate.dart';
import 'theme/appearance.dart';
import 'features/photos/photo_crop.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Dev builds use Google's test ad units; prod has none until the Owner
  // creates the AdMob units (T-024).
  final s = await AppServices.open(devAds: currentFlavor() == Flavor.dev);
  final appearance = await Appearance.load(s.settings); // CR-010
  final photos = SystemPhotoPicker();
  final biometrics = LocalAuthBiometrics();
  final info = await PackageInfo.fromPlatform();
  final version = '${info.version} (${info.buildNumber})';
  // BAT-02 at app start (idempotent); a WorkManager schedule is a CR candidate.
  s.trash.purge();
  // BAT-03 at app start: re-arm the next 7 daily reminders (fire-and-forget).
  s.reminder.rearm();
  runApp(
    RestartScope(
      child: PagebloomApp(
        flavor: currentFlavor(),
        appearance: appearance,
        language: s.language,
        kit: s.uiKit,
        look: s.look,
        home: LockGate(
          lock: s.lock,
          biometrics: biometrics,
          child: EntryGate(
            privacy: s.privacy,
            analytics: s.analytics,
            child: ProfileGate(
              service: s.profile,
              photos: photos,
              cropper: showPhotoCrop,
              builder: (_, p) => PagebloomHome(
                services: s,
                profile: p,
                photos: photos,
                version: version,
                biometrics: biometrics,
                appearance: appearance,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
