// © 2026 G-SS CO.,LTD
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/db/app_database.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/trash/trash_screen.dart';
import 'package:pagebloom/features/trash/trash_service.dart';

import '../today/today_fakes.dart';

/// Pages with a photo and a voice file; "now" can move forward.
class TrashHarness extends TodayHarness {
  DateTime now = testNow;
  late final writer = EntryWriter(db, clock: () => now);
  late final trash = TrashService(writer, media, clock: () => now);

  /// Creates a page with one photo and one voice note (encrypted files in the
  /// in-memory store) and returns its id.
  Future<String> pageWithMedia(String body, {int daysAgo = 0}) async {
    final id = await addPage(daysAgo: daysAgo, body: body);
    for (final kind in ['photo', 'voice']) {
      final file = await media.put([1, 2, 3]);
      await db
          .into(db.mediaItems)
          .insert(
            MediaItemsCompanion.insert(
              id: '$id-$kind',
              entryId: id,
              kind: kind,
              fileName: file,
              bytes: 3,
              durationMs: Value(kind == 'voice' ? 32000 : null),
            ),
          );
    }
    return id;
  }

  Future<List<String>> mediaOf(String id) => (db.select(
    db.mediaItems,
  )..where((m) => m.entryId.equals(id))).map((m) => m.fileName).get();

  Future<void> pumpTrash(WidgetTester tester) async {
    await tester.pumpWidget(
      PagebloomApp(
        home: TrashScreen(entries: reader, trash: trash),
      ),
    );
    await tester.pumpAndSettle();
  }
}
