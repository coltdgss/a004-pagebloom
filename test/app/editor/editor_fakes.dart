// © 2026 G-SS CO.,LTD
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:pagebloom/features/styles/diary_style.dart';
import 'package:pagebloom/core/gss/stickers/sticker_shop.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/core/gss/age.dart';
import 'package:pagebloom/core/gss/analytics.dart';
import 'package:pagebloom/features/ads/frame_packs.dart';
import 'package:pagebloom/core/gss/privacy_policy.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/editor/draft_store.dart';
import 'package:pagebloom/features/editor/list_markers.dart';
import 'package:pagebloom/features/dictation/dictation.dart';
import 'package:pagebloom/features/editor/editor_screen.dart';
import 'package:pagebloom/features/today/today_screen.dart';
import 'package:pagebloom/features/photos/photo_service.dart';
import 'package:pagebloom/features/scan/scan_port.dart';
import 'package:pagebloom/features/voice/voice_service.dart';

import '../gss/fakes.dart';
import '../today/today_fakes.dart';

import 'package:pagebloom/features/photos/photo_crop.dart';

/// Today + Editor wired like the app, analytics allowed (adult, consent given).
class EditorHarness extends TodayHarness {
  final port = FakeAnalytics();
  late final GssAnalytics allowed = GssAnalytics(port);
  late final writer = EntryWriter(db, clock: () => testNow);
  late final drafts = DraftStore(settings);

  Future<void> allowAnalytics() => allowed.apply(
    PrivacyDecision.from(
      const PrivacyInputs(band: AgeBand.adult, consent: consentOk),
    ),
  );

  EditorScreen editor({
    String mode = 'personal',
    String? entryId,
    EntryWriter? writer,
    List<EditorTool> tools = const [],
    VoiceService? voice,
    DictationPort? dictation,
    PhotoService? photos,
    ScanPort? scanner,
    PhotoCropper? cropper,
    bool openVoice = false,
    StickerShop? stickers,
    FramePacks? framePacks,
    bool showTips = false,
    DateTime Function()? clock,
    ValueListenable<DiaryStyle>? style,
    ValueListenable<WritingDesk>? desk,
    ValueListenable<ListMarker>? bullet,
    ValueChanged<ListMarker>? onDefaultBullet,
  }) => EditorScreen(
    mode: mode,
    entryId: entryId,
    reader: reader,
    writer: writer ?? this.writer,
    drafts: drafts,
    analytics: allowed,
    clock: clock ?? () => testNow,
    tools: tools,
    voice: voice,
    dictation: dictation,
    photos: photos,
    scanner: scanner,
    cropper: cropper,
    openVoice: openVoice,
    stickers: stickers,
    framePacks: framePacks,
    showTips: showTips,
    style: style,
    desk: desk,
    bullet: bullet,
    onDefaultBullet: onDefaultBullet,
  );

  /// Pumps Today; + opens the editor on top, as in the app.
  Future<void> pumpTodayWithEditor(WidgetTester tester) async {
    final p = await service.skipWelcome();
    await tester.pumpWidget(
      PagebloomApp(
        home: Builder(
          builder: (ctx) => TodayScreen(
            profile: p,
            profiles: service,
            entries: reader,
            settings: settings,
            analytics: allowed,
            clock: () => testNow,
            onNewPage: (mode) => Navigator.of(ctx).push(
              MaterialPageRoute<String>(builder: (_) => editor(mode: mode)),
            ),
            onOpenEntry: (_) {},
            onOpenProfile: (_) async => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Pumps the editor alone (inside a route so Close can pop).
  Future<void> pumpEditor(WidgetTester tester, EditorScreen screen) async {
    await tester.pumpWidget(const SizedBox()); // fresh navigator each time
    await tester.pumpWidget(
      PagebloomApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open'),
                onPressed: () => Navigator.of(ctx)
                    .push(MaterialPageRoute<String>(builder: (_) => screen)),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open')));
    await tester.pumpAndSettle();
  }
}
