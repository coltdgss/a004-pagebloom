// © 2026 G-SS CO.,LTD
// A004-T-014 CR-014: share preview with area select, small app mark and Confirm.
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/glyphs.dart';
import '../page/page_render.dart';
import 'export_service.dart';

enum CropShape { whole, square, story, free }

/// Pushes the preview; returns true when the share sheet got a target
/// (EVT-SCR09-04, the moment an interstitial may be checked).
Future<bool> openSharePreview(
  BuildContext context, {
  required PageData page,
  required ExportService exporter,
  required ExportSettings settings,
  required SharePort share,
}) async {
  final r = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => SharePreview(
        page: page,
        exporter: exporter,
        settings: settings,
        share: share,
      ),
    ),
  );
  return r ?? false;
}

class SharePreview extends StatefulWidget {
  const SharePreview({
    super.key,
    required this.page,
    required this.exporter,
    required this.settings,
    required this.share,
  });

  final PageData page;
  final ExportService exporter;
  final ExportSettings settings;
  final SharePort share;

  /// Logical width of the page drawn for export (×3 = 1080 px).
  static const pageWidth = 360.0;

  static const confirmKey = ValueKey('share.confirm');
  static const markKey = ValueKey('share.appMark');
  static const frameKey = ValueKey('share.frame');
  static const handleKey = ValueKey('share.handle');
  static ValueKey<String> shapeKey(CropShape s) => ValueKey('share.${s.name}');

  @override
  State<SharePreview> createState() => _SharePreviewState();
}

class _SharePreviewState extends State<SharePreview> {
  final _boundary = GlobalKey();
  Size? _pageSize;
  CropShape _shape = CropShape.whole;
  Rect _crop = const Rect.fromLTWH(0, 0, 1, 1);
  bool _mark = false;
  bool _metadata = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadChoices();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  Future<void> _loadChoices() async {
    final mark = await widget.settings.appMark();
    final meta = await widget.settings.metadata();
    if (mounted) {
      setState(() {
        _mark = mark;
        _metadata = meta;
      });
    }
  }

  void _measure() {
    final box = _boundary.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !mounted) return;
    if (_pageSize != box.size) setState(() => _pageSize = box.size);
  }

  /// A shape keeps the frame's centre and takes the largest size that fits.
  void _pickShape(CropShape s) {
    final size = _pageSize;
    setState(() {
      _shape = s;
      if (s == CropShape.whole || size == null) {
        _crop = const Rect.fromLTWH(0, 0, 1, 1);
        return;
      }
      if (s == CropShape.free) return;
      final ratio = s == CropShape.square ? 1.0 : 9 / 16; // width / height
      var w = size.width;
      var h = w / ratio;
      if (h > size.height) {
        h = size.height;
        w = h * ratio;
      }
      final fw = w / size.width, fh = h / size.height;
      final c = _crop.center;
      final left = (c.dx - fw / 2).clamp(0.0, 1 - fw);
      final top = (c.dy - fh / 2).clamp(0.0, 1 - fh);
      _crop = Rect.fromLTWH(left, top, fw, fh);
    });
  }

  void _move(Offset delta, Size shown) => setState(() {
    final dx = delta.dx / shown.width, dy = delta.dy / shown.height;
    final left = (_crop.left + dx).clamp(0.0, 1 - _crop.width);
    final top = (_crop.top + dy).clamp(0.0, 1 - _crop.height);
    _crop = Rect.fromLTWH(left, top, _crop.width, _crop.height);
  });

  void _resize(Offset delta, Size shown) => setState(() {
    final right = (_crop.right + delta.dx / shown.width).clamp(
      _crop.left + .1,
      1.0,
    );
    final bottom = (_crop.bottom + delta.dy / shown.height).clamp(
      _crop.top + .05,
      1.0,
    );
    _crop = Rect.fromLTRB(_crop.left, _crop.top, right, bottom);
  });

  Future<void> _confirm() async {
    if (_busy) return; // double tap → one export
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _busy = true);
    try {
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(
        pixelRatio: ExportService.width / SharePreview.pageWidth,
      );
      final pngs = await widget.exporter.export(
        image,
        crop: _crop,
        appMark: _mark,
        metadata: _metadata,
      );
      image.dispose();
      final shared = await widget.share.sharePngs(pngs);
      nav.pop(shared);
    } on Object {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(l10n.msgE05)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final labels = {
      CropShape.whole: l10n.shareWhole,
      CropShape.square: l10n.shareSquare,
      CropShape.story: l10n.shareStory,
      CropShape.free: l10n.shareFree,
    };
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: const GlyphIcon(GssGlyph.close),
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        ),
        title: Text(l10n.shareTitle),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(builder: _preview),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l10n.shareHint, style: theme.textTheme.bodyMedium),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in CropShape.values)
                    ChoiceChip(
                      key: SharePreview.shapeKey(s),
                      label: Text(labels[s]!),
                      selected: _shape == s,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: _busy ? null : (_) => _pickShape(s),
                    ),
                ],
              ),
            ),
            // ITEM-SCR09-07 (RULE-12): off by default, the choice is kept.
            SwitchListTile(
              key: SharePreview.markKey,
              title: Text(l10n.pageAppMark),
              value: _mark,
              onChanged: _busy
                  ? null
                  : (v) {
                      setState(() => _mark = v);
                      widget.settings.setAppMark(v);
                    },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: FilledButton(
                key: SharePreview.confirmKey,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _busy ? null : _confirm,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(l10n.shareConfirm),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _preview(BuildContext context, BoxConstraints c) {
    final l10n = AppLocalizations.of(context);
    final page = RepaintBoundary(
      key: _boundary,
      child: MediaQuery.withNoTextScaling(
        child: SizedBox(
          width: SharePreview.pageWidth,
          child: PageRender(data: widget.page),
        ),
      ),
    );
    final size = _pageSize;
    if (size == null) {
      // First frame: lay the page out at its export width to measure it.
      return ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          maxWidth: SharePreview.pageWidth,
          minWidth: SharePreview.pageWidth,
          child: page,
        ),
      );
    }
    final scale = [
      c.maxWidth / size.width,
      c.maxHeight / size.height,
    ].reduce((a, b) => a < b ? a : b);
    final shown = Size(size.width * scale, size.height * scale);
    final frame = Rect.fromLTRB(
      _crop.left * shown.width,
      _crop.top * shown.height,
      _crop.right * shown.width,
      _crop.bottom * shown.height,
    );
    return Center(
      child: SizedBox.fromSize(
        size: shown,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox.fromSize(size: size, child: page),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _Shade(frame))),
            ),
            Positioned.fromRect(
              rect: frame,
              child: GestureDetector(
                key: SharePreview.frameKey,
                behavior: HitTestBehavior.opaque,
                onPanUpdate: _busy || _shape == CropShape.whole
                    ? null
                    : (d) => _move(d.delta, shown),
                child: const SizedBox.expand(),
              ),
            ),
            if (_shape == CropShape.free)
              Positioned(
                // Inside the frame so the whole 48 dp target can be hit.
                left: frame.right - 48,
                top: frame.bottom - 48,
                width: 48,
                height: 48,
                child: Semantics(
                  label: l10n.shareResize,
                  child: GestureDetector(
                    key: SharePreview.handleKey,
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: _busy ? null : (d) => _resize(d.delta, shown),
                    child: Center(
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black54, width: 2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Dims what will not be shared and outlines the frame.
class _Shade extends CustomPainter {
  const _Shade(this.frame);
  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRect(frame),
    );
    canvas.drawPath(outside, Paint()..color = const Color(0x8C000000));
    canvas.drawRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_Shade old) => old.frame != frame;
}
