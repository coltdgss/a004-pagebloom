import 'package:material_ui/material_ui.dart';

import '../data/repos/profile_repository.dart';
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
          // SCR-06 editor and SCR-09 page view arrive in T-009 and T-014.
          onNewPage: (_) {},
          onOpenEntry: (_) {},
          onOpenProfile: (p) => _openProfile(context, p),
        ),
      },
    );
  }
}
