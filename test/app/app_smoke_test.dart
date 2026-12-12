// © 2026 G-SS CO.,LTD
// A004-T-001 app scaffold tests (TC-NFR-ENV-01, TC-NFR-ENV-03 automated part).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/app/flavor.dart';
import 'package:pagebloom/l10n/gen/app_localizations.dart';

final _vietnamese = RegExp(
  r'[ăâđêôơưàáạảãằắặẳẵầấậẩẫèéẹẻẽềếệểễìíịỉĩòóọỏõồốộổỗờớợởỡùúụủũừứựửữỳýỵỷỹ]',
  caseSensitive: false,
);

void main() {
  group('A004-T-001 scaffold', () {
    testWidgets('TC-NFR-ENV-01: app starts on a 360x640 dp screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const PagebloomApp());
      await tester.pumpAndSettle();

      expect(find.byType(MaterialApp), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TC-NFR-ENV-03: English localizations load from the ARB', (
      tester,
    ) async {
      late AppLocalizations l10n;
      await tester.pumpWidget(
        PagebloomApp(
          home: Builder(
            builder: (context) {
              l10n = AppLocalizations.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(l10n.localeName, 'en');
      expect(l10n.todayGreetingNoName, isNotEmpty);
      expect(l10n.todayStreak(3), contains('3'));
    });

    test('TC-NFR-ENV-03: shipped ARB has no Vietnamese or internal notes', () {
      final arb = jsonDecode(
        File('lib/l10n/app_en.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      final texts = arb.entries
          .where((e) => !e.key.startsWith('@'))
          .map((e) => e.value as String);
      expect(texts, isNotEmpty);
      for (final t in texts) {
        expect(_vietnamese.hasMatch(t), isFalse, reason: t);
        expect(t.contains('⟦') || t.contains('⟧'), isFalse, reason: t);
      }
    });

    test('flavor: prod only when built with --flavor prod', () {
      expect(currentFlavor('prod'), Flavor.prod);
      expect(currentFlavor('dev'), Flavor.dev);
      expect(currentFlavor(null), Flavor.dev);
    });
  });
}
