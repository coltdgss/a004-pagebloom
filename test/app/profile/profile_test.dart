// © 2026 G-SS CO.,LTD
// A004-T-006: SCR-04 Welcome and SCR-14 Profile, service rules and screenshots.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/repos/profile_repository.dart';
import 'package:pagebloom/features/profile/avatars.dart';
import 'package:pagebloom/features/profile/profile_screen.dart';
import 'package:pagebloom/features/profile/welcome_screen.dart';

import '../shell/shell_test.dart' show loadBrandFont;
import 'profile_fakes.dart';

void main() {
  setUpAll(loadBrandFont);

  void phone(WidgetTester tester, {Brightness b = Brightness.light}) {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = b;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  test('24 system avatars, unique refs, default is one of them', () {
    final refs = List.of(SystemAvatars.all);
    expect(refs.length, 24);
    expect(refs.toSet().length, 24);
    expect(refs, contains(Profile.defaultSystemAvatar));
  });

  test(
    'name is trimmed, empty becomes null, capped at 24 characters',
    () async {
      final h = ProfileHarness();
      addTearDown(h.db.close);
      await h.service.completeWelcome(
        Profile(
          displayName: '  ${'a' * 30}  ',
          mainMode: 'work',
          avatarRef: 'sys:leaf-2',
        ),
      );
      final p = (await h.repo.read())!;
      expect(p.displayName!.length, 24);
      expect(p.mainMode, 'work');
      await h.service.save(p.copyWith(displayName: '   '));
      expect((await h.repo.read())!.displayName, isNull);
    },
  );

  test('replacing an own photo deletes the old encrypted file', () async {
    final h = ProfileHarness();
    addTearDown(h.db.close);
    await h.service.skipWelcome();
    final first = await h.service.storeOwnPhoto(samplePhoto());
    var p = (await h.repo.read())!;
    await h.service.save(p.copyWith(avatarKind: 'own_photo', avatarRef: first));
    final second = await h.service.storeOwnPhoto(samplePhoto());
    p = (await h.repo.read())!;
    await h.service.save(
      p.copyWith(avatarKind: 'own_photo', avatarRef: second),
    );
    expect(h.media.files.keys, [second]);
  });

  testWidgets('welcome card 1 and card 2 screenshots', (tester) async {
    phone(tester);
    final h = ProfileHarness();
    addTearDown(h.db.close);
    await tester.pumpWidget(
      PagebloomApp(
        home: WelcomeScreen(
          service: h.service,
          photos: h.photos,
          onDone: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(WelcomeScreen),
      matchesGoldenFile('../../../docs/screens/T-006/scr04_card1_light.png'),
    );
    await tester.tap(find.byKey(WelcomeScreen.primaryKey));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(WelcomeScreen),
      matchesGoldenFile('../../../docs/screens/T-006/scr04_card2_light.png'),
    );
  });

  testWidgets('profile screenshot (dark)', (tester) async {
    phone(tester, b: Brightness.dark);
    final h = ProfileHarness();
    addTearDown(h.db.close);
    await h.service.skipWelcome();
    final p = (await h.repo.read())!;
    await tester.pumpWidget(
      PagebloomApp(
        home: ProfileScreen(service: h.service, photos: h.photos, initial: p),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ProfileScreen),
      matchesGoldenFile('../../../docs/screens/T-006/scr14_profile_dark.png'),
    );
  });
}
