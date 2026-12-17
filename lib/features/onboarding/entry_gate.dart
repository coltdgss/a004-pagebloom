// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../core/gss/analytics.dart';
import '../../core/gss/privacy_service.dart';
import '../../core/gss/screens/age_check_screen.dart';
import '../../l10n/gen/app_localizations.dart';

/// First-run gate (FN-19): SCR-02 age check, then SCR-03 consent (STD-SCR-01: the UMP
/// form drawn by the SDK inside PrivacyService), then [child]. SCR-04 Welcome (T-006)
/// will slot in after consent.
class EntryGate extends StatefulWidget {
  const EntryGate({
    super.key,
    required this.privacy,
    required this.analytics,
    required this.child,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final PrivacyService privacy;
  final GssAnalytics analytics;
  final Widget child;
  final DateTime Function() clock;

  @override
  State<EntryGate> createState() => _EntryGateState();
}

enum _Step { starting, age, done }

class _EntryGateState extends State<EntryGate> {
  _Step _step = _Step.starting;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final needsAge = await widget.privacy.start(); // EVT-SCR02-01
    if (!mounted) return;
    setState(() => _step = needsAge ? _Step.age : _Step.done);
  }

  Future<void> _onYear(int year) async {
    await widget.privacy.setBirthYear(
      year,
    ); // EVT-SCR02-02, then UMP (EVT-SCR03-01)
    // Logged only once the band allows analytics; never the year (SCR-02 10d).
    await widget.analytics.logEvent('gss_onboarding_step', {
      'step': 'age',
      'index': 0,
    });
    await widget.analytics.logEvent('gss_onboarding_step', {
      'step': 'consent',
      'index': 1,
    });
    if (mounted) setState(() => _step = _Step.done);
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case _Step.starting:
        return const Scaffold(body: SizedBox.expand());
      case _Step.age:
        final l10n = AppLocalizations.of(context);
        return AgeCheckScreen(
          title: l10n.ageTitle,
          continueLabel: l10n.ageContinue,
          now: widget.clock(),
          onYearChosen: _onYear,
        );
      case _Step.done:
        return widget.child;
    }
  }
}
