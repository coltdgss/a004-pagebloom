// © 2026 G-SS CO.,LTD
// A004-CR-040: swipe from the left edge to go back; flick between tabs.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/theme/bubble_nav.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/app/shell/app_shell.dart';
import 'package:pagebloom/theme/swipe_back.dart';

import 'shell/shell_test.dart' show loadBrandFont, pumpShell;

class _Guarded extends StatelessWidget {
  const _Guarded();
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) {
        showDialog<void>(
          context: context,
          builder: (_) => const AlertDialog(content: Text('Discard?')),
        );
      }
    },
    child: const Scaffold(body: Center(child: Text('Unsaved page'))),
  );
}

Future<void> _pumpTwo(WidgetTester tester, Widget second) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PagebloomApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => second)),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadBrandFont);

  testWidgets('the first screen has no back swipe; a pushed one goes back '
      'with a swipe from the left edge past a third of the width', (
    tester,
  ) async {
    await _pumpTwo(tester, const Scaffold(body: Center(child: Text('Second'))));
    expect(find.byKey(EdgeSwipeBack.handleKey), findsOneWidget);
    // A short drag springs back.
    await tester.dragFrom(const Offset(4, 300), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);
    // A long one goes back.
    await tester.dragFrom(const Offset(4, 300), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsNothing);
    expect(find.text('Open'), findsOneWidget);
    expect(find.byKey(EdgeSwipeBack.handleKey), findsNothing);
  });

  testWidgets('a swipe back asks the screen first, like system Back '
      '(unsaved words still ask before leaving)', (tester) async {
    await _pumpTwo(tester, const _Guarded());
    await tester.dragFrom(const Offset(4, 300), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('Unsaved page'), findsOneWidget);
    expect(find.text('Discard?'), findsOneWidget);
  });

  testWidgets('a quick flick moves between tabs; a slow drag does not', (
    tester,
  ) async {
    await pumpShell(tester);
    BubbleNav bar() => tester.widget(find.byType(BubbleNav));
    await tester.flingFrom(const Offset(300, 300), const Offset(-200, 0), 1500);
    await tester.pumpAndSettle();
    expect(bar().selected, AppTab.history.index);
    await tester.flingFrom(const Offset(300, 300), const Offset(-200, 0), 1500);
    await tester.pumpAndSettle();
    expect(bar().selected, AppTab.stats.index);
    await tester.flingFrom(const Offset(60, 300), const Offset(200, 0), 1500);
    await tester.pumpAndSettle();
    expect(bar().selected, AppTab.history.index);
    // Slow drag: stays.
    await tester.timedDragFrom(
      const Offset(300, 300),
      const Offset(-200, 0),
      const Duration(seconds: 2),
    );
    await tester.pumpAndSettle();
    expect(bar().selected, AppTab.history.index);
  });
}
