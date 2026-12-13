// © 2026 G-SS CO.,LTD
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/app/app.dart';
import 'package:pagebloom/data/repos/branch_repository.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/export/export_service.dart';
import 'package:pagebloom/features/export/share_preview.dart';
import 'package:pagebloom/features/insights/streak.dart';
import 'package:pagebloom/features/page/page_view_screen.dart';

import '../today/today_fakes.dart';

class FakeShare implements SharePort {
  final calls = <List<Uint8List>>[];
  bool pick = true;

  @override
  Future<bool> sharePngs(List<Uint8List> pngs) async {
    calls.add(pngs);
    return pick;
  }
}

class PageHarness extends TodayHarness {
  late final writer = EntryWriter(db, clock: () => testNow);
  final share = FakeShare();
  final edited = <String>[];
  final shared = <int>[];
  final exporter = const ExportService(version: '1.0.0');

  /// A saved page with blocks, frame, colour and voice note rows.
  Future<String> addRich({
    String mode = 'personal',
    String? frameId = 'botanical',
    String? colour = 'sky',
    int voiceMs = 32000,
    String body = 'Picnic by the lake with Lan.',
    String? blocksJson,
    int mood = 4,
  }) => writer.create(
    EntryDraft(
      mode: mode,
      mood: mood,
      localDate: localDateKey(testNow),
      body: body,
      blocksJson: blocksJson,
      frameId: frameId,
      colour: colour,
      createdAt: testNow,
      addMedia: [
        if (voiceMs > 0)
          NewMedia(
            kind: 'voice',
            fileName: 'v1.m4a',
            bytes: 1200,
            durationMs: voiceMs,
          ),
      ],
    ),
  );

  late final branches = BranchRepository(db);

  PageViewScreen screen(String id) => PageViewScreen(
    entryId: id,
    reader: reader,
    writer: writer,
    settings: settings,
    analytics: analytics,
    exporter: exporter,
    share: share,
    clock: () => testNow,
    onEdit: (id) async => edited.add(id),
    onShared: shared.add,
    branches: branches,
    media: media,
  );

  Future<void> pumpPage(WidgetTester tester, String id) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      PagebloomApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open'),
                onPressed: () => Navigator.of(ctx)
                    .push(MaterialPageRoute<void>(builder: (_) => screen(id))),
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

  /// Share → preview → Confirm, with real time for the image work.
  Future<void> shareNow(WidgetTester tester, {CropShape? shape}) async {
    await tester.tap(find.byKey(PageViewScreen.shareKey));
    await tester.pumpAndSettle();
    if (shape != null) {
      await tester.tap(find.byKey(SharePreview.shapeKey(shape)));
      await tester.pumpAndSettle();
    }
    await confirm(tester);
  }

  Future<void> confirm(WidgetTester tester) async {
    final before = share.calls.length;
    await tester.tap(find.byKey(SharePreview.confirmKey));
    for (var i = 0; i < 60 && share.calls.length == before; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }
}

/// tEXt chunks of a PNG as key → value.
Map<String, String> pngText(Uint8List png) {
  final out = <String, String>{};
  final b = ByteData.sublistView(png);
  var i = 8;
  while (i + 8 <= png.length) {
    final len = b.getUint32(i);
    final type = String.fromCharCodes(png.sublist(i + 4, i + 8));
    if (type == 'tEXt') {
      final body = png.sublist(i + 8, i + 8 + len);
      final z = body.indexOf(0);
      out[String.fromCharCodes(body.sublist(0, z))] = String.fromCharCodes(
        body.sublist(z + 1),
      );
    }
    i += 12 + len;
  }
  return out;
}
