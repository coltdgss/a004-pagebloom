// © 2026 G-SS CO.,LTD
// A004-FN-27 (CR-020): line tree in History with custom branches.
// Implemented in A004-T-034 (lib/features/tree, lib/data/repos/branch_repository.dart).
import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/data/db/app_database.dart';
import 'package:pagebloom/features/tree/branch_dialogs.dart';
import 'package:pagebloom/features/tree/tree_model.dart';
import 'package:pagebloom/features/tree/tree_view.dart';

import '../app/data/generated_migrations/schema.dart';
import '../app/data/generated_migrations/schema_v1.dart' as v1;
import '../app/data/generated_migrations/schema_v2.dart' as v2;
import '../app/tree/tree_fakes.dart';

void main() {
  group('A004-FN-27', () {
    testWidgets('A004-AC-FN27-01', (tester) async {
      // Given: Pages on 3 days in 2 months
      // When:  The user opens History and picks Tree
      // Then:  The tree shows the year, 2 months and 3 days in order, newest
      //        first, each day with its pages; months and years collapse and expand
      final h = TreeHarness();
      addTearDown(h.db.close);
      await h.page(0, 'Today page');
      await h.page(1, 'Yesterday page');
      await h.page(15, 'November page');
      await h.pumpTree(tester);
      final order = [
        '2026',
        'December',
        'Sat, Dec 12',
        'Today page',
        'Fri, Dec 11',
        'Yesterday page',
        'November',
        'Fri, Nov 27',
        'November page',
      ];
      expect(find.text('3 pages'), findsOneWidget); // the year
      expect(find.text('2 pages'), findsOneWidget); // December
      final ys = [for (final t in order) tester.getTopLeft(find.text(t)).dy];
      for (var i = 1; i < ys.length; i++) {
        expect(ys[i], greaterThan(ys[i - 1]), reason: order[i]);
      }
      await tester.tap(find.text('November'));
      await tester.pumpAndSettle();
      expect(find.text('November page'), findsNothing);
      await tester.tap(find.text('2026'));
      await tester.pumpAndSettle();
      expect(find.text('December'), findsNothing);
      await tester.tap(find.text('2026'));
      await tester.pumpAndSettle();
      expect(find.text('Today page'), findsOneWidget);
      await h.finish(tester);
    });

    testWidgets('A004-AC-FN27-02', (tester) async {
      // Given: No branches yet
      // When:  The user creates branch Work > Project A and moves a page into it
      // Then:  The page shows under Project A on the tree and keeps its date; the
      //        branch name, colour and order are saved and come back after restart
      final h = TreeHarness();
      addTearDown(h.db.close);
      final id = await h.page(1, 'Client call recap');
      await h.page(0, 'Sunday market');
      await h.pumpTree(tester);

      Future<void> create(String name, String colour, {String? inside}) async {
        await tester.tap(find.byKey(LineTreeSliver.newBranchKey));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(BranchKeys.nameField), name);
        await tester.tap(find.byKey(BranchKeys.colour(colour)));
        if (inside != null) {
          await tester.tap(find.byKey(BranchKeys.parentField));
          await tester.pumpAndSettle();
          await tester.tap(find.text(inside).last);
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byKey(BranchKeys.save));
        await tester.pumpAndSettle();
      }

      await create('Work', 'sky');
      await create('Project A', 'blush', inside: 'Work');
      await tester.tap(find.byKey(LineTreeSliver.moveKey(id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Project A').last);
      await tester.pumpAndSettle();

      void expectUnderProjectA() {
        final proj = tester.getTopLeft(find.text('Project A').first);
        final page = tester.getTopLeft(find.text('Client call recap'));
        final none = tester.getTopLeft(find.text('No branch'));
        expect(page.dy, greaterThan(proj.dy));
        expect(page.dy, lessThan(none.dy));
        expect(page.dx, greaterThan(proj.dx));
        expect(find.text('Fri, Dec 11'), findsOneWidget); // keeps its date
      }

      expectUnderProjectA();
      await h.restart(tester);
      expectUnderProjectA();
      final all = (await tester.runAsync(h.branches.all))!;
      expect(
        [for (final b in all) (b.name, b.colour, b.sort)],
        [('Work', 'sky', 0), ('Project A', 'blush', 0)],
      );
      expect(all.last.parentId, all.first.id);
      final e = (await tester.runAsync(() => h.reader.byId(id)))!;
      expect(e.localDate, '2026-12-11');
      await h.finish(tester);
    });

    testWidgets('A004-AC-FN27-03', (tester) async {
      // Given: A branch with pages
      // When:  The user deletes the branch
      // Then:  A confirm dialog says the pages stay; after it the pages move to
      //        No branch and no page is deleted
      final h = TreeHarness();
      addTearDown(h.db.close);
      final a = await h.page(0, 'One');
      final b = await h.page(1, 'Two');
      final work = await h.branches.create('Work');
      await h.branches.moveEntry(a, work);
      await h.branches.moveEntry(b, work);
      await h.pumpTree(tester);
      await tester.tap(find.byKey(LineTreeSliver.menuKey('b:$work')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(LineTreeSliver.deleteItem));
      await tester.pumpAndSettle();
      expect(
        find.text('Its pages stay. They move to No branch.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(BranchKeys.deleteConfirm));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      final live = (await tester.runAsync(() => h.reader.watchLive().first))!;
      expect(live.map((e) => e.id).toSet(), {a, b});
      expect(live.every((e) => e.branchId == null), isTrue);
      expect(await tester.runAsync(h.branches.all), isEmpty);
      // No branches left: the tree is back to plain dates.
      expect(find.text('One'), findsOneWidget);
      expect(find.text('Two'), findsOneWidget);
      await h.finish(tester);
    });

    test('A004-AC-FN27-04', () async {
      // Given: An install with pages saved before the tree
      // When:  The app updates to the tree schema
      // Then:  Every old page is kept and shows under its date with No branch
      //        (migration test from N-1 and N-2)
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final verifier = SchemaVerifier(GeneratedHelper());
      for (final from in [1, 2]) {
        final schema = await verifier.schemaAt(from);
        final t = DateTime(2026, 12, 1, 9).millisecondsSinceEpoch ~/ 1000;
        final insert =
            "INSERT INTO entry (id, created_at, local_date, mode, mood, body, updated_at) "
            "VALUES ('e1', $t, '2026-12-01', 'personal', 4, 'Rainy walk', $t), "
            "('e2', $t, '2026-11-30', 'work', 3, 'Standup', $t)";
        final GeneratedDatabase old = from == 1
            ? v1.DatabaseAtV1(schema.newConnection())
            : v2.DatabaseAtV2(schema.newConnection());
        await old.customStatement(insert);
        await old.close();
        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, 4); // current schema (CR-029 v4)
        final rows = await db.select(db.entries).get();
        final tree = buildTree(rows, await db.select(db.branches).get(), {});
        String? dayOf(String id) {
          String? day;
          for (final r in tree) {
            if (r.kind == TreeKind.day) day = r.label;
            if (r.kind == TreeKind.page && r.entry!.id == id) return day;
          }
          return null;
        }

        expect(dayOf('e1'), '2026-12-01', reason: 'from v$from');
        expect(dayOf('e2'), '2026-11-30', reason: 'from v$from');
        expect(rows.every((r) => r.branchId == null), isTrue);
        await db.close();
      }
    });
  });
}
