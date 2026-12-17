// © 2026 G-SS CO.,LTD
// A004-CR-029: once the page is touched, the top and bottom bars fold into
// two faded buttons. These helpers open them again before a test taps a tool.
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';

/// Opens the top bar if it is folded.
Future<void> showTopTools(WidgetTester tester) async {
  final toggle = find.byKey(EditorScreen.topToggleKey);
  if (toggle.evaluate().isNotEmpty) {
    await tester.tap(toggle);
    await tester.pumpAndSettle();
  }
}

/// Opens the bottom toolbar if it is folded.
Future<void> showBottomTools(WidgetTester tester) async {
  final toggle = find.byKey(EditorScreen.bottomToggleKey);
  if (toggle.evaluate().isNotEmpty) {
    await tester.tap(toggle);
    await tester.pumpAndSettle();
  }
}

/// Taps Save, opening the top bar first when it is folded.
Future<void> tapSave(WidgetTester tester) async {
  await showTopTools(tester);
  await tester.tap(find.byKey(EditorScreen.saveKey));
}
