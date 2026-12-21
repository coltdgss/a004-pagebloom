// © 2026 G-SS CO.,LTD
// A004-CR-033 (proposal): the Pop 3D building blocks rendered by Flutter, to
// compare with the HTML sample before any screen changes.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/theme/pop.dart';

import 'shell/shell_test.dart' show loadBrandFont;

Future<void> _loadDisplay() async {
  final loader = FontLoader(Pop.display);
  for (final f in ['Bold', 'ExtraBold']) {
    final b = File('assets/fonts/BricolageGrotesque-$f.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(b.buffer)));
  }
  await loader.load();
}

void main() {
  testWidgets('Pop kit: headline, card, orbs, main button', (tester) async {
    await loadBrandFont();
    await _loadDisplay();
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var picked = 4;
    var pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'PlusJakartaSans'),
        home: StatefulBuilder(
          builder: (context, set) => Scaffold(
            body: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF7B5CFF),
                    Color(0xFFB56BFF),
                    Color(0xFFFF8FC7),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 48, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hey Mai,\nhow is the vibe?',
                      style: Pop.headline(Colors.white),
                    ),
                    const SizedBox(height: 20),
                    PopCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "TODAY'S PROMPT",
                            style: Pop.kicker(const Color(0xFF6A4BE0)),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'What made you smile this morning?',
                            style: Pop.title(Pop.ink, size: 26),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (var l = 1; l <= 5; l++)
                                MoodOrb(
                                  key: ValueKey('orb$l'),
                                  level: l,
                                  label: 'mood $l',
                                  selected: picked == l,
                                  onTap: () => set(() => picked = l),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          PopButton(
                            label: "Write today's page",
                            onPressed: () => pressed++,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../../docs/screens/CR-033/pop_kit.png'),
    );
    await tester.tap(find.byKey(const ValueKey('orb2')));
    await tester.pumpAndSettle();
    expect(picked, 2);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('orb2'))).label,
      'mood 2',
    );
    await tester.tap(find.text("Write today's page"));
    expect(pressed, 1);
    expect(
      tester.getSize(find.byType(PopButton)).height,
      greaterThanOrEqualTo(48),
    );
  });
}
