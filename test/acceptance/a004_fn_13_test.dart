// © 2026 G-SS CO.,LTD
// A004-FN-13: unlock frame packs and stickers with a rewarded ad (A004-T-024).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/ports.dart';
import 'package:pagebloom/core/gss/analytics.dart';
import 'package:pagebloom/core/gss/privacy_service.dart';
import 'package:pagebloom/core/gss/screens/unlock_sheet.dart';
import 'package:pagebloom/features/ads/frame_packs.dart';
import 'package:pagebloom/features/templates/frames.dart';
import 'package:pagebloom/features/templates/template_picker.dart';

import '../app/ads/ad_fakes.dart';
import '../app/editor/editor_fakes.dart';
import '../app/gss/fakes.dart';
import '../app/shell/shell_test.dart' show loadBrandFont;
import '../app/stickers/sticker_shop_test.dart' show phone;

/// Opens the Frames sheet in a fresh editor wired to [w].
Future<void> openFrames(
  WidgetTester tester,
  EditorHarness eh,
  AdWorld w,
) async {
  await w.packs.load();
  await eh.pumpEditor(tester, eh.editor(framePacks: w.packs));
  await tester.tap(find.text('Frames'));
  await tester.pumpAndSettle();
}

Future<void> tapFrame(WidgetTester tester, FrameFamily f) async {
  final tile = find.byKey(TemplatePicker.frameKey(f.id));
  await tester.ensureVisible(tile);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

/// Ad request settings the real privacy gate gives for a birth year.
Future<AdRequestSettings?> requestFor(int birthYear) async {
  final ads = FakeAds([]);
  final privacy = PrivacyService(
    store: FakeStore(),
    ageSignal: FakeAgeSignal(),
    consent: FakeConsent(consentOk),
    ads: ads,
    analytics: GssAnalytics(FakeAnalytics()),
    clock: () => DateTime(2026, 12, 12),
  );
  await privacy.start();
  await privacy.setBirthYear(birthYear);
  return privacy.adSettings;
}

void main() {
  setUpAll(loadBrandFont);

  group('A004-FN-13 Unlock frame packs and stickers with a rewarded ad', () {
    testWidgets('A004-AC-FN13-01', (tester) async {
      // Given: Online, ad consent resolved, frame pack locked
      // When:  User taps 'Watch an ad to unlock' and finishes the rewarded ad
      // Then:  Pack unlocks permanently, Entitlement saved, gss_feature_use
      //        logged
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      await eh.allowAnalytics();
      final w = AdWorld(eh.settings);
      await openFrames(tester, eh, w);
      expect(
        find.bySemanticsLabel(RegExp('Neon grid, locked')),
        findsOneWidget,
      );
      await tapFrame(tester, FrameFamily.neonGrid);
      expect(find.byType(GssUnlockSheet), findsOneWidget);
      await tester.tap(find.byKey(GssUnlockSheet.watchKey));
      await tester.pumpAndSettle();
      expect(w.loader.rewardedShown, 1);
      expect(find.byType(GssUnlockSheet), findsNothing);
      expect(await eh.settings.read(FramePacks.key), 'dreamy');
      // Permanently: a fresh store read keeps every frame of the pack open.
      final again = AdWorld(eh.settings);
      await again.packs.load();
      expect(again.packs.isOpen(FrameFamily.pinkStage), isTrue);
      expect(eh.port.events, contains('gss_feature_use'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('A004-AC-FN13-02', (tester) async {
      // Given: Offline or no fill
      // When:  User taps unlock
      // Then:  Message 'No ad available right now', no empty ad space, pack
      //        stays locked, the 10 built-in frame families stay usable
      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final w = AdWorld(eh.settings)..loader.fill = false;
      await openFrames(tester, eh, w);
      await tapFrame(tester, FrameFamily.fairyGarden);
      await tester.tap(find.byKey(GssUnlockSheet.watchKey));
      await tester.pumpAndSettle();
      expect(find.byKey(GssUnlockSheet.messageKey), findsOneWidget);
      expect(find.textContaining('No ad available right now'), findsOneWidget);
      expect(w.loader.rewardedShown, 0);
      expect(w.packs.isOpen(FrameFamily.fairyGarden), isFalse);
      Navigator.of(tester.element(find.byType(GssUnlockSheet))).pop();
      await tester.pumpAndSettle();
      for (final f in FrameFamily.values.where((f) => f.pack == null)) {
        expect(w.packs.isOpen(f), isTrue, reason: f.id);
      }
      expect(FrameFamily.values.where((f) => f.pack == null), hasLength(10));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('A004-AC-FN13-03', (tester) async {
      // Given: User aged 13-17 or under 13
      // When:  A rewarded unlock is offered
      // Then:  13-17: request is non-personalized (RULE-08). Under 13: no ad
      //        request is made and the pack is already free (RULE-11)
      final teen = await tester.runAsync(() => requestFor(2011));
      expect(teen!.nonPersonalised, isTrue);
      final u13 = await tester.runAsync(() => requestFor(2016));
      expect(u13, isNull);

      phone(tester);
      final eh = EditorHarness();
      addTearDown(eh.db.close);
      final w = AdWorld(eh.settings)..request = teen;
      await openFrames(tester, eh, w);
      await tapFrame(tester, FrameFamily.neonGrid);
      await tester.tap(find.byKey(GssUnlockSheet.watchKey));
      await tester.pumpAndSettle();
      expect(w.loader.requests.single.settings.nonPersonalised, isTrue);

      final kid = AdWorld(eh.settings)
        ..request = null
        ..u13 = true;
      await kid.packs.load();
      expect(kid.packs.isOpen(FrameFamily.pinkStage), isTrue);
      expect(kid.packs.canOfferAd, isFalse);
      expect(kid.loader.requests, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  });
}
