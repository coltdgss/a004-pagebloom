// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/glyphs.dart';
import '../../theme/swipe_back.dart';
import '../../theme/notched_nav.dart';
import '../../theme/ui_kit.dart';

/// Tabs (P-017): Today / History / Stats / Settings. Tab screens arrive in later tasks
/// (T-008 Today, History, Stats, Settings); until then each tab is an empty page.
enum AppTab { today, history, stats, settings }

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.pages = const {},
    this.initial = AppTab.today,
  });

  /// Tab bodies; a missing tab shows an empty page.
  final Map<AppTab, Widget> pages;
  final AppTab initial;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late AppTab _tab = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = {
      AppTab.today: l10n.tabToday,
      AppTab.history: l10n.tabHistory,
      AppTab.stats: l10n.tabStats,
      AppTab.settings: l10n.tabSettings,
    };
    final floating = KitLook.of(context).nav == KitNav.floating;
    const glyphs = {
      AppTab.today: GssGlyph.today,
      AppTab.history: GssGlyph.history,
      AppTab.stats: GssGlyph.stats,
      AppTab.settings: GssGlyph.settings,
    };
    // CR-036 (Owner 21/12): system Back on History, Stats or Settings goes
    // to Today first; only Back on Today leaves the app.
    return PopScope(
      canPop: _tab == AppTab.today,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = AppTab.today);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          // CR-040: a quick flick left or right moves between tabs.
          child: TabSwipe(
            onNext: _tab.index < AppTab.values.length - 1
                ? () => setState(() => _tab = AppTab.values[_tab.index + 1])
                : null,
            onPrevious: _tab.index > 0
                ? () => setState(() => _tab = AppTab.values[_tab.index - 1])
                : null,
            child: IndexedStack(
              index: _tab.index,
              children: [
                for (final t in AppTab.values)
                  KeyedSubtree(
                    key: ValueKey(t),
                    // Hidden tabs stay alive but stop animating (CR-034).
                    child: TickerMode(
                      enabled: t == _tab,
                      child: widget.pages[t] ?? const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: KitLook.of(context).nav == KitNav.notched
            ? SafeArea(
                top: false,
                child: NotchedNav(
                  selected: _tab.index,
                  onSelect: (i) => setState(() => _tab = AppTab.values[i]),
                  items: [
                    for (final t in AppTab.values)
                      (glyph: glyphs[t]!, label: labels[t]!),
                  ],
                ),
              )
            : _nav(
                context,
                NavigationBar(
                  height: floating ? 64 : null,
                  backgroundColor: floating ? Colors.transparent : null,
                  selectedIndex: _tab.index,
                  onDestinationSelected: (i) =>
                      setState(() => _tab = AppTab.values[i]),
                  destinations: [
                    for (final t in AppTab.values)
                      NavigationDestination(
                        icon: GlyphIcon(glyphs[t]!),
                        selectedIcon: GlyphIcon(glyphs[t]!, filled: true),
                        label: labels[t]!,
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  /// CR-048: the Interface style can float the tab bar as a pill.
  Widget _nav(BuildContext context, Widget bar) {
    if (KitLook.of(context).nav != KitNav.floating) return bar;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: FloatingNav(child: bar),
      ),
    );
  }
}
