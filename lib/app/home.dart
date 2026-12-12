import 'package:material_ui/material_ui.dart';

import '../data/repos/profile_repository.dart';
import '../features/editor/editor_screen.dart';
import '../features/history/history_screen.dart';
import '../features/profile/photo_source.dart';
import '../features/profile/profile_screen.dart';
import '../features/today/today_screen.dart';
import 'bootstrap.dart';
import 'shell/app_shell.dart';

/// The tab shell with its screens wired to the app services.
class PagebloomHome extends StatelessWidget {
  const PagebloomHome({
    super.key,
    required this.services,
    required this.profile,
    required this.photos,
  });

  final AppServices services;
  final Profile profile;
  final PhotoSource photos;

  Future<Profile?> _openProfile(BuildContext context, Profile current) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          service: services.profile,
          photos: photos,
          initial: current,
        ),
      ),
    );
    return saved == true ? services.profile.load() : null;
  }

  /// EVT-SCR05-01 → SCR-06 (new page in the switch mode).
  void _newPage(BuildContext context, String mode) {
    Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => EditorScreen(
          mode: mode,
          reader: services.entries,
          writer: services.writer,
          drafts: services.drafts,
          analytics: services.analytics,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      pages: {
        AppTab.today: TodayScreen(
          profile: profile,
          profiles: services.profile,
          entries: services.entries,
          settings: services.settings,
          analytics: services.analytics,
          onNewPage: (mode) => _newPage(context, mode),
          // SCR-09 page view arrives in T-014.
          onOpenEntry: (_) {},
          onOpenProfile: (p) => _openProfile(context, p),
        ),
        AppTab.history: HistoryScreen(
          entries: services.entries,
          settings: services.settings,
          analytics: services.analytics,
          onOpenEntry: (_) {}, // SCR-09 page view arrives in T-014.
          onNewPage: () async {
            final p = await services.profile.load();
            if (context.mounted) {
              _newPage(context, p?.mainMode ?? profile.mainMode);
            }
          },
        ),
      },
    );
  }
}
