// © 2026 G-SS CO.,LTD
// CR-008 samples for the Owner: frame families, page colours, Work layouts and
// stickers rendered by the app's own painters. Labels here are the proposed
// English names (they become ARB keys once CR-008 is approved).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/features/templates/frames.dart';
import 'package:pagebloom/features/templates/page_colours.dart';
import 'package:pagebloom/features/templates/stickers.dart';
import 'package:pagebloom/features/templates/work_layouts.dart';

import '../shell/shell_test.dart' show loadBrandFont;

const _frameNames = {
  FrameFamily.scrapbook: 'Scrapbook',
  FrameFamily.nightJournal: 'Night journal',
  FrameFamily.moodboard: 'Moodboard',
  FrameFamily.botanical: 'Botanical',
  FrameFamily.polaroid: 'Polaroid',
  FrameFamily.washiTape: 'Washi tape',
  FrameFamily.notebook: 'Notebook',
  FrameFamily.postcard: 'Postcard',
  FrameFamily.filmStrip: 'Film strip',
  FrameFamily.sunshine: 'Sunshine',
};

const _colourNames = {
  PageColour.paper: 'Paper',
  PageColour.blush: 'Blush',
  PageColour.sky: 'Sky',
  PageColour.sage: 'Sage',
  PageColour.sand: 'Sand',
  PageColour.lilac: 'Lilac',
  PageColour.night: 'Night',
};

const _layouts = {
  WorkLayout.dailyLog: ('Daily log', ['Highlights', 'Tasks', 'End of day']),
  WorkLayout.meetingNote: ('Meeting note', ['Attendees', 'Notes', 'Actions']),
  WorkLayout.checklist: ('Checklist', ['Top 3', 'Also']),
  WorkLayout.weeklyPlan: ('Weekly plan', ['Focus']),
  WorkLayout.projectLog: (
    'Project log',
    ['Status', 'Done', 'Next', 'Blockers'],
  ),
  WorkLayout.blankGrid: ('Blank grid', <String>[]),
};

const _sample = 'Coffee with Mia, then a long walk by the river. Felt light.';

String _stickerName(StickerKind k) =>
    k.name[0].toUpperCase() + k.name.substring(1);

Widget _sheet(String title, Widget child) => PagebloomApp(
  home: Scaffold(
    backgroundColor: const Color(0xFFF1F4F8),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(child: child),
        ],
      ),
    ),
  ),
);

Widget _label(String s) => Padding(
  padding: const EdgeInsets.only(top: 6),
  child: FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      s,
      maxLines: 1,
      style: const TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
);

Widget _framed(FrameFamily f) => LayoutBuilder(
  builder: (context, box) {
    final i = f.contentInsets;
    return CustomPaint(
      painter: FramePainter(f),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          box.maxWidth * i.left,
          box.maxHeight * i.top,
          box.maxWidth * i.right,
          box.maxHeight * i.bottom,
        ),
        child: Text(
          _sample,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 11,
            height: 1.35,
            color: f.onColor,
          ),
        ),
      ),
    );
  },
);

void main() {
  setUpAll(loadBrandFont);

  void size(WidgetTester tester, double w, double h) {
    tester.view.physicalSize = Size(w * 2, h * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }

  testWidgets('frame families', (tester) async {
    size(tester, 400, 1380);
    await tester.pumpWidget(
      _sheet(
        'CR-008 · 10 Personal frame families',
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 16,
          childAspectRatio: 168 / 250,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final f in FrameFamily.values.where((f) => f.pack == null))
              Column(
                children: [
                  Expanded(child: _framed(f)),
                  _label(_frameNames[f]!),
                ],
              ),
          ],
        ),
      ),
    );
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../../../docs/screens/CR-008/frames.png'),
    );
  });

  testWidgets('page colours', (tester) async {
    size(tester, 400, 330);
    await tester.pumpWidget(
      _sheet(
        'CR-008 · 7 page colours',
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final c in PageColour.values)
              SizedBox(
                width: 80,
                child: Column(
                  children: [
                    Container(
                      height: 100,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: c.color,
                        border: Border.all(color: const Color(0xFFDDE3EA)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Today was a good day.',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 10,
                          color: c.onColor,
                        ),
                      ),
                    ),
                    _label(_colourNames[c]!),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../../../docs/screens/CR-008/colours.png'),
    );
  });

  testWidgets('stickers', (tester) async {
    size(tester, 400, 520);
    await tester.pumpWidget(
      _sheet(
        'CR-008 · 24 stickers',
        GridView.count(
          crossAxisCount: 6,
          mainAxisSpacing: 6,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: .66,
          children: [
            for (final k in StickerKind.values)
              Column(
                children: [StickerView(k, size: 48), _label(_stickerName(k))],
              ),
          ],
        ),
      ),
    );
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../../../docs/screens/CR-008/stickers.png'),
    );
  });

  testWidgets('Work layouts', (tester) async {
    size(tester, 400, 1030);
    await tester.pumpWidget(
      _sheet(
        'CR-008 · 6 Work layouts',
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 16,
          childAspectRatio: 168 / 290,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final e in _layouts.entries)
              Column(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFDDE3EA)),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ClipRect(
                        child: WorkLayoutView(
                          layout: e.key,
                          sections: e.value.$2,
                          progress: e.key == WorkLayout.checklist
                              ? '1 of 5 done'
                              : null,
                        ),
                      ),
                    ),
                  ),
                  _label(e.value.$1),
                ],
              ),
          ],
        ),
      ),
    );
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../../../docs/screens/CR-008/layouts.png'),
    );
  });
}
