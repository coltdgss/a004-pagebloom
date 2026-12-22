// © 2026 G-SS CO.,LTD
// T-025 SCR-15 Remove ads (STD-SCR-06) and the Settings Purchases group.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/core/gss/screens/purchase_screen.dart';
import 'package:pagebloom/features/purchase/remove_ads.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';

import '../settings/settings_fakes.dart';
import '../shell/shell_test.dart' show loadBrandFont;
import '../stickers/sticker_shop_test.dart' show phone;
import 'purchase_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  testWidgets('SCR-15 shows two facts and the store price', (tester) async {
    phone(tester);
    final ent = removeAdsWith(FakeBilling());
    await tester.pumpWidget(
      PagebloomApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open'),
                onPressed: () => openRemoveAds(c, ent),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open')));
    await tester.pumpAndSettle();
    expect(find.byType(GssPurchaseScreen), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-025/scr15_remove_ads.png'),
    );
  });

  testWidgets('Settings Purchases group, before and after', (tester) async {
    phone(tester);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final rows = MemoryEntitlements();
    final ent = removeAdsWith(FakeBilling(), rows: rows);
    await h.pumpSettings(tester, removeAds: ent);
    await tester.scrollUntilVisible(find.byKey(SettingsScreen.restoreKey), 200);
    await tester.pumpAndSettle();
    expect(find.text('Remove ads'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/T-025/scr13_purchases.png'),
    );
    await ent.buy();
    await tester.pumpAndSettle();
    expect(find.text('Remove ads'), findsNothing);
    expect(find.text('Ads removed'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
