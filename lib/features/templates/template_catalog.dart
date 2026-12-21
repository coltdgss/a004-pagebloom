// © 2026 G-SS CO.,LTD
// A004-T-010 (FN-05, FN-06, CR-008): names and Work layout sections.
import 'package:intl/intl.dart';

import '../../data/page_blocks.dart';
import '../../l10n/gen/app_localizations.dart';
import 'frames.dart';
import 'page_colours.dart';
import 'work_layouts.dart';

String frameName(AppLocalizations l, FrameFamily f) => switch (f) {
  FrameFamily.scrapbook => l.frameScrapbook,
  FrameFamily.nightJournal => l.frameNightJournal,
  FrameFamily.moodboard => l.frameMoodboard,
  FrameFamily.botanical => l.frameBotanical,
  FrameFamily.polaroid => l.framePolaroid,
  FrameFamily.washiTape => l.frameWashiTape,
  FrameFamily.notebook => l.frameNotebook,
  FrameFamily.postcard => l.framePostcard,
  FrameFamily.filmStrip => l.frameFilmStrip,
  FrameFamily.sunshine => l.frameSunshine,
  FrameFamily.neonGrid => l.frameNeonGrid,
  FrameFamily.fairyGarden => l.frameFairyGarden,
  FrameFamily.pinkStage => l.framePinkStage,
};

String colourName(AppLocalizations l, PageColour c) => switch (c) {
  PageColour.paper => l.colourPaper,
  PageColour.blush => l.colourBlush,
  PageColour.sky => l.colourSky,
  PageColour.sage => l.colourSage,
  PageColour.sand => l.colourSand,
  PageColour.lilac => l.colourLilac,
  PageColour.night => l.colourNight,
};

String layoutName(AppLocalizations l, WorkLayout w) => switch (w) {
  WorkLayout.dailyLog => l.layoutDaily,
  WorkLayout.meetingNote => l.layoutMeeting,
  WorkLayout.checklist => l.layoutChecklist,
  WorkLayout.weeklyPlan => l.layoutWeekly,
  WorkLayout.projectLog => l.layoutProject,
  WorkLayout.blankGrid => l.layoutBlank,
};

/// Section headings of a Work layout, in order (CR-008 item 3).
List<String> layoutSections(AppLocalizations l, WorkLayout w) => switch (w) {
  WorkLayout.dailyLog => [
    l.layoutDailyHighlights,
    l.layoutDailyTasks,
    l.layoutDailyEndOfDay,
  ],
  WorkLayout.meetingNote => [
    l.layoutMeetingAttendees,
    l.layoutMeetingNotes,
    l.layoutMeetingActions,
  ],
  WorkLayout.checklist => [l.layoutChecklistTop3, l.layoutChecklistAlso],
  WorkLayout.weeklyPlan => [l.layoutWeeklyFocus],
  WorkLayout.projectLog => [
    l.layoutProjectStatus,
    l.layoutProjectDone,
    l.layoutProjectNext,
    l.layoutProjectBlockers,
  ],
  WorkLayout.blankGrid => const [],
};

FrameFamily? frameById(String? id) {
  for (final f in FrameFamily.values) {
    if (f.id == id) return f;
  }
  return null;
}

PageColour? colourById(String? id) {
  for (final c in PageColour.values) {
    if (c.id == id) return c;
  }
  return null;
}

WorkLayout? layoutById(String? id) {
  for (final w in WorkLayout.values) {
    if (w.id == id) return w;
  }
  return null;
}

/// Section blocks for [w]. Checklist-like sections get a checklist block, the
/// rest a text block; a weekly plan adds one heading per weekday (names from
/// the system locale).
List<PageBlock> sectionBlocks(
  AppLocalizations l,
  WorkLayout w,
  String Function() newId, {
  String? locale,
}) {
  final out = <PageBlock>[];
  void section(String title, {bool list = false, int items = 1}) {
    out
      ..add(PageBlock(id: newId(), kind: BlockKind.heading, text: title))
      ..add(
        list
            ? PageBlock(
                id: newId(),
                kind: BlockKind.checklist,
                items: [for (var i = 0; i < items; i++) const CheckItem('')],
              )
            : PageBlock(id: newId(), kind: BlockKind.text),
      );
  }

  switch (w) {
    case WorkLayout.dailyLog:
      section(l.layoutDailyHighlights);
      section(l.layoutDailyTasks, list: true);
      section(l.layoutDailyEndOfDay);
    case WorkLayout.meetingNote:
      section(l.layoutMeetingAttendees);
      section(l.layoutMeetingNotes);
      section(l.layoutMeetingActions, list: true);
    case WorkLayout.checklist:
      section(l.layoutChecklistTop3, list: true, items: 3);
      section(l.layoutChecklistAlso, list: true);
    case WorkLayout.weeklyPlan:
      section(l.layoutWeeklyFocus);
      final fmt = DateFormat.EEEE(locale);
      // Monday 2024-01-01 .. Sunday, for names only.
      for (var d = 0; d < 7; d++) {
        section(fmt.format(DateTime(2024, 1, 1 + d)));
      }
    case WorkLayout.projectLog:
      section(l.layoutProjectStatus);
      section(l.layoutProjectDone, list: true);
      section(l.layoutProjectNext, list: true);
      section(l.layoutProjectBlockers);
    case WorkLayout.blankGrid:
      break;
  }
  return out;
}

bool _hasContent(PageBlock b) => switch (b.kind) {
  BlockKind.text || BlockKind.quote => b.text.trim().isNotEmpty,
  BlockKind.checklist ||
  BlockKind.bullets ||
  BlockKind.numbers => b.items.any((i) => i.text.trim().isNotEmpty),
  BlockKind.heading || BlockKind.divider => false,
  BlockKind.photo || BlockKind.voice || BlockKind.mood => true,
  BlockKind.ink => b.strokes.isNotEmpty,
};

/// AC FN05-02: switching layout keeps every piece of content. The lead block
/// stays first, the new layout's sections follow, and old content that is not
/// the lead moves under a Notes heading at the end.
List<PageBlock> switchLayout({
  required AppLocalizations l,
  required List<PageBlock> blocks,
  required String leadId,
  required WorkLayout to,
  required String Function() newId,
  String? locale,
}) {
  final lead = blocks.firstWhere((b) => b.id == leadId);
  final kept = [
    for (final b in blocks)
      if (b.id != leadId && _hasContent(b)) b,
  ];
  return [
    lead,
    ...sectionBlocks(l, to, newId, locale: locale),
    if (kept.isNotEmpty) ...[
      PageBlock(
        id: newId(),
        kind: BlockKind.heading,
        text: l.layoutMeetingNotes,
      ),
      ...kept,
    ],
  ];
}
