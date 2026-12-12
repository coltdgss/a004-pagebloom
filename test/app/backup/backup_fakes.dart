// © 2026 G-SS CO.,LTD
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/backup/backup_screen.dart';
import 'package:pagebloom/data/db/app_database.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/backup/backup_file.dart';
import 'package:pagebloom/features/backup/backup_ports.dart';
import 'package:pagebloom/features/backup/backup_service.dart';
import 'package:pagebloom/features/insights/streak.dart';

import '../today/today_fakes.dart';

/// Cheap Argon2id for tests; the app uses the 10e defaults.
const testKdf = KdfParams(memoryKiB: 64, iterations: 1);

class BackupHarness extends TodayHarness {
  late final backup = BackupService(db: db, media: media, kdf: testKdf);
  late final Directory dir = Directory.systemTemp.createTempSync('pbk_test_');

  File file(String name) => File('${dir.path}/$name');

  /// A page with a photo, a voice note and a tag, plus profile and settings.
  Future<String> seed() async {
    final photo = await media.put([1, 2, 3, 4]);
    final voice = await media.put([9, 9, 9]);
    final avatar = await media.put([7, 7]);
    final day = testNow.subtract(const Duration(days: 1));
    final id = await EntryWriter(db, clock: () => day).create(
      EntryDraft(
        mode: 'personal',
        mood: 4,
        localDate: localDateKey(day),
        body: 'Picnic at the lake',
        tags: const ['family'],
        addMedia: [
          NewMedia(kind: 'photo', fileName: photo, bytes: 4),
          NewMedia(kind: 'voice', fileName: voice, bytes: 3, durationMs: 2000),
        ],
      ),
    );
    await db
        .into(db.profiles)
        .insert(
          ProfilesCompanion.insert(
            id: const Value(1),
            displayName: const Value('Mai'),
            avatarKind: const Value('own_photo'),
            avatarRef: Value(avatar),
            mainMode: const Value('personal'),
          ),
        );
    await settings.write('mood_symbols', 'true');
    await settings.write('gss.age_band', '18p');
    await settings.write('lock.pin_hash', 'abc');
    return id;
  }

  late final scripted = ScriptedBackupService(db: db, media: media);
  late final files = FakeBackupFiles(dir);
  int restarts = 0;

  Future<void> pumpBackup(WidgetTester tester, {BackupService? service}) async {
    await tester.pumpWidget(
      PagebloomApp(
        home: BackupScreen(
          backup: service ?? scripted,
          files: files,
          settings: settings,
          analytics: analytics,
          clock: () => testNow,
          onRestart: () => restarts++,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void cleanUp() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

/// Share sheet and picker without the system: records what would be shared.
class FakeBackupFiles implements BackupFiles {
  FakeBackupFiles(this.dir);
  final Directory dir;
  final shared = <(String, String)>[];
  File? toPick;

  @override
  Future<Directory> workDir() async => dir;

  @override
  Future<File?> pickBackup() async => toPick;

  @override
  Future<void> share(File file, String mimeType) async =>
      shared.add((file.path.split('/').last, mimeType));
}

/// The real service, with file work replaced so widget tests stay in fake
/// async; the format itself is covered in backup_service_test.dart.
class ScriptedBackupService extends BackupService {
  ScriptedBackupService({required super.db, required super.media});
  final calls = <String>[];
  BackupError? failWith;

  @override
  Future<void> export(
    File out,
    String password, {
    void Function(double done)? progress,
  }) async {
    calls.add('export:$password');
    if (failWith != null) throw BackupException(failWith!);
    progress?.call(0.5);
  }

  @override
  Future<void> import(
    File file,
    String password, {
    void Function(double done)? progress,
  }) async {
    calls.add('import:$password');
    if (failWith != null) throw BackupException(failWith!);
  }

  @override
  Future<void> exportText(File out) async => calls.add('text');
}
