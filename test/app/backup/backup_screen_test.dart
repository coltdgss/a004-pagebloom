// © 2026 G-SS CO.,LTD
// A004-T-023: SCR-17 states, dialogs and screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/backup/backup_file.dart';
import 'package:pagebloom/features/backup/backup_screen.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'backup_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  late BackupHarness h;
  setUp(() => h = BackupHarness());
  tearDown(() async {
    await h.db.close();
    h.cleanUp();
  });

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('layout: scope statement, actions, red delete', (tester) async {
    phone(tester);
    await h.pumpBackup(tester);
    for (final t in [
      'Backup and restore',
      'Google backup is off on this phone',
      'Photos and voice notes are only in the backup file.',
      'Export backup file',
      'Import backup file',
      'Export as text',
      'Plain text, no password.',
      'Delete all data',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await expectLater(
      find.byType(BackupScreen),
      matchesGoldenFile('../../../docs/screens/T-023/scr17_default.png'),
    );
  });

  testWidgets('export: password rules, then the share sheet', (tester) async {
    phone(tester);
    await h.pumpBackup(tester);
    await tester.tap(find.byKey(BackupScreen.exportKey));
    await tester.pumpAndSettle();
    expect(
      find.text('If you forget this password, nobody can open the file.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(BackupScreen.passwordKey), 'short');
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pump();
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    await tester.enterText(find.byKey(BackupScreen.passwordKey), 'longenough');
    await tester.enterText(find.byKey(BackupScreen.confirmKey), 'different');
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pump();
    expect(find.text("Passwords don't match."), findsOneWidget);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-023/scr17_password.png'),
    );
    await tester.enterText(find.byKey(BackupScreen.confirmKey), 'longenough');
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pumpAndSettle();
    expect(h.scripted.calls, ['export:longenough']);
    expect(h.files.shared, [
      ('Pagebloom-2026-12-12.pbk', 'application/octet-stream'),
    ]);
    expect(await h.settings.read(BackupScreen.lastExportKey), '2026-12-12');
  });

  testWidgets('export failure shows MSG-E-07 and shares nothing', (
    tester,
  ) async {
    phone(tester);
    h.scripted.failWith = BackupError.writeFailed;
    await h.pumpBackup(tester);
    await tester.tap(find.byKey(BackupScreen.exportKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(BackupScreen.passwordKey), 'longenough');
    await tester.enterText(find.byKey(BackupScreen.confirmKey), 'longenough');
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pumpAndSettle();
    expect(
      find.text("Couldn't create the backup file. Try again."),
      findsOneWidget,
    );
    expect(h.files.shared, isEmpty);
  });

  testWidgets('import: MSG-W-04 first; wrong password keeps data', (
    tester,
  ) async {
    phone(tester);
    h.files.toPick = h.file('x.pbk');
    await h.pumpBackup(tester);
    await tester.tap(find.byKey(BackupScreen.importKey));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Importing replaces everything in Pagebloom on this phone. Continue?',
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-023/scr17_import_confirm.png'),
    );
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pumpAndSettle();
    h.scripted.failWith = BackupError.wrongPasswordOrDamaged;
    await tester.enterText(find.byKey(BackupScreen.passwordKey), 'wrongpass1');
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pumpAndSettle();
    expect(
      find.text('Wrong password or damaged file. Nothing was changed.'),
      findsOneWidget,
    );
    expect(h.restarts, 0);

    h.scripted.failWith = null;
    await tester.tap(find.byKey(BackupScreen.importKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(BackupScreen.passwordKey), 'rightpass1');
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pumpAndSettle();
    expect(h.restarts, 1);
  });

  testWidgets('import from a newer app: MSG-E-16', (tester) async {
    phone(tester);
    h.files.toPick = h.file('x.pbk');
    h.scripted.failWith = BackupError.newerVersion;
    await h.pumpBackup(tester);
    await tester.tap(find.byKey(BackupScreen.importKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(BackupScreen.passwordKey), 'rightpass1');
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This backup is from a newer Pagebloom. Update the app to open it.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('export as text: MSG-W-06 then share a .txt', (tester) async {
    phone(tester);
    await h.pumpBackup(tester);
    await tester.tap(find.byKey(BackupScreen.textKey));
    await tester.pumpAndSettle();
    expect(
      find.text(
        "This file isn't protected. Anyone who opens it can read your pages.",
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pumpAndSettle();
    expect(h.scripted.calls, ['text']);
    expect(h.files.shared, [('Pagebloom-2026-12-12.txt', 'text/plain')]);
  });

  testWidgets('delete all: typed word enables Delete, then everything goes', (
    tester,
  ) async {
    phone(tester);
    await h.seed();
    await h.pumpBackup(tester, service: h.backup);
    await tester.tap(find.byKey(BackupScreen.deleteKey));
    await tester.pumpAndSettle();
    FilledButton del() =>
        tester.widget<FilledButton>(find.byKey(BackupScreen.okKey));
    expect(del().onPressed, isNull);
    await tester.enterText(find.byKey(BackupScreen.typeKey), 'delete it');
    await tester.pump();
    expect(del().onPressed, isNull);
    await tester.enterText(find.byKey(BackupScreen.typeKey), 'DELETE');
    await tester.pump();
    expect(del().onPressed, isNotNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-023/scr17_delete_all.png'),
    );
    await tester.tap(find.byKey(BackupScreen.okKey));
    await tester.pumpAndSettle();
    expect(h.restarts, 1);
    expect(await h.db.select(h.db.entries).get(), isEmpty);
    expect(await h.db.select(h.db.settings).get(), isEmpty);
    expect(h.media.files, isEmpty);
  });
}
