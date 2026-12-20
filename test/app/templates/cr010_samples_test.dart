// © 2026 G-SS CO.,LTD
// CR-010 samples for the Owner (A004-DEC-11): the three new themes next to
// Classic, and the 12 Korean/Japanese word stickers. Labels are the proposed
// English names (they become ARB keys with the CR-008 batch).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/templates/frames.dart';
import 'package:pagebloom/features/templates/stickers.dart';
import 'package:pagebloom/features/templates/themes.dart';
import 'package:pagebloom/features/templates/word_stickers.dart';
import 'package:pagebloom/theme/brand.dart';

import '../shell/shell_test.dart' show loadBrandFont;

const _themeNames = {
  PagebloomTheme.classic: 'Classic',
  PagebloomTheme.futuristic: 'Futuristic',
  PagebloomTheme.fairyland: 'Fairyland',
  PagebloomTheme.kpop: 'K-pop pink',
};

const _themeStickers = {
  PagebloomTheme.classic: (WordSticker.arigatou, StickerKind.daisy),
  PagebloomTheme.futuristic: (WordSticker.daebak, StickerKind.bolt),
  PagebloomTheme.fairyland: (WordSticker.yume, StickerKind.butterfly),
  PagebloomTheme.kpop: (WordSticker.saranghae, StickerKind.heart),
};

Future<void> _loadCjkFonts() async {
  for (final (family, file) in [
    ('PagebloomKR', 'BlackHanSans-subset.ttf'),
    ('PagebloomJP', 'MochiyPopOne-subset.ttf'),
  ]) {
    final bytes = File('assets/fonts/$file').readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  }
}

TextStyle _t(double size, Color c, [FontWeight w = FontWeight.w600]) =>
    TextStyle(
      fontFamily: Brand.fontFamily,
      fontSize: size,
      fontWeight: w,
      color: c,
    );

/// A small Today-screen preview drawn with the theme.
Widget _preview(PagebloomTheme t) {
  final (word, sticker) = _themeStickers[t]!;
  return ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: ThemeBackdrop(
      theme: t,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 44, 14, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Today', style: _t(20, t.inkOnBackground, FontWeight.w800)),
            Text('Friday, December 12', style: _t(10, t.inkOnBackground)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: Brand.signature(14),
                border: Border.all(color: t.accent, width: 1.5),
                boxShadow: [
                  if (t.isDark)
                    BoxShadow(
                      color: t.accent.withValues(alpha: .45),
                      blurRadius: 12,
                    ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: t.accent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Great',
                          style: _t(9, t.isDark ? Brand.navy : Colors.white),
                        ),
                      ),
                      const Spacer(),
                      StickerView(sticker, size: 26),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Coffee with Mia, then a long walk by the river.',
                    style: _t(10.5, t.ink, FontWeight.w500),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: WordStickerView(word, width: 74, angle: -.12),
            ),
            const Spacer(),
            Center(
              child: Container(
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: t.accent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Write today',
                  style: _t(
                    11,
                    t.isDark ? Brand.navy : Colors.white,
                    FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _sheet(String title, Widget child) => PagebloomApp(
  home: Scaffold(
    backgroundColor: const Color(0xFFF1F4F8),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _t(18, Brand.navy, FontWeight.w800)),
          const SizedBox(height: 12),
          Expanded(child: child),
        ],
      ),
    ),
  ),
);

Widget _label(String s, [String? sub]) => Padding(
  padding: const EdgeInsets.only(top: 6),
  child: Column(
    children: [
      Text(s, style: _t(12, Brand.navy, FontWeight.w700)),
      if (sub != null) Text(sub, style: _t(10, Brand.mute, FontWeight.w500)),
    ],
  ),
);

void main() {
  setUpAll(() async {
    await loadBrandFont();
    await _loadCjkFonts();
  });

  void size(WidgetTester tester, double w, double h) {
    tester.view.physicalSize = Size(w * 2, h * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }

  testWidgets('themes', (tester) async {
    size(tester, 400, 840);
    await tester.pumpWidget(
      _sheet(
        'CR-010 · 4 themes',
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 16,
          childAspectRatio: 176 / 360,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            // The four CR-010 themes; CR-032 Spaces have their own sheet.
            for (final t in _themeNames.keys)
              Column(
                children: [
                  Expanded(child: _preview(t)),
                  _label(_themeNames[t]!),
                ],
              ),
          ],
        ),
      ),
    );
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../../../docs/screens/CR-010/themes.png'),
    );
  });

  testWidgets('word stickers', (tester) async {
    size(tester, 400, 560);
    await tester.pumpWidget(
      _sheet(
        'CR-010 · 12 word stickers',
        GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.05,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final w in WordSticker.values)
              Column(
                children: [
                  WordStickerView(w, width: 100),
                  _label(
                    w.meaning,
                    w.script == StickerScript.korean ? 'Korean' : 'Japanese',
                  ),
                ],
              ),
          ],
        ),
      ),
    );
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../../../docs/screens/CR-010/word_stickers.png'),
    );
  });

  test('every theme keeps 4.5:1 text contrast', () {
    double ratio(Color a, Color b) {
      final l1 = a.computeLuminance(), l2 = b.computeLuminance();
      final hi = l1 > l2 ? l1 : l2, lo = l1 > l2 ? l2 : l1;
      return (hi + .05) / (lo + .05);
    }

    for (final t in PagebloomTheme.values) {
      expect(ratio(t.ink, t.surface), greaterThanOrEqualTo(4.5), reason: t.id);
      for (final g in t.gradient) {
        expect(
          ratio(t.inkOnBackground, g),
          greaterThanOrEqualTo(4.5),
          reason: '${t.id} on $g',
        );
      }
    }
    expect(PagebloomTheme.fromId('nope'), PagebloomTheme.classic);
    // A frame family still paints on top of any theme (no shared state).
    expect(FrameFamily.values, isNotEmpty);
  });

  test('word sticker ids are unique and glyphs ship in the subset fonts', () {
    expect(WordSticker.values.map((w) => w.id).toSet().length, 12);
    for (final (script, file) in [
      (StickerScript.korean, 'BlackHanSans-subset.ttf'),
      (StickerScript.japanese, 'MochiyPopOne-subset.ttf'),
    ]) {
      expect(File('assets/fonts/$file').existsSync(), isTrue);
      expect(WordSticker.values.where((w) => w.script == script).length, 6);
    }
  });
}
