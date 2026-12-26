// © 2026 G-SS CO.,LTD
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../core/gss/analytics.dart';
import '../../data/db/app_database.dart';
import '../../data/repos/entry_repository.dart';
import '../../data/repos/profile_repository.dart';
import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../../theme/page_skeleton.dart';
import '../entries/entry_card.dart';
import '../insights/feature_use.dart';
import '../insights/streak.dart';
import '../profile/avatars.dart';
import '../profile/profile_service.dart';
import '../styles/diary_style.dart';
import '../styles/today_hero.dart';

/// SCR-05 Today (FN-09): greeting, avatar, streak chip, mode switch, today's pages
/// and the New page button. No ad slot (RULE-04).
class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.profile,
    required this.profiles,
    required this.entries,
    required this.settings,
    required this.analytics,
    required this.onNewPage,
    required this.onOpenEntry,
    required this.onOpenProfile,
    this.insight,
    this.style,
    this.clock = DateTime.now,
  });

  final Profile profile;
  final ProfileService profiles;
  final EntryReader entries;
  final SettingsRepository settings;
  final GssAnalytics analytics;

  /// EVT-SCR05-01: opens SCR-06 with the mode from the switch.
  final void Function(String mode) onNewPage;

  /// EVT-SCR05-02: opens SCR-09.
  final void Function(String entryId) onOpenEntry;

  /// Avatar: opens SCR-14 and returns the saved profile (null when cancelled).
  final Future<Profile?> Function(Profile current) onOpenProfile;

  /// ITEM-SCR05-10 insight card (FN-23), below the mode switch.
  final Widget? insight;

  /// CR-035 diary style; null or Classic shows no hero.
  final ValueListenable<DiaryStyle>? style;

  final DateTime Function() clock;

  static const avatarKey = ValueKey('today.avatar');
  static const streakKey = ValueKey('today.streak');
  static const skipKey = ValueKey('today.skipUsed');
  static const emptyWriteKey = ValueKey('today.empty.write');
  static const emptyKey = ValueKey('today.empty');
  static const retryKey = ValueKey('today.retry');
  static const newPageKey = ValueKey('today.newPage');
  static const loadingKey = ValueKey('today.loading');
  static ValueKey<String> modeKey(String mode) => ValueKey('today.mode.$mode');
  static ValueKey<String> cardKey(String id) => EntryCard.cardKey(id);

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late Profile _profile = widget.profile;
  Uint8List? _photo;
  late String _today = localDateKey(widget.clock());
  late Stream<List<EntryRow>> _todayPages;
  late Stream<List<String>> _dates;
  Timer? _midnight;
  DateTime? _lastNewPage;

  @override
  void initState() {
    super.initState();
    _subscribe();
    _scheduleMidnight();
    _loadPhoto();
    _logFirstOpen();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }

  void _subscribe() {
    _todayPages = widget.entries.watchByLocalDate(_today);
    _dates = widget.entries.watchLiveDates();
  }

  /// What-if: the day changes while Today is open → list and streak refresh.
  void _scheduleMidnight() {
    final now = widget.clock();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(next.difference(now), () {
      if (!mounted) return;
      setState(() {
        _today = localDateKey(widget.clock());
        _subscribe();
      });
      _scheduleMidnight();
      _logFirstOpen();
    });
  }

  Future<void> _loadPhoto() async {
    final bytes = await widget.profiles.photoBytes(_profile);
    if (mounted) setState(() => _photo = bytes);
  }

  /// 10d: gss_feature_use{fn_id: FN-09} on the first open per day.
  Future<void> _logFirstOpen() => logFeatureUseOncePerDay(
    widget.settings,
    widget.analytics,
    'A004-FN-09',
    _today,
  );

  void _retry() => setState(_subscribe);

  /// EVT-SCR05-01 with a 500 ms debounce, so a double tap opens one editor.
  void _newPage() {
    final now = DateTime.now();
    if (_lastNewPage != null &&
        now.difference(_lastNewPage!) < const Duration(milliseconds: 500)) {
      return;
    }
    _lastNewPage = now;
    widget.onNewPage(_profile.mainMode);
  }

  /// EVT-SCR05-03: the switch sets the mode of the next page (TBL-06.main_mode).
  Future<void> _setMode(String mode) async {
    if (mode == _profile.mainMode) return;
    final saved = await widget.profiles.save(_profile.copyWith(mainMode: mode));
    if (mounted) setState(() => _profile = saved);
  }

  Future<void> _openProfile() async {
    final next = await widget.onOpenProfile(_profile);
    if (next == null || !mounted) return;
    setState(() {
      _profile = next;
      _photo = null;
    });
    _loadPhoto();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = _profile.displayName;
    return Scaffold(
      floatingActionButton: SizedBox.square(
        dimension: 64,
        child: FloatingActionButton(
          key: TodayScreen.newPageKey,
          tooltip: l10n.todayNewPage,
          onPressed: _newPage,
          child: const GlyphIcon(GssGlyph.add, size: 28),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        name == null
                            ? l10n.todayGreetingNoName
                            : l10n.todayGreeting(name),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: l10n.todayProfile,
                      excludeSemantics: true,
                      child: InkWell(
                        key: TodayScreen.avatarKey,
                        customBorder: RoundedRectangleBorder(
                          borderRadius: Brand.signature(16),
                        ),
                        onTap: _openProfile,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: AvatarView(
                            avatarRef: _profile.avatarRef,
                            photo: _photo,
                            size: 48,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              sliver: SliverToBoxAdapter(
                child: StreamBuilder<List<String>>(
                  stream: _dates,
                  builder: (context, snap) {
                    final s = computeStreak(
                      snap.data ?? const [],
                      widget.clock(),
                    );
                    return _StreakRow(streak: s);
                  },
                ),
              ),
            ),
            if (widget.style case final style?)
              ValueListenableBuilder<DiaryStyle>(
                valueListenable: style,
                builder: (context, s, _) => SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    s == DiaryStyle.classic ? 0 : 12,
                    20,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: TodayHero(
                      style: s,
                      entries: widget.entries,
                      now: widget.clock(),
                      name: name,
                      onNewPage: _newPage,
                      onOpenEntry: widget.onOpenEntry,
                    ),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              sliver: SliverToBoxAdapter(
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: 'work',
                      label: Text(
                        l10n.commonModeWork,
                        key: TodayScreen.modeKey('work'),
                      ),
                    ),
                    ButtonSegment(
                      value: 'personal',
                      label: Text(
                        l10n.commonModePersonal,
                        key: TodayScreen.modeKey('personal'),
                      ),
                    ),
                  ],
                  selected: {_profile.mainMode},
                  onSelectionChanged: (s) => _setMode(s.first),
                ),
              ),
            ),
            if (widget.insight != null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                sliver: SliverToBoxAdapter(child: widget.insight),
              ),
            StreamBuilder<List<EntryRow>>(
              stream: _todayPages,
              builder: (context, snap) {
                if (snap.hasError) return _ErrorState(onRetry: _retry);
                if (!snap.hasData) {
                  return const SliverToBoxAdapter(
                    child: PageSkeleton(
                      key: TodayScreen.loadingKey,
                      count: 2,
                      padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
                    ),
                  );
                }
                final pages = snap.data!;
                if (pages.isEmpty) return _EmptyState(onWrite: _newPage);
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                  sliver: SliverList.separated(
                    itemCount: pages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => RevealIn(
                      index: i,
                      child: EntryCard(
                        entry: pages[i],
                        onTap: () => widget.onOpenEntry(pages[i].id),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// ITEM-SCR05-03: hidden at 0, never red, never "you lost".
class _StreakRow extends StatelessWidget {
  const _StreakRow({required this.streak});
  final Streak streak;

  @override
  Widget build(BuildContext context) {
    if (streak.days == 0) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget chip(Key key, String text, Color bg, Color fg) => Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chip(
          TodayScreen.streakKey,
          l10n.todayStreak(streak.days),
          scheme.secondaryContainer,
          scheme.onSecondaryContainer,
        ),
        if (streak.skipUsed)
          chip(
            TodayScreen.skipKey,
            l10n.todaySkipUsed,
            scheme.surfaceContainerHighest,
            scheme.onSurfaceVariant,
          ),
      ],
    );
  }
}

/// ITEM-SCR05-06: text pointing at +, no extra button (one primary action).
/// A004-CR-055: the page art and its line are also a big target for the
/// same action, so a first-time user who taps the page gets the page.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onWrite});
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        key: TodayScreen.emptyKey,
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 96),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Same action as +, which stays the one button for screen
            // readers (ITEM-SCR05-06).
            ExcludeSemantics(
              child: InkWell(
                key: TodayScreen.emptyWriteKey,
                borderRadius: BorderRadius.circular(16),
                onTap: onWrite,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      _PageArt(color: theme.colorScheme.primary),
                      const SizedBox(height: 20),
                      Text(
                        AppLocalizations.of(context).todayEmpty,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: IconTheme(
                data: IconThemeData(color: theme.colorScheme.onSurfaceVariant),
                child: const GlyphIcon(GssGlyph.pointDownRight),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small code-drawn page illustration (no third-party art).
class _PageArt extends StatelessWidget {
  const _PageArt({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 72,
        height: 88,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          border: Border.all(color: color, width: 2),
          borderRadius: Brand.signature(14),
        ),
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
        child: Column(
          children: [
            for (final w in [1.0, 0.8, 0.6])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FractionallySizedBox(
                  widthFactor: w,
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Loading: skeleton cards (≤ 300 ms in practice).
/// Error (DB read): MSG-E-11 + Retry, no error codes (STD-SCR-08).
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              l10n.msgE11,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextButton(
              key: TodayScreen.retryKey,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: onRetry,
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}
