import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/flavor.dart';
import 'app/shell/app_shell.dart';
import 'core/gss/adapters/memory_store.dart';
import 'core/gss/adapters/mobile_ads_adapter.dart';
import 'core/gss/adapters/noop_ports.dart';
import 'core/gss/adapters/ump_consent_adapter.dart';
import 'core/gss/analytics.dart';
import 'core/gss/privacy_service.dart';
import 'features/onboarding/entry_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final analytics = GssAnalytics(NoopAnalyticsPort());
  final privacy = PrivacyService(
    store: MemoryPrivacyStore(),
    ageSignal: NoAgeSignalPort(),
    consent: UmpConsentAdapter(),
    ads: MobileAdsAdapter(),
    analytics: analytics,
  );
  runApp(PagebloomApp(
    flavor: currentFlavor(),
    home: EntryGate(privacy: privacy, analytics: analytics, child: const AppShell()),
  ));
}
