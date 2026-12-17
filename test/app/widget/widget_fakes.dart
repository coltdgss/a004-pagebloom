// © 2026 G-SS CO.,LTD
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/features/widget/home_widget_sync.dart';
import 'package:pagebloom/theme/brand.dart';

import '../today/today_fakes.dart';

class FakeHomeWidget implements HomeWidgetPort {
  final saved = <String, String>{};
  int refreshes = 0;
  Uri? launchedWith;
  final _clicks = StreamController<Uri?>.broadcast();

  void click(Uri uri) => _clicks.add(uri);

  @override
  Future<void> save(Map<String, String> data) async => saved.addAll(data);
  @override
  Future<void> refresh() async => refreshes++;
  @override
  Future<Uri?> initialLaunch() async => launchedWith;
  @override
  Stream<Uri?> get clicks => _clicks.stream;
}

class WidgetHarness extends TodayHarness {
  final port = FakeHomeWidget();
  late final sync = HomeWidgetSync(
    entries: reader,
    port: port,
    clock: () => testNow,
  );
}

/// Flutter drawing of android/app/src/main/res/layout/pagebloom_widget.xml,
/// for the screenshots only (the real widget is a RemoteViews layout).
class WidgetPreview extends StatelessWidget {
  const WidgetPreview({super.key, required this.label, required this.dark});
  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final surface = dark ? Brand.navy : const Color(0xFFF6F7FB);
    final text = dark ? const Color(0xFFF6F7FB) : Brand.navy;
    return Center(
      child: Container(
        width: 250,
        height: 72,
        padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: text,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'PlusJakartaSans',
                ),
              ),
            ),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: text, shape: BoxShape.circle),
              foregroundDecoration: _PlusDecoration(surface),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlusDecoration extends Decoration {
  const _PlusDecoration(this.color);
  final Color color;
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _PlusPainter(color);
}

class _PlusPainter extends BoxPainter {
  _PlusPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration cfg) {
    final c = offset + Offset(cfg.size!.width / 2, cfg.size!.height / 2);
    final p = Paint()
      ..color = color
      ..strokeWidth = 2.25
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(c - const Offset(7, 0), c + const Offset(7, 0), p)
      ..drawLine(c - const Offset(0, 7), c + const Offset(0, 7), p);
  }
}
