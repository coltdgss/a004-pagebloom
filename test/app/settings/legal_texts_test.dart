// © 2026 G-SS CO.,LTD
// LEG-004 drafts: bundled, readable, dev-only until reviewed.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/app/flavor.dart';
import 'package:pagebloom/features/settings/legal_texts.dart';
import 'package:pagebloom/l10n/gen/app_localizations_en.dart';

void main() {
  final l = AppLocalizationsEn();

  test('dev builds list Terms and Privacy; prod waits for review', () {
    final dev = legalDocuments(l, Flavor.dev);
    expect(dev.map((d) => d.title), ['Terms of use', 'Privacy policy']);
    expect(legalTextsReviewed, isFalse);
    expect(legalDocuments(l, Flavor.prod), isEmpty);
  });

  test('texts exist, name the publisher and carry no internal notes', () {
    for (final d in legalDocuments(l, Flavor.dev)) {
      final text = File(d.asset).readAsStringSync();
      expect(text, contains('G-SS CO.,LTD'));
      expect(text, contains('13'));
      expect(text.contains('⟦'), isFalse);
      expect(RegExp(r'TODO|TBD|\[[A-Z ]+\]').hasMatch(text), isFalse);
    }
    final privacy = File('assets/legal/privacy_en.txt').readAsStringSync();
    // RULE-07 promise and the under-13 rule are stated plainly.
    expect(privacy, contains('never contain your words'));
    expect(privacy, contains('Users under 13 see no ads'));
  });
}
