// © 2026 G-SS CO.,LTD
import '../../l10n/gen/app_localizations.dart';

/// Mood word per mode and level (RULE-01: colour is never the only signal).
String moodWord(AppLocalizations l10n, String mode, int level) {
  final work = [
    l10n.moodWork1,
    l10n.moodWork2,
    l10n.moodWork3,
    l10n.moodWork4,
    l10n.moodWork5,
  ];
  final personal = [
    l10n.moodPersonal1,
    l10n.moodPersonal2,
    l10n.moodPersonal3,
    l10n.moodPersonal4,
    l10n.moodPersonal5,
  ];
  return (mode == 'work' ? work : personal)[level.clamp(1, 5) - 1];
}
