// © 2026 G-SS CO.,LTD
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../page_blocks.dart';

/// REPO-ENTRY-R: reads the entry aggregate (entry, media_item, tag, entry_tag).
class EntryReader {
  EntryReader(this._db);
  final AppDatabase _db;

  Future<EntryRow?> byId(String id) => (_db.select(
    _db.entries,
  )..where((e) => e.id.equals(id))).getSingleOrNull();

  /// Live entries (not in Trash), newest first.
  Stream<List<EntryRow>> watchLive() =>
      (_db.select(_db.entries)
            ..where((e) => e.deletedAt.isNull())
            ..orderBy([(e) => OrderingTerm.desc(e.createdAt)]))
          .watch();

  Future<List<EntryRow>> byLocalDate(String localDate) =>
      (_db.select(_db.entries)
            ..where((e) => e.localDate.equals(localDate) & e.deletedAt.isNull())
            ..orderBy([(e) => OrderingTerm.desc(e.createdAt)]))
          .get();

  /// Distinct local dates (yyyy-MM-dd) that have at least one live entry,
  /// newest first. Watched so streaks refresh after a save or a delete.
  Stream<List<String>> watchLiveDates() {
    final date = _db.entries.localDate;
    final q = _db.selectOnly(_db.entries, distinct: true)
      ..addColumns([date])
      ..where(_db.entries.deletedAt.isNull())
      ..orderBy([OrderingTerm.desc(date)]);
    return q.map((r) => r.read(date)!).watch();
  }

  /// Distinct local dates with a live entry, once (BAT-04 widget refresh).
  Future<List<String>> liveDates() {
    final date = _db.entries.localDate;
    final q = _db.selectOnly(_db.entries, distinct: true)
      ..addColumns([date])
      ..where(_db.entries.deletedAt.isNull());
    return q.map((r) => r.read(date)!).get();
  }

  /// Live pages and the number of distinct days with a page (FN-22 eligibility).
  Future<({int pages, int days})> liveStats() async {
    final row = await _db
        .customSelect(
          'SELECT COUNT(*) AS pages, COUNT(DISTINCT local_date) AS days '
          'FROM entry WHERE deleted_at IS NULL',
          readsFrom: {_db.entries},
        )
        .getSingle();
    return (pages: row.read<int>('pages'), days: row.read<int>('days'));
  }

  /// Creation times of live entries created at or after [from] (RULE-14).
  Future<List<DateTime>> createdSince(DateTime from) async {
    final c = _db.entries.createdAt;
    final q = _db.selectOnly(_db.entries)
      ..addColumns([c])
      ..where(_db.entries.deletedAt.isNull() & c.isBiggerOrEqualValue(from));
    return q.map((r) => r.read(c)!.toLocal()).get();
  }

  /// Live entries with local dates in [from]..[to] (yyyy-MM-dd, inclusive),
  /// watched (SVC-06 calendar month, RULE-03).
  Stream<List<EntryRow>> watchDateRange(String from, String to) =>
      (_db.select(_db.entries)
            ..where(
              (e) =>
                  e.localDate.isBetweenValues(from, to) & e.deletedAt.isNull(),
            )
            ..orderBy([(e) => OrderingTerm.desc(e.createdAt)]))
          .watch();

  /// CR-035 keepsake drawer: the newest photos, scans and voice notes of
  /// live pages, one row per media item, watched.
  Stream<List<({EntryRow entry, String kind})>> watchKept({int limit = 12}) {
    final q =
        _db.select(_db.mediaItems).join([
            innerJoin(
              _db.entries,
              _db.entries.id.equalsExp(_db.mediaItems.entryId),
            ),
          ])
          ..where(_db.entries.deletedAt.isNull())
          // Ties (one page, several keepsakes) keep a steady order.
          ..orderBy([
            OrderingTerm.desc(_db.entries.createdAt),
            OrderingTerm.desc(_db.mediaItems.kind),
            OrderingTerm.asc(_db.mediaItems.id),
          ])
          ..limit(limit);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          (
            entry: r.readTable(_db.entries),
            kind: r.readTable(_db.mediaItems).kind,
          ),
      ],
    );
  }

  /// Live entries of one local day, newest first, watched.
  Stream<List<EntryRow>> watchByLocalDate(String localDate) =>
      (_db.select(_db.entries)
            ..where((e) => e.localDate.equals(localDate) & e.deletedAt.isNull())
            ..orderBy([(e) => OrderingTerm.desc(e.createdAt)]))
          .watch();

  /// SVC-06 search (SCR-10): live entries whose text or a tag contains [query]
  /// (case-insensitive for Latin letters, at least 2 characters, else ignored)
  /// and that carry [tag] when given. Newest first, at most [limit]. Runs on
  /// the encrypted DB only; nothing leaves the device.
  Stream<List<EntryRow>> watchSearch({
    String query = '',
    String? tag,
    int limit = 30,
    String? from,
    String? to,
  }) {
    final q = _db.select(_db.entries)..where((e) => e.deletedAt.isNull());
    // CR-041 date jump: local dates in from..to (yyyy-MM-dd, inclusive).
    if (from != null && to != null) {
      q.where((e) => e.localDate.isBetweenValues(from, to));
    }
    final text = query.trim();
    if (text.length >= 2) {
      final like = '%${_escapeLike(text)}%';
      q.where(
        (e) =>
            e.body.like(like, escapeChar: r'\') |
            // CR-029: the page title is searched too.
            e.title.like(like, escapeChar: r'\') |
            existsQuery(
              _tagLink(e)..where(_db.tags.name.like(like, escapeChar: r'\')),
            ),
      );
    }
    if (tag != null) {
      q.where(
        (e) => existsQuery(_tagLink(e)..where(_db.tags.name.equals(tag))),
      );
    }
    q
      ..orderBy([(e) => OrderingTerm.desc(e.createdAt)])
      ..limit(limit);
    return q.watch();
  }

  JoinedSelectStatement<HasResultSet, dynamic> _tagLink($EntriesTable e) =>
      _db.selectOnly(_db.entryTags)
        ..addColumns([_db.entryTags.entryId])
        ..join([
          innerJoin(_db.tags, _db.tags.id.equalsExp(_db.entryTags.tagId)),
        ])
        ..where(_db.entryTags.entryId.equalsExp(e.id));

  static String _escapeLike(String s) =>
      s.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}');

  /// Most used tags on live entries (SCR-10 ITEM-03), at most [limit].
  Stream<List<String>> watchTopTags({int limit = 10}) => _db
      .customSelect(
        'SELECT t.name AS name, COUNT(*) AS uses FROM tag t '
        'JOIN entry_tag et ON et.tag_id = t.id '
        'JOIN entry e ON e.id = et.entry_id '
        'WHERE e.deleted_at IS NULL '
        'GROUP BY t.id ORDER BY uses DESC, t.name ASC LIMIT ?',
        variables: [Variable.withInt(limit)],
        readsFrom: {_db.tags, _db.entryTags, _db.entries},
      )
      .watch()
      .map((rows) => [for (final r in rows) r.read<String>('name')]);

  /// Pages in Trash, oldest deletion first (SCR-19), watched.
  Stream<List<EntryRow>> watchTrash() =>
      (_db.select(_db.entries)
            ..where((e) => e.deletedAt.isNotNull())
            ..orderBy([(e) => OrderingTerm.asc(e.deletedAt)]))
          .watch();

  Future<List<EntryRow>> trash() =>
      (_db.select(_db.entries)
            ..where((e) => e.deletedAt.isNotNull())
            ..orderBy([(e) => OrderingTerm.desc(e.deletedAt)]))
          .get();

  Future<List<MediaItemRow>> media(String entryId) => (_db.select(
    _db.mediaItems,
  )..where((m) => m.entryId.equals(entryId))).get();

  Future<List<String>> tags(String entryId) {
    final q =
        _db.select(_db.tags).join([
            innerJoin(
              _db.entryTags,
              _db.entryTags.tagId.equalsExp(_db.tags.id),
            ),
          ])
          ..where(_db.entryTags.entryId.equals(entryId))
          ..orderBy([OrderingTerm.asc(_db.tags.name)]);
    return q.map((r) => r.readTable(_db.tags).name).get();
  }
}

/// Fields the editor sets on an entry.
class EntryDraft {
  const EntryDraft({
    required this.mode,
    required this.mood,
    required this.localDate,
    this.body = '',
    this.layoutId,
    this.frameId,
    this.colour,
    this.stickerJson,
    this.blocksJson,
    this.tags = const [],
    this.createdAt,
    this.title,
    this.stampedAtMs,
    this.addMedia = const [],
    this.removeMediaIds = const [],
  });

  final String mode;
  final int mood;
  final String localDate;
  final String body;
  final String? layoutId;
  final String? frameId;
  final String? colour;
  final String? stickerJson;

  /// CR-016 block list (PageBlocks.encode). When set, the writer stores
  /// PageBlocks.plainText of it as `body`, so search and export keep working.
  final String? blocksJson;
  final List<String> tags;

  String get storedBody => blocksJson == null
      ? body
      : PageBlocks.plainText(PageBlocks.decode(blocksJson!));

  /// Page date/time when the user back-dates it (SCR-06 date button); null = now.
  final DateTime? createdAt;

  /// CR-029: page title; null or blank = cards use the first line.
  final String? title;

  /// CR-029: exact moment the user ticked the date (ms since epoch), or null.
  final int? stampedAtMs;

  String? get storedTitle {
    final t = title?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  /// Files already encrypted into the media store, attached on save (TBL-02).
  final List<NewMedia> addMedia;

  /// media_item ids removed from the page on save.
  final List<String> removeMediaIds;
}

/// A media_item row to add (the file is already in the media store).
class NewMedia {
  const NewMedia({
    required this.kind,
    required this.fileName,
    required this.bytes,
    this.durationMs,
    this.id,
  });

  /// The media_item id, when the page's blocks already point at it (photos
  /// and scans, T-011); null lets the repository pick one.
  final String? id;

  /// CODE-MEDIA: photo | scan | voice.
  final String kind;
  final String fileName;
  final int bytes;
  final int? durationMs;
}

/// REPO-ENTRY-W: writes the entry aggregate. Every write is one transaction.
class EntryWriter {
  EntryWriter(this._db, {DateTime Function()? clock, String Function()? newId})
    : _clock = clock ?? DateTime.now,
      _newId = newId ?? const Uuid().v7;

  final AppDatabase _db;
  final DateTime Function() _clock;
  final String Function() _newId;

  Future<String> create(EntryDraft d) => _db.transaction(() async {
    final now = _clock();
    final id = _newId();
    await _db
        .into(_db.entries)
        .insert(
          EntriesCompanion.insert(
            id: id,
            createdAt: d.createdAt ?? now,
            updatedAt: now,
            localDate: d.localDate,
            mode: d.mode,
            mood: d.mood,
            body: Value(d.storedBody),
            layoutId: Value(d.layoutId),
            frameId: Value(d.frameId),
            colour: Value(d.colour),
            stickerJson: Value(d.stickerJson),
            blocksJson: Value(d.blocksJson),
            title: Value(d.storedTitle),
            stampedAtMs: Value(d.stampedAtMs),
          ),
        );
    await _setTags(id, d.tags);
    await _addMedia(id, d.addMedia);
    return id;
  });

  /// Returns the file names of removed media, to delete from the file store.
  Future<List<String>> update(String id, EntryDraft d) =>
      _db.transaction(() async {
        await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
          EntriesCompanion(
            localDate: Value(d.localDate),
            createdAt: d.createdAt == null
                ? const Value.absent()
                : Value(d.createdAt!),
            mode: Value(d.mode),
            mood: Value(d.mood),
            body: Value(d.storedBody),
            layoutId: Value(d.layoutId),
            frameId: Value(d.frameId),
            colour: Value(d.colour),
            stickerJson: Value(d.stickerJson),
            blocksJson: Value(d.blocksJson),
            title: Value(d.storedTitle),
            stampedAtMs: Value(d.stampedAtMs),
            updatedAt: Value(_clock()),
          ),
        );
        await _setTags(id, d.tags);
        await _addMedia(id, d.addMedia);
        if (d.removeMediaIds.isEmpty) return const <String>[];
        final gone =
            _db.mediaItems.entryId.equals(id) &
            _db.mediaItems.id.isIn(d.removeMediaIds);
        final files = await (_db.select(
          _db.mediaItems,
        )..where((_) => gone)).map((m) => m.fileName).get();
        await (_db.delete(_db.mediaItems)..where((_) => gone)).go();
        return files;
      });

  Future<void> _addMedia(String entryId, List<NewMedia> items) async {
    for (final m in items) {
      await _db
          .into(_db.mediaItems)
          .insert(
            MediaItemsCompanion.insert(
              id: m.id ?? _newId(),
              entryId: entryId,
              kind: m.kind,
              fileName: m.fileName,
              bytes: m.bytes,
              durationMs: Value(m.durationMs),
            ),
          );
    }
  }

  /// Moves an entry to Trash.
  Future<void> moveToTrash(String id) =>
      (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
        EntriesCompanion(deletedAt: Value(_clock())),
      );

  Future<void> restore(String id) =>
      (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
        const EntriesCompanion(deletedAt: Value(null)),
      );

  /// SCR-19 Delete now: removes one page from Trash for good. Returns its media
  /// file names to delete from the file store. A page not in Trash is kept.
  Future<List<String>> deleteNow(String id) => _db.transaction(() async {
    final row =
        await (_db.select(_db.entries)
              ..where((e) => e.id.equals(id) & e.deletedAt.isNotNull()))
            .getSingleOrNull();
    if (row == null) return const <String>[];
    final files = await (_db.select(
      _db.mediaItems,
    )..where((m) => m.entryId.equals(id))).map((m) => m.fileName).get();
    await (_db.delete(_db.entries)..where((e) => e.id.equals(id))).go();
    return files;
  });

  /// BAT-02: deletes entries in Trash for more than [age]. Returns the media file names
  /// to delete from the file store. Idempotent.
  Future<List<String>> purgeTrash({Duration age = const Duration(days: 30)}) =>
      _db.transaction(() async {
        final cutoff = _clock().subtract(age);
        final old = await (_db.select(
          _db.entries,
        )..where((e) => e.deletedAt.isSmallerThanValue(cutoff))).get();
        if (old.isEmpty) return const <String>[];
        final ids = old.map((e) => e.id).toList();
        final files = await (_db.select(
          _db.mediaItems,
        )..where((m) => m.entryId.isIn(ids))).map((m) => m.fileName).get();
        await (_db.delete(_db.entries)..where((e) => e.id.isIn(ids))).go();
        return files;
      });

  Future<void> _setTags(String entryId, List<String> names) async {
    await (_db.delete(
      _db.entryTags,
    )..where((t) => t.entryId.equals(entryId))).go();
    for (final raw in names.toSet()) {
      final name = raw.trim().toLowerCase();
      if (name.isEmpty) continue;
      await _db
          .into(_db.tags)
          .insert(
            TagsCompanion.insert(name: name),
            mode: InsertMode.insertOrIgnore,
          );
      final tag = await (_db.select(
        _db.tags,
      )..where((t) => t.name.equals(name))).getSingle();
      await _db
          .into(_db.entryTags)
          .insert(
            EntryTagsCompanion.insert(entryId: entryId, tagId: tag.id),
            mode: InsertMode.insertOrIgnore,
          );
    }
  }
}
