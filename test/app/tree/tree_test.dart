// © 2026 G-SS CO.,LTD
// A004-T-034: History tree with custom branches (FN-27, CR-020).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/data/repos/branch_repository.dart';
import 'package:pagebloom/features/history/history_screen.dart';
import 'package:pagebloom/features/tree/branch_dialogs.dart';
import 'package:pagebloom/features/tree/tree_model.dart';
import 'package:pagebloom/features/tree/tree_view.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'tree_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  void phone(
    WidgetTester tester, {
    Brightness b = Brightness.light,
    double scale = 1,
  }) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = b;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  group('buildTree', () {
    test('no branches: years > months > days > pages, newest first; '
        'months past the newest 3 start collapsed', () async {
      final h = TreeHarness();
      addTearDown(h.db.close);
      for (final ago in [0, 1, 15, 60, 120]) {
        await h.page(ago, 'p$ago');
      }
      final rows = buildTree(await h.reader.watchLive().first, const [], {});
      String show(TreeRow r) => switch (r.kind) {
        TreeKind.page => '${'  ' * r.depth}${r.entry!.body}',
        _ => '${'  ' * r.depth}${r.label}${r.expanded ? '' : ' +'}',
      };
      expect(rows.map(show).toList(), [
        '2026',
        '  2026-12',
        '    2026-12-12',
        '      p0',
        '    2026-12-11',
        '      p1',
        '  2026-11',
        '    2026-11-27',
        '      p15',
        '  2026-10',
        '    2026-10-13',
        '      p60',
        '  2026-08 +',
      ]);
      // A tap on the collapsed month opens it.
      final open = buildTree(await h.reader.watchLive().first, const [], {
        'all/m:2026-08': true,
      });
      expect(open.last.entry!.body, 'p120');
    });

    test('with branches: branches first, sub-branches inside, No branch last; '
        'counts include sub-branches', () async {
      final h = TreeHarness();
      addTearDown(h.db.close);
      final a = await h.page(0, 'a');
      final b = await h.page(1, 'b');
      await h.page(2, 'c');
      final work = await h.branches.create('Work');
      final proj = await h.branches.create('Project A', parentId: work);
      await h.branches.moveEntry(a, work);
      await h.branches.moveEntry(b, proj);
      final rows = buildTree(
        await h.reader.watchLive().first,
        await h.branches.all(),
        {},
      );
      final heads = [
        for (final r in rows)
          if (r.kind == TreeKind.branch || r.kind == TreeKind.noBranch)
            '${r.depth}:${r.label}:${r.count}',
      ];
      expect(heads, ['0:Work:2', '1:Project A:1', '0::1']);
      final pages = [
        for (final r in rows)
          if (r.kind == TreeKind.page) '${r.depth}:${r.entry!.body}',
      ];
      // Project A's page sits deeper than Work's own page.
      expect(pages, ['4:b', '3:a', '3:c']);
    });
  });

  group('BranchRepository', () {
    test(
      'two levels only; empty names refused; names trimmed and capped',
      () async {
        final h = TreeHarness();
        addTearDown(h.db.close);
        final work = await h.branches.create('  Work  ');
        final proj = await h.branches.create('Project A', parentId: work);
        await expectLater(
          h.branches.create('Too deep', parentId: proj),
          throwsA(isA<BranchException>()),
        );
        await expectLater(
          h.branches.create('   '),
          throwsA(isA<BranchException>()),
        );
        // A branch with children cannot become a child.
        final home = await h.branches.create('Home');
        await expectLater(
          h.branches.edit(work, name: 'Work', parentId: home),
          throwsA(isA<BranchException>()),
        );
        final long = await h.branches.create('x' * 60);
        final all = await h.branches.all();
        expect(all.first.name, 'Work');
        expect(all.firstWhere((b) => b.id == long).name.length, 40);
      },
    );

    test(
      'order moves between siblings and survives a new repository',
      () async {
        final h = TreeHarness();
        addTearDown(h.db.close);
        await h.branches.create('A');
        final b = await h.branches.create('B');
        await h.branches.create('C');
        await h.branches.move(b, up: true);
        final again = BranchRepository(h.db);
        expect([for (final x in await again.all()) x.name], ['B', 'A', 'C']);
        await again.move(b, up: true); // already first: no change
        expect([for (final x in await again.all()) x.name], ['B', 'A', 'C']);
      },
    );

    test('delete keeps every page; sub-branches go too', () async {
      final h = TreeHarness();
      addTearDown(h.db.close);
      final p1 = await h.page(0, 'one');
      final p2 = await h.page(1, 'two');
      final work = await h.branches.create('Work');
      final proj = await h.branches.create('Project A', parentId: work);
      await h.branches.moveEntry(p1, work);
      await h.branches.moveEntry(p2, proj);
      await h.branches.delete(work);
      expect(await h.branches.all(), isEmpty);
      final live = await h.reader.watchLive().first;
      expect(live, hasLength(2));
      expect(live.every((e) => e.branchId == null), isTrue);
    });
  });

  testWidgets('tree: year, months, days; collapse and expand; open a page', (
    tester,
  ) async {
    phone(tester);
    final h = TreeHarness();
    addTearDown(h.db.close);
    final today = await h.page(0, 'Coffee with Minh');
    await h.page(1, 'Long run by the lake');
    await h.page(1, 'Read two chapters', hour: 21);
    await h.page(15, 'First snow walk');
    await h.pumpTree(tester);
    expect(find.text('2026'), findsOneWidget);
    expect(find.text('4 pages'), findsOneWidget);
    expect(find.text('December'), findsOneWidget);
    expect(find.text('November'), findsOneWidget);
    expect(find.text('Sat, Dec 12'), findsOneWidget);
    expect(find.byKey(HistoryScreen.searchKey), findsNothing);
    await expectLater(
      find.byType(HistoryScreen),
      matchesGoldenFile('../../../docs/screens/T-034/scr10_tree_light.png'),
    );
    await tester.tap(find.text('December'));
    await tester.pumpAndSettle();
    expect(find.text('Sat, Dec 12'), findsNothing);
    await tester.tap(find.text('December'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coffee with Minh'));
    expect(h.opened, [today]);
    // The view is remembered.
    expect(await h.settings.read(HistoryScreen.viewSetting), 'tree');
    await h.finish(tester);
  });

  testWidgets('branch: create Work > Project A, move by menu and by drag, '
      'delete keeps pages', (tester) async {
    phone(tester, b: Brightness.dark);
    final h = TreeHarness();
    addTearDown(h.db.close);
    final a = await h.page(0, 'Sprint planning notes');
    final b = await h.page(1, 'Client call recap');
    await h.page(2, 'Sunday market');
    await h.pumpTree(tester);

    Future<void> newBranch(
      String name, {
      String? inside,
      String? colour,
    }) async {
      await tester.tap(find.byKey(LineTreeSliver.newBranchKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(BranchKeys.save)); // empty name
      await tester.pumpAndSettle();
      expect(find.text('Give the branch a name'), findsOneWidget);
      await tester.enterText(find.byKey(BranchKeys.nameField), name);
      if (colour != null) {
        await tester.tap(find.byKey(BranchKeys.colour(colour)));
      }
      if (inside != null) {
        await tester.tap(find.byKey(BranchKeys.parentField));
        await tester.pumpAndSettle();
        await tester.tap(find.text(inside).last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(BranchKeys.save));
      await tester.pumpAndSettle();
    }

    await newBranch('Work', colour: 'sky');
    await newBranch('Project A', inside: 'Work', colour: 'blush');
    final all = await h.branches.all();
    final proj = all.firstWhere((x) => x.name == 'Project A');
    expect(proj.parentId, all.first.id);
    expect(proj.colour, 'blush');

    // Move by the page menu.
    await tester.tap(find.byKey(LineTreeSliver.moveKey(a)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BranchKeys.pick(proj.id)));
    await tester.pumpAndSettle();
    expect((await h.reader.byId(a))!.branchId, proj.id);
    // CR-021: the bar says where the page went, with Undo.
    expect(find.text('Moved to Project A'), findsOneWidget);
    expect(find.byKey(BranchKeys.undo), findsOneWidget);

    // Move by drag onto Work.
    final workNode = find.byKey(LineTreeSliver.nodeKey('b:${all.first.id}'));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Client call recap')),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(tester.getCenter(workNode));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect((await h.reader.byId(b))!.branchId, all.first.id);
    expect(find.text('Moved to Work'), findsOneWidget);
    ScaffoldMessenger.of(
      tester.element(find.byType(HistoryScreen)),
    ).removeCurrentSnackBar();
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(HistoryScreen),
      matchesGoldenFile(
        '../../../docs/screens/T-034/scr10_tree_branches_dark.png',
      ),
    );

    // Delete Work: the confirm says pages stay; both pages go to No branch.
    await tester.tap(find.byKey(LineTreeSliver.menuKey('b:${all.first.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(LineTreeSliver.deleteItem));
    await tester.pumpAndSettle();
    expect(find.text('Delete Work?'), findsOneWidget);
    expect(
      find.text('Its pages stay. They move to No branch.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(BranchKeys.deleteConfirm));
    await tester.pumpAndSettle();
    // The delete runs in a transaction; let real time pass for it.
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(await tester.runAsync(h.branches.all), isEmpty);
    final live = (await tester.runAsync(() => h.reader.watchLive().first))!;
    expect(live, hasLength(3));
    expect(live.every((e) => e.branchId == null), isTrue);

    // CR-021: Undo puts both branches and their pages back.
    expect(find.text('Branch deleted. Pages kept.'), findsOneWidget);
    await tester.tap(find.byKey(BranchKeys.undo));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(await tester.runAsync(h.branches.all), hasLength(2));
    final back = (await tester.runAsync(() => h.reader.watchLive().first))!;
    expect(back.firstWhere((e) => e.id == a).branchId, proj.id);
    expect(back.firstWhere((e) => e.id == b).branchId, all.first.id);
    await h.finish(tester);
  });

  testWidgets('200% text and the new branch dialog fit at 360 dp', (
    tester,
  ) async {
    phone(tester, scale: 2);
    final h = TreeHarness();
    addTearDown(h.db.close);
    final p = await h.page(0, 'A page with a rather long first line to cut');
    final work = await h.branches.create('A long branch name for testing');
    await h.branches.moveEntry(p, work);
    await h.pumpTree(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(LineTreeSliver.newBranchKey));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Top level'), findsOneWidget);
    await expectLater(
      find.byType(Dialog),
      matchesGoldenFile(
        '../../../docs/screens/T-034/scr10_branch_dialog_200.png',
      ),
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await h.finish(tester);
  });
}
