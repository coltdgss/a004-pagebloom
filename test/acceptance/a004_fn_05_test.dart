// © 2026 G-SS CO.,LTD
// A004-FN-05: Work mode, 6 layouts (A004-T-010, CR-008).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/data/page_blocks.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/templates/template_catalog.dart';
import 'package:pagebloom/features/templates/template_picker.dart';
import 'package:pagebloom/features/templates/work_layouts.dart';
import 'package:pagebloom/l10n/gen/app_localizations_en.dart';

import '../app/editor/editor_fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stickers/sticker_shop_test.dart' show phone;

void main() {
  setUpAll(loadBrandFont);

  group('A004-FN-05 Work mode: 6 layouts', () {
    testWidgets('A004-AC-FN05-01', (tester) async {
      // Given: Work mode
      // When:  Open the layout list
      // Then:  All 6 layouts are shown; picking one lays out the page within ≤ 1 s
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      await eh.pumpEditor(tester, eh.editor(mode: 'work'));
      await tester.tap(find.text('Layouts'));
      await tester.pumpAndSettle();
      for (final w in WorkLayout.values) {
        expect(find.byKey(TemplatePicker.layoutKey(w.id)), findsOneWidget);
      }
      await tester.tap(
        find.byKey(TemplatePicker.layoutKey(WorkLayout.meetingNote.id)),
      );
      await tester.pump(const Duration(seconds: 1));
      // Sheet stays open (EVT-SCR07-01); the page behind already has sections.
      expect(find.byKey(TemplatePicker.sheetKey), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../docs/screens/T-010/scr07_layouts.png'),
      );
      await tester.tap(find.byKey(TemplatePicker.closeKey));
      await tester.pumpAndSettle();
      expect(find.text('Attendees'), findsOneWidget);
      expect(find.text('Actions'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../docs/screens/T-010/scr06_work_meeting.png'),
      );
      await tester.tap(find.byKey(EditorScreen.moodKey(3)));
      await tester.tap(find.byKey(EditorScreen.saveKey));
      await tester.pumpAndSettle();
      final row = (await eh.reader.byLocalDate('2026-12-12')).single;
      expect(row.layoutId, 'meeting_note');
      await eh.finish(tester);
    });

    testWidgets('A004-AC-FN05-02', (tester) async {
      // Given: A Work page with content
      // When:  Switch to another layout
      // Then:  Content is kept; anything that does not fit moves to the Notes
      //        section, no text is lost
      final l = AppLocalizationsEn();
      var n = 0;
      String id() => 'n${n++}';
      final before = [
        const PageBlock(id: 'lead', kind: BlockKind.text, text: 'Lead line'),
        ...sectionBlocks(l, WorkLayout.dailyLog, id),
      ];
      // Fill the daily log's tasks with an item and its end-of-day note.
      final filled = [
        for (final b in before)
          if (b.kind == BlockKind.checklist)
            b.copyWith(items: const [CheckItem('Ship T-010', done: true)])
          else if (b.kind == BlockKind.text && b.id != 'lead')
            b.copyWith(text: 'Note ${b.id}')
          else
            b,
      ];
      final after = switchLayout(
        l: l,
        blocks: filled,
        leadId: 'lead',
        to: WorkLayout.projectLog,
        newId: id,
      );
      String all(List<PageBlock> bs) => PageBlocks.plainText(bs);
      for (final word in ['Lead line', 'Ship T-010', 'Note ']) {
        expect(all(after), contains(word));
      }
      expect(after.first.text, 'Lead line');
      final notes = after.indexWhere(
        (b) => b.kind == BlockKind.heading && b.text == l.layoutMeetingNotes,
      );
      expect(notes, greaterThan(0));
      expect(
        after
            .skip(notes + 1)
            .where((b) => b.kind == BlockKind.checklist)
            .single
            .items
            .single
            .done,
        isTrue,
      );
      for (final s in layoutSections(l, WorkLayout.projectLog)) {
        expect(after.where((b) => b.text == s), isNotEmpty);
      }

      // In the editor: typed text survives two layout switches and a save.
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      await eh.pumpEditor(tester, eh.editor(mode: 'work'));
      await tester.enterText(find.byKey(EditorScreen.textKey), 'Kept text');
      await tester.tap(find.text('Layouts'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TemplatePicker.layoutKey('daily_log')));
      await tester.pump();
      await tester.tap(find.byKey(TemplatePicker.layoutKey('checklist')));
      await tester.pump();
      await tester.tap(find.byKey(TemplatePicker.closeKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(EditorScreen.moodKey(4)));
      await tester.tap(find.byKey(EditorScreen.saveKey));
      await tester.pumpAndSettle();
      final row = (await eh.reader.byLocalDate('2026-12-12')).single;
      expect(row.body, contains('Kept text'));
      expect(row.layoutId, 'checklist');
      await eh.finish(tester);
    });

    testWidgets('A004-AC-FN05-03', (tester) async {
      // Given: System font scale 200%
      // When:  Open any layout
      // Then:  No text is clipped; touch targets are ≥ 48 dp
      phone(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      await eh.pumpEditor(tester, eh.editor(mode: 'work'));
      await tester.tap(find.text('Layouts'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull); // no overflow
      for (final w in WorkLayout.values) {
        final tile = find.byKey(TemplatePicker.layoutKey(w.id));
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        final size = tester.getSize(tile);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      expect(
        tester.getSize(find.byKey(TemplatePicker.closeKey)).height,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(find.byKey(TemplatePicker.layoutKey('weekly_plan')));
      await tester.pump();
      await tester.tap(find.byKey(TemplatePicker.closeKey));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await eh.finish(tester);
    });
  });
}
