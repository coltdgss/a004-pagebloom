// © 2026 G-SS CO.,LTD
// In-content ad slot (banner or native). Nothing is drawn until an ad has
// loaded, so no fill, offline or a blocked request collapse to 0 dp.
import 'package:material_ui/material_ui.dart';

import 'ad_service.dart';

class GssAdSlot extends StatefulWidget {
  const GssAdSlot({
    super.key,
    required this.service,
    required this.unit,
    required this.format,
    required this.label,
    this.onVisible,
  });

  final AdService service;
  final String unit;
  final GssAdFormat format;

  /// The app's localised "Ad" label (RULE-06), shown above every ad.
  final String label;

  /// Told true when an ad is drawn and false when it goes (no fill, consent
  /// withdrawn, slot removed). Apps use it to keep motion away from ads.
  final ValueChanged<bool>? onVisible;

  static const labelKey = ValueKey('gss.ad.label');

  @override
  State<GssAdSlot> createState() => _GssAdSlotState();
}

class _GssAdSlotState extends State<GssAdSlot> {
  LoadedAd? _ad;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final width = MediaQuery.sizeOf(context).width - 32;
    widget.service.load(widget.format, widget.unit, width: width).then((ad) {
      if (!mounted) {
        ad?.dispose();
        return;
      }
      setState(() => _ad = ad);
      if (ad != null) widget.onVisible?.call(true);
    });
  }

  @override
  void initState() {
    super.initState();
    widget.service.changes?.addListener(_recheck);
  }

  void _recheck() {
    if (widget.service.allowed(widget.unit) != null || _ad == null) return;
    _ad!.dispose();
    setState(() => _ad = null);
    widget.onVisible?.call(false);
  }

  @override
  void dispose() {
    widget.service.changes?.removeListener(_recheck);
    if (_ad != null) widget.onVisible?.call(false);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    // Looks unlike an entry card: outlined, no fill, labelled (RULE-06).
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                key: GssAdSlot.labelKey,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(widget.label, style: theme.textTheme.labelSmall),
              ),
              const SizedBox(height: 6),
              SizedBox(height: ad.height, child: ad.build(context)),
            ],
          ),
        ),
      ),
    );
  }
}
