// © 2026 G-SS CO.,LTD

import '../../data/db/app_database.dart';
import '../../data/repos/settings_repository.dart';
import 'insight_engine.dart';
import 'streak.dart';

/// Reads [PageFact]s. The query lists its columns and never selects
/// `entry.body` (RULE-13, AC FN23-05).
class InsightFactsReader {
  InsightFactsReader(this._db);
  final AppDatabase _db;

  static const sql =
      'SELECT e.id, e.created_at, e.local_date, e.mode, e.mood, '
      "EXISTS(SELECT 1 FROM media_item m WHERE m.entry_id = e.id AND m.kind IN ('photo', 'scan')) AS has_photo, "
      '(SELECT group_concat(t.name, char(31)) FROM entry_tag et JOIN tag t ON t.id = et.tag_id WHERE et.entry_id = e.id) AS tags '
      'FROM entry e WHERE e.deleted_at IS NULL';

  Future<List<PageFact>> load() async {
    final rows = await _db
        .customSelect(
          sql,
          readsFrom: {_db.entries, _db.mediaItems, _db.tags, _db.entryTags},
        )
        .get();
    return [
      for (final r in rows)
        PageFact(
          id: r.read<String>('id'),
          createdAt: r.read<DateTime>('created_at').toLocal(),
          localDate: r.read<String>('local_date'),
          mode: r.read<String>('mode'),
          mood: r.read<int>('mood'),
          hasPhoto: r.read<bool>('has_photo'),
          tags: (r.readNullable<String>('tags') ?? '')
              .split('\u001f')
              .where((t) => t.isNotEmpty)
              .toSet(),
        ),
    ];
  }
}

/// SVC-14 InsightsService (FN-23, CR-013). On device only; settings in TBL-07:
/// `insights.enabled` (absent = on) and `insights.dismissed.<kind>` (date).
class InsightsService {
  InsightsService({
    required this.facts,
    required this.settings,
    required this.reminderMinutes,
    required this.backoff,
    this.clock = DateTime.now,
  });

  final Future<List<PageFact>> Function() facts;
  final SettingsRepository settings;

  /// Current reminder time in minutes after midnight, or null when off.
  final Future<int?> Function() reminderMinutes;

  /// RULE-14 back-off state from the reminder service.
  final Future<bool> Function() backoff;
  final DateTime Function() clock;

  static const enabledKey = 'insights.enabled';
  static String dismissedKey(InsightKind k) => 'insights.dismissed.${k.name}';

  Future<bool> enabled() async => await settings.read(enabledKey) != 'false';

  Future<void> setEnabled(bool on) =>
      on ? settings.delete(enabledKey) : settings.write(enabledKey, 'false');

  /// Every current insight (SCR-12 list). Empty when insights are off; then
  /// nothing is read or computed (AC FN23-05).
  Future<List<Insight>> all() async {
    if (!await enabled()) return const [];
    final ctx = InsightContext(
      now: clock(),
      reminderMinutes: await reminderMinutes(),
      backoff: await backoff(),
    );
    return computeInsights(await facts(), ctx);
  }

  /// The one card for Today: the highest priority kind not closed in the last
  /// 14 days (AC FN23-04).
  Future<Insight?> todayCard() async {
    final today = DateTime(clock().year, clock().month, clock().day);
    for (final i in await all()) {
      final v = await settings.read(dismissedKey(i.kind));
      final at = v == null ? null : DateTime.tryParse(v);
      if (at != null &&
          today.difference(at).inDays < InsightRules.cooldownDays) {
        continue;
      }
      return i;
    }
    return null;
  }

  Future<void> dismiss(InsightKind kind) =>
      settings.write(dismissedKey(kind), localDateKey(clock()));
}
