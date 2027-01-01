// © 2026 G-SS CO.,LTD
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/language/app_language.dart';
import 'package:pagebloom/features/language/language_screen.dart';
import 'package:pagebloom/features/settings/settings_screen.dart';

import 'settings_fakes.dart';

/// Records the notes the app asks the email app to open.
class FakeMail implements MailPort {
  FakeMail({this.hasApp = true});
  final bool hasApp;
  final sent = <({String to, String subject, String body})>[];

  @override
  Future<bool> compose({
    required String to,
    required String subject,
    required String body,
  }) async {
    sent.add((to: to, subject: subject, body: body));
    return hasApp;
  }
}

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> openLanguages(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(SettingsScreen.languageRowKey),
    100,
  );
  await tester.tap(find.byKey(SettingsScreen.languageRowKey));
  await tester.pumpAndSettle();
}

Future<void> finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox()); // stop the screen's watches
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  test(
    'A004-CR-046: 50 languages, unique tags, no Vietnamese (Vietnam lock)',
    () {
      expect(appLanguages, hasLength(50));
      expect(appLanguages.map((l) => l.tag).toSet(), hasLength(50));
      expect(languageByTag('vi'), isNull);
      expect(appLanguages.first.tag, 'en');
      // The 10 first-wave drafts plus English have translations.
      const wave1 = [
        'en',
        'es',
        'pt-BR',
        'fr',
        'de',
        'it',
        'ja',
        'ko',
        'id',
        'tr',
        'ar',
      ];
      for (final t in wave1) {
        expect(isTranslated(languageByTag(t)!), isTrue, reason: t);
      }
      expect(appLanguages.where(isTranslated), hasLength(wave1.length));
      expect(languageByTag('zh-Hans')!.locale.scriptCode, 'Hans');
      expect(languageByTag('pt-BR')!.locale.countryCode, 'BR');
    },
  );

  testWidgets('ITEM-SCR13-20: release build shows only reviewed languages as '
      'ready; the rest are Coming soon and a tap asks by email', (
    tester,
  ) async {
    phone(tester);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final lang = AppLanguageSetting();
    final mail = FakeMail();
    await h.pumpSettings(tester, language: lang, mail: mail);
    await openLanguages(tester);
    expect(find.byType(LanguageScreen), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    // Spanish is translated but not yet reviewed: a release build lists it
    // under Coming soon.
    await tester.enterText(find.byKey(LanguageScreen.searchKey), 'span');
    await tester.pumpAndSettle();
    expect(find.byKey(LanguageScreen.rowKey('es')), findsOneWidget);
    expect(find.byKey(LanguageScreen.rowKey('de')), findsNothing);
    await tester.tap(find.byKey(LanguageScreen.rowKey('es')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(LanguageScreen.sendKey));
    await tester.pumpAndSettle();
    expect(mail.sent, hasLength(1));
    expect(mail.sent.single.to, supportEmail);
    expect(mail.sent.single.subject, contains('Español'));
    expect(lang.value, isNull); // asking does not switch the app
    await finish(tester);
  });

  testWidgets('ITEM-SCR13-20: dev build picks a draft language, the app '
      'switches at once and it is kept', (tester) async {
    phone(tester);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final lang = AppLanguageSetting();
    await h.pumpSettings(
      tester,
      language: lang,
      mail: FakeMail(),
      draftLanguages: true,
    );
    await openLanguages(tester);
    expect(find.text('Spanish · draft translation'), findsOneWidget);
    await tester.tap(find.byKey(LanguageScreen.rowKey('es')));
    await tester.pumpAndSettle();
    expect(lang.value, 'es');
    expect(
      await tester.runAsync(() => h.settings.read(AppLanguageSetting.key)),
      'es',
    );
    final loc = Localizations.localeOf(
      tester.element(find.byKey(SettingsScreen.languageRowKey)),
    );
    expect(loc.languageCode, 'es');
    expect(find.text('Español'), findsWidgets); // the row's value
    final again = AppLanguageSetting();
    await tester.runAsync(() => again.load(h.settings));
    expect(again.value, 'es');
    await finish(tester);
  });

  testWidgets('ITEM-SCR13-20: Arabic lays out right to left', (tester) async {
    phone(tester);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final lang = AppLanguageSetting('ar');
    await h.pumpSettings(
      tester,
      language: lang,
      mail: FakeMail(),
      draftLanguages: true,
    );
    final ctx = tester.element(find.byType(SettingsScreen));
    expect(Directionality.of(ctx), TextDirection.rtl);
    await openLanguages(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../../docs/screens/CR-046/scr13_language_ar.png'),
    );
    await finish(tester);
  });

  testWidgets('ITEM-SCR13-20: Another language sends the typed name; no email '
      'app shows the address to copy', (tester) async {
    phone(tester);
    final h = SettingsHarness();
    addTearDown(h.db.close);
    final mail = FakeMail(hasApp: false);
    await h.pumpSettings(tester, language: AppLanguageSetting(), mail: mail);
    await openLanguages(tester);
    await tester.scrollUntilVisible(
      find.byKey(LanguageScreen.otherKey),
      200,
      scrollable: find
          .descendant(
            of: find.byType(LanguageScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../../docs/screens/CR-046/scr13_language_bottom.png',
      ),
    );
    await tester.tap(find.byKey(LanguageScreen.otherKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(LanguageScreen.otherFieldKey), 'Yorùbá');
    await tester.tap(find.byKey(LanguageScreen.sendKey));
    await tester.pumpAndSettle();
    expect(mail.sent.single.subject, contains('Yorùbá'));
    expect(mail.sent.single.body, isNot(contains('diary')));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining(supportEmail), findsOneWidget);
    await finish(tester);
  });
}
