// © 2026 G-SS CO.,LTD
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repos/settings_repository.dart';
import '../../l10n/gen/app_localizations.dart';

/// One language of the picker (A004-CR-046). [native] is the language's own
/// name (an autonym, the same in every app language), so people find theirs
/// whatever language the app is in now.
class AppLanguage {
  const AppLanguage(this.tag, this.native, this.english, [this.served]);
  final String tag;
  final String native;
  final String english;

  /// The ARB locale that serves this language when it differs from [tag]:
  /// gen-l10n needs a language-only file before a regional one, so Brazilian
  /// Portuguese lives in app_pt.arb.
  final String? served;

  Locale get locale {
    final p = tag.split('-');
    if (p.length == 1) return Locale(p[0]);
    final second = p[1];
    // zh-Hans / zh-Hant are scripts; pt-BR / pt-PT are regions.
    return second.length == 4
        ? Locale.fromSubtags(languageCode: p[0], scriptCode: second)
        : Locale(p[0], second);
  }
}

/// The 50 most used languages among Pagebloom's markets (Vietnamese is left
/// out while Vietnam is locked, vn_release_locked). Order: by speakers.
const appLanguages = <AppLanguage>[
  AppLanguage('en', 'English', 'English'),
  AppLanguage('es', 'Español', 'Spanish'),
  AppLanguage(
    'pt-BR',
    'Português (Brasil)', // copy-ok: endonym
    'Portuguese (Brazil)',
    'pt',
  ),
  AppLanguage('fr', 'Français', 'French'),
  AppLanguage('de', 'Deutsch', 'German'),
  AppLanguage('it', 'Italiano', 'Italian'),
  AppLanguage('ja', '日本語', 'Japanese'),
  AppLanguage('ko', '한국어', 'Korean'),
  AppLanguage('zh-Hans', '简体中文', 'Chinese (Simplified)'),
  AppLanguage('zh-Hant', '繁體中文', 'Chinese (Traditional)'),
  AppLanguage('ru', 'Русский', 'Russian'),
  AppLanguage('ar', 'العربية', 'Arabic'),
  AppLanguage('hi', 'हिन्दी', 'Hindi'),
  AppLanguage('bn', 'বাংলা', 'Bengali'),
  AppLanguage('id', 'Bahasa Indonesia', 'Indonesian'),
  AppLanguage('ms', 'Bahasa Melayu', 'Malay'),
  AppLanguage('th', 'ไทย', 'Thai'),
  AppLanguage('tr', 'Türkçe', 'Turkish'),
  AppLanguage('pl', 'Polski', 'Polish'),
  AppLanguage('nl', 'Nederlands', 'Dutch'),
  AppLanguage('sv', 'Svenska', 'Swedish'),
  AppLanguage('da', 'Dansk', 'Danish'),
  AppLanguage('nb', 'Norsk bokmål', 'Norwegian'),
  AppLanguage('fi', 'Suomi', 'Finnish'),
  AppLanguage('cs', 'Čeština', 'Czech'),
  AppLanguage('sk', 'Slovenčina', 'Slovak'),
  AppLanguage('hu', 'Magyar', 'Hungarian'),
  AppLanguage('ro', 'Română', 'Romanian'), // copy-ok: endonym
  AppLanguage('bg', 'Български', 'Bulgarian'),
  AppLanguage('el', 'Ελληνικά', 'Greek'),
  AppLanguage('uk', 'Українська', 'Ukrainian'),
  AppLanguage('he', 'עברית', 'Hebrew'),
  AppLanguage('fa', 'فارسی', 'Persian'),
  AppLanguage('ur', 'اردو', 'Urdu'),
  AppLanguage('ta', 'தமிழ்', 'Tamil'),
  AppLanguage('te', 'తెలుగు', 'Telugu'),
  AppLanguage('mr', 'मराठी', 'Marathi'),
  AppLanguage('gu', 'ગુજરાતી', 'Gujarati'),
  AppLanguage('kn', 'ಕನ್ನಡ', 'Kannada'),
  AppLanguage('ml', 'മലയാളം', 'Malayalam'),
  AppLanguage('pa', 'ਪੰਜਾਬੀ', 'Punjabi'),
  AppLanguage('fil', 'Filipino', 'Filipino'),
  AppLanguage('sw', 'Kiswahili', 'Swahili'),
  AppLanguage('hr', 'Hrvatski', 'Croatian'),
  AppLanguage('sr', 'Српски', 'Serbian'),
  AppLanguage('sl', 'Slovenščina', 'Slovenian'),
  AppLanguage('lt', 'Lietuvių', 'Lithuanian'),
  AppLanguage('lv', 'Latviešu', 'Latvian'),
  AppLanguage('et', 'Eesti', 'Estonian'),
  AppLanguage(
    'pt-PT',
    'Português (Portugal)', // copy-ok: endonym
    'Portuguese (Portugal)',
  ),
];

/// Languages whose translation a native speaker has checked. Only these show
/// as ready in release builds; other translated languages are drafts and show
/// only in dev builds (like legalTextsReviewed). The Owner adds a tag here
/// after the review.
const reviewedLanguageTags = {'en'};

bool _sameLocale(Locale a, Locale b) =>
    a.languageCode == b.languageCode &&
    (a.scriptCode ?? '') == (b.scriptCode ?? '') &&
    (a.countryCode ?? '') == (b.countryCode ?? '');

/// Has the app a translation for [l]?
bool isTranslated(AppLanguage l) {
  final served = l.served == null
      ? l.locale
      : AppLanguage(l.served!, '', '').locale;
  return AppLocalizations.supportedLocales.any((s) => _sameLocale(s, served));
}

AppLanguage? languageByTag(String? tag) {
  for (final l in appLanguages) {
    if (l.tag == tag) return l;
  }
  return null;
}

/// SCR-13 Language > App language (TBL-07 `app.language`). Null follows the
/// phone's language.
class AppLanguageSetting extends ValueNotifier<String?> {
  AppLanguageSetting([super.value]);

  static const key = 'app.language';

  Locale? get locale => languageByTag(value)?.locale;

  Future<void> load(SettingsRepository settings) async {
    final tag = await settings.read(key);
    value = languageByTag(tag) == null ? null : tag;
  }

  Future<void> choose(SettingsRepository settings, String? tag) async {
    value = tag;
    await settings.write(key, tag ?? '');
  }
}

/// Opens the person's own email app with a filled-in note (CR-046). The app
/// has no server; the person sees the note and decides to send it.
abstract interface class MailPort {
  /// False when the phone has no email app.
  Future<bool> compose({
    required String to,
    required String subject,
    required String body,
  });
}

/// Android: ACTION_SENDTO mailto (MainActivity channel).
class SystemMail implements MailPort {
  const SystemMail();
  static const _calls = MethodChannel('com.gsslabs.pagebloom/mail');

  @override
  Future<bool> compose({
    required String to,
    required String subject,
    required String body,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _calls.invokeMethod<bool>('compose', {
            'to': to,
            'subject': subject,
            'body': body,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

/// Where language requests go: the developer email shown on Google Play
/// (verified 2026-12-12), the same as in Privacy and Terms.
const supportEmail = 'info@wtemple.app';
