import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/flavor.dart';
import 'app/shell/app_shell.dart';
import 'features/onboarding/entry_gate.dart';
import 'features/profile/photo_source.dart';
import 'features/profile/profile_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final s = await AppServices.open();
  runApp(
    PagebloomApp(
      flavor: currentFlavor(),
      home: EntryGate(
        privacy: s.privacy,
        analytics: s.analytics,
        child: ProfileGate(
          service: s.profile,
          photos: SystemPhotoPicker(),
          builder: (_, _) => const AppShell(),
        ),
      ),
    ),
  );
}
