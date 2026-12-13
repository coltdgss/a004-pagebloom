// © 2026 G-SS CO.,LTD
// A004-CR-028 wave 1: writing prompt, mood reasons, first-use tips.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';

import 'editor_fakes.dart';
import 'chrome_helpers.dart';

void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('new page: text has focus and Another prompt changes the '
      'question; an existing draft text hides the button', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    final field = tester.widget<TextField>(find.byKey(EditorScreen.textKey));
    expect(field.focusNode!.hasFocus, isTrue);
    const first = 'What are you looking forward to today?';
    expect(find.text(first), findsOneWidget);
    await tester.tap(find.byKey(EditorScreen.anotherPromptKey));
    await tester.pump();
    expect(find.text(first), findsNothing);
    expect(
      find.text('How did you sleep, and how do you feel?'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Hi');
    await tester.pumpAndSettle();
    expect(
      find
          .descendant(
            of: find.byKey(EditorScreen.anotherPromptKey),
            matching: find.byType(Text),
          )
          .hitTestable(),
      findsNothing,
    );
    await h.finish(tester);
  });

  testWidgets('screen reader on: no autofocus', (tester) async {
    phone(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    final field = tester.widget<TextField>(find.byKey(EditorScreen.textKey));
    expect(field.focusNode!.hasFocus, isFalse);
    await h.finish(tester);
  });

  testWidgets('reason chips show after a mood, add and remove #tags, and '
      'are saved as ordinary tags', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    expect(find.byKey(EditorScreen.reasonsKey), findsNothing);
    await tester.tap(find.byKey(EditorScreen.moodKey(4)));
    await tester.pumpAndSettle();
    expect(find.byKey(EditorScreen.reasonsKey), findsOneWidget);
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Long walk');
    await tester.pump();
    await tester.ensureVisible(find.byKey(EditorScreen.reasonKey(4)));
    await tester.tap(find.byKey(EditorScreen.reasonKey(4))); // Health
    await tester.pump();
    await tester.ensureVisible(find.byKey(EditorScreen.reasonKey(5)));
    await tester.tap(find.byKey(EditorScreen.reasonKey(5))); // Sleep
    await tester.pump();
    String text() => tester
        .widget<TextField>(find.byKey(EditorScreen.textKey))
        .controller!
        .text;
    expect(text(), 'Long walk #Health #Sleep');
    expect(
      tester.widget<FilterChip>(find.byKey(EditorScreen.reasonKey(4))).selected,
      isTrue,
    );
    await tester.ensureVisible(find.byKey(EditorScreen.reasonKey(5)));
    await tester.tap(find.byKey(EditorScreen.reasonKey(5)));
    await tester.pump();
    expect(text(), 'Long walk #Health');
    await tapSave(tester);
    await tester.pumpAndSettle();
    final row = (await h.reader.byLocalDate('2026-12-12')).single;
    expect(await h.reader.tags(row.id), ['health']);
    await h.finish(tester);
  });

  testWidgets('a tag of the user\'s own hides the reason row', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor());
    await tester.tap(find.byKey(EditorScreen.moodKey(3)));
    await tester.enterText(find.byKey(EditorScreen.textKey), 'Day #gym');
    await tester.pumpAndSettle();
    expect(find.byKey(EditorScreen.reasonsKey), findsNothing);
    await h.finish(tester);
  });

  testWidgets('first use of Pen shows its tip once', (tester) async {
    phone(tester);
    final h = EditorHarness();
    addTearDown(h.db.close);
    await h.pumpEditor(tester, h.editor(showTips: true));
    await tester.tap(find.text('Pen'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.byKey(EditorScreen.tipKey), findsOneWidget);
    expect(await h.settings.read(EditorScreen.hintsKey), 'pen');
    await h.finish(tester);

    await h.pumpEditor(tester, h.editor(showTips: true));
    await tester.tap(find.text('Pen'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.byKey(EditorScreen.tipKey), findsNothing);
    await h.finish(tester);
  });
}
