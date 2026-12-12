// © 2026 G-SS CO.,LTD
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import '../../data/db/app_database.dart';
import '../../data/media/media_store.dart';
import '../../l10n/gen/app_localizations.dart';
import '../insights/mood.dart';
import 'backup_file.dart';

/// SVC-11 (FN-20, ADR-0002): password backup file, plain-text export and
/// delete all. Nothing here touches the network (AC FN20-03).
class BackupService {
  BackupService({
    required this.db,
    required this.media,
    this.kdf = const KdfParams(),
  });

  final AppDatabase db;
  final MediaStore media;
  final KdfParams kdf;

  /// Manifest format inside the `.pbk`; bump with the DB schema.
  static const manifestVersion = 1;

  /// Settings that stay with the device and are asked again (AC FN20-01):
  /// consent and age (`gss.`), the PIN (`lock.`), and per-device state.
  static bool deviceOnly(String key) =>
      key.startsWith('gss.') ||
      key.startsWith('lock.') ||
      key.startsWith('feature_use.') ||
      key == 'editor.draft' ||
      key == 'reminder_time';

  static const _ownPhoto = 'own_photo';

  /// EVT-SCR17-01. [progress] gets 0..1. Throws [BackupError.writeFailed].
  Future<void> export(
    File out,
    String password, {
    void Function(double done)? progress,
  }) async {
    PbkWriter? w;
    try {
      w = await PbkWriter.open(out, password, kdf: kdf);
      final mediaRows = await db.select(db.mediaItems).get();
      final profile = await db.select(db.profiles).getSingleOrNull();
      final files = <String>{
        for (final m in mediaRows) m.fileName,
        if (profile?.avatarKind == _ownPhoto && profile?.avatarRef != null)
          profile!.avatarRef!,
      }.toList();
      final manifest = await _manifest(profile);
      await w.add(
        PbkFormat.kindManifest,
        '',
        utf8.encode(jsonEncode(manifest)),
      );
      for (var i = 0; i < files.length; i++) {
        await w.add(PbkFormat.kindMedia, files[i], await media.read(files[i]));
        progress?.call((i + 1) / (files.length + 1));
      }
      await w.close();
      progress?.call(1);
    } on Object {
      await w?.abort();
      if (await out.exists()) await out.delete();
      throw const BackupException(BackupError.writeFailed);
    }
  }

  Future<Map<String, Object?>> _manifest(ProfileRow? profile) async => {
    'version': manifestVersion,
    'schema': db.schemaVersion,
    'entries': [for (final r in await db.select(db.entries).get()) r.toJson()],
    'media': [for (final r in await db.select(db.mediaItems).get()) r.toJson()],
    'tags': [for (final r in await db.select(db.tags).get()) r.toJson()],
    // CR-020: parents first, so restore can insert in file order.
    'branches': [
      for (final r
          in await db.select(db.branches).get()
            ..sort(_parentsFirst))
        r.toJson(),
    ],
    'entryTags': [
      for (final r in await db.select(db.entryTags).get()) r.toJson(),
    ],
    'templates': [
      for (final r in await db.select(db.templateStates).get()) r.toJson(),
    ],
    'entitlements': [
      for (final r in await db.select(db.entitlements).get()) r.toJson(),
    ],
    'profile': profile?.toJson(),
    'settings': [
      for (final r in await db.select(db.settings).get())
        if (!deviceOnly(r.key)) r.toJson(),
    ],
  };

  /// EVT-SCR17-02: replaces everything with the file's content. A wrong
  /// password, a damaged file or any failure leaves the current data as it was.
  Future<void> import(
    File file,
    String password, {
    void Function(double done)? progress,
  }) async {
    final reader = await PbkReader.open(file, password);
    final added = <String>[];
    try {
      final first = await reader.next();
      if (first == null || first.kind != PbkFormat.kindManifest) {
        throw const BackupException(BackupError.wrongPasswordOrDamaged);
      }
      final m = _decodeManifest(first.data);
      final renamed = <String, String>{};
      for (var r = await reader.next(); r != null; r = await reader.next()) {
        if (r.kind != PbkFormat.kindMedia) continue;
        final name = await media.put(r.data);
        added.add(name);
        renamed[r.name] = name;
        progress?.call((await reader.position()) / reader.length);
      }
      final oldFiles = await _replaceAll(m, renamed);
      await media.delete(oldFiles);
      progress?.call(1);
    } on Object {
      await media.delete(added);
      rethrow;
    } finally {
      await reader.close();
    }
  }

  Map<String, dynamic> _decodeManifest(List<int> bytes) {
    final Map<String, dynamic> m;
    try {
      m = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } on Object {
      throw const BackupException(BackupError.wrongPasswordOrDamaged);
    }
    final v = m['version'];
    final schema = m['schema'];
    if (v is! int || schema is! int) {
      throw const BackupException(BackupError.wrongPasswordOrDamaged);
    }
    if (v > manifestVersion || schema > db.schemaVersion) {
      throw const BackupException(BackupError.newerVersion);
    }
    return m;
  }

  static int _parentsFirst(BranchRow a, BranchRow b) =>
      (a.parentId == null ? 0 : 1) - (b.parentId == null ? 0 : 1);

  List<Map<String, dynamic>> _list(Map<String, dynamic> m, String k) => [
    for (final e in (m[k] as List? ?? const [])) e as Map<String, dynamic>,
  ];

  /// One transaction; returns the media files that are no longer used.
  Future<List<String>> _replaceAll(
    Map<String, dynamic> m,
    Map<String, String> renamed,
  ) {
    String mapName(String n) =>
        renamed[n] ??
        (throw const BackupException(BackupError.wrongPasswordOrDamaged));
    return db.transaction(() async {
      final old = <String>[
        for (final r in await db.select(db.mediaItems).get()) r.fileName,
      ];
      final oldProfile = await db.select(db.profiles).getSingleOrNull();
      if (oldProfile?.avatarKind == _ownPhoto &&
          oldProfile?.avatarRef != null) {
        old.add(oldProfile!.avatarRef!);
      }
      await db.delete(db.entryTags).go();
      await db.delete(db.mediaItems).go();
      await db.delete(db.entries).go();
      await db.delete(db.tags).go();
      await db.delete(db.branches).go(); // after entries (TBL-01.branch_id)
      await db.delete(db.templateStates).go();
      await db.delete(db.entitlements).go();
      await db.delete(db.profiles).go();
      final keep = await _deviceKeys();
      await (db.delete(db.settings)..where((s) => s.key.isNotIn(keep))).go();

      await db.batch((b) {
        // Branches before entries (foreign key); older files have none.
        b.insertAll(
          db.branches,
          [for (final j in _list(m, 'branches')) BranchRow.fromJson(j)]
            ..sort(_parentsFirst),
        );
        b.insertAll(db.entries, [
          for (final j in _list(m, 'entries')) EntryRow.fromJson(j),
        ]);
        b.insertAll(db.tags, [
          for (final j in _list(m, 'tags')) TagRow.fromJson(j),
        ]);
        b.insertAll(db.mediaItems, [
          for (final j in _list(m, 'media'))
            MediaItemRow.fromJson(j)
                .copyWith(fileName: mapName(j['fileName'] as String)),
        ]);
        b.insertAll(db.entryTags, [
          for (final j in _list(m, 'entryTags')) EntryTagRow.fromJson(j),
        ]);
        b.insertAll(db.templateStates, [
          for (final j in _list(m, 'templates')) TemplateStateRow.fromJson(j),
        ]);
        b.insertAll(db.entitlements, [
          for (final j in _list(m, 'entitlements')) EntitlementRow.fromJson(j),
        ]);
        for (final j in _list(m, 'settings')) {
          final s = SettingRow.fromJson(j);
          if (!deviceOnly(s.key)) {
            b.insert(db.settings, s, mode: InsertMode.insertOrReplace);
          }
        }
      });
      final p = m['profile'];
      if (p is Map<String, dynamic>) {
        var row = ProfileRow.fromJson(p);
        if (row.avatarKind == _ownPhoto && row.avatarRef != null) {
          row = row.copyWith(avatarRef: Value(mapName(row.avatarRef!)));
        }
        await db.into(db.profiles).insert(row);
      }
      return old;
    });
  }

  Future<List<String>> _deviceKeys() async => [
    for (final r in await db.select(db.settings).get())
      if (deviceOnly(r.key)) r.key,
  ];

  /// EVT-SCR17-04 (STD-SCR-10): live pages as plain text, oldest first:
  /// date, mood word, mode, tags and text. No media.
  Future<void> exportText(File out) async {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final rows =
        await (db.select(db.entries)
              ..where((e) => e.deletedAt.isNull())
              ..orderBy([(e) => OrderingTerm.asc(e.createdAt)]))
            .get();
    final tagRows = await db.select(db.tags).get();
    final tagName = {for (final t in tagRows) t.id: t.name};
    final links = await db.select(db.entryTags).get();
    final tagsOf = <String, List<String>>{};
    for (final l in links) {
      final n = tagName[l.tagId];
      if (n != null) tagsOf.putIfAbsent(l.entryId, () => []).add(n);
    }
    await initializeDateFormatting('en');
    final fmt = DateFormat.yMMMMEEEEd('en').add_jm();
    final sink = out.openWrite();
    try {
      for (final e in rows) {
        final mode = e.mode == 'work'
            ? l10n.commonModeWork
            : l10n.commonModePersonal;
        sink.writeln(
          '${fmt.format(e.createdAt.toLocal())} · '
          '${moodWord(l10n, e.mode, e.mood)} · $mode',
        );
        final tags = tagsOf[e.id];
        if (tags != null && tags.isNotEmpty) {
          sink.writeln(tags.map((t) => '#$t').join(' '));
        }
        if (e.body.trim().isNotEmpty) sink.writeln(e.body.trim());
        sink.writeln();
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
  }

  /// EVT-SCR17-05 (STD-SCR-10, AC FN20-04): erases every page, media file,
  /// setting, the profile and the purchases cache, then compacts the database
  /// so deleted text does not linger in free pages.
  Future<void> deleteAll() async {
    final files = <String>[
      for (final r in await db.select(db.mediaItems).get()) r.fileName,
    ];
    final p = await db.select(db.profiles).getSingleOrNull();
    if (p?.avatarKind == _ownPhoto && p?.avatarRef != null) {
      files.add(p!.avatarRef!);
    }
    await db.transaction(() async {
      for (final t in db.allTables) {
        await db.delete(t).go();
      }
    });
    await media.delete(files);
    await media.deleteAll();
    await db.customStatement('VACUUM');
  }
}
