// © 2026 G-SS CO.,LTD
// STD-SCR-06 One-time purchase: what is bought in two plain facts, the
// store's own price inside the button, Close always visible. No timers, no
// pre-ticked extras, no fake discounts.
import 'package:material_ui/material_ui.dart';

import '../ports.dart';

class GssPurchaseBenefit {
  const GssPurchaseBenefit(this.icon, this.text);
  final Widget icon;
  final String text;
}

class GssPurchaseScreen extends StatefulWidget {
  const GssPurchaseScreen({
    super.key,
    required this.title,
    required this.benefits,
    required this.buyLabel,
    required this.price,
    required this.onBuy,
    required this.messageFor,
    required this.offlineMessage,
    required this.closeIcon,
  });

  final String title;
  final List<GssPurchaseBenefit> benefits;

  /// "Remove ads for {price}".
  final String Function(String price) buyLabel;

  /// The store's price text; null when the store cannot be reached.
  final Future<String?> Function() price;
  final Future<StorePurchaseResult> Function() onBuy;

  /// Short message for a purchase that did not complete (failed, cancelled,
  /// pending); null for none.
  final String? Function(StorePurchaseResult result) messageFor;
  final String offlineMessage;

  /// The app's own close glyph (gss_core ships no icon set).
  final Widget closeIcon;

  static const buyKey = ValueKey('gss.purchase.buy');
  static const closeKey = ValueKey('gss.purchase.close');
  static const messageKey = ValueKey('gss.purchase.message');

  @override
  State<GssPurchaseScreen> createState() => _GssPurchaseScreenState();
}

class _GssPurchaseScreenState extends State<GssPurchaseScreen> {
  String? _price;
  bool _loading = true;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await widget.price();
    if (!mounted) return;
    setState(() {
      _price = p;
      _loading = false;
      _message = p == null ? widget.offlineMessage : null;
    });
  }

  Future<void> _buy() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final r = await widget.onBuy();
    if (!mounted) return;
    if (r == StorePurchaseResult.purchased) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _message = widget.messageFor(r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final price = _price;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: GssPurchaseScreen.closeKey,
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: widget.closeIcon,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 24),
              for (final b in widget.benefits)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      SizedBox.square(dimension: 28, child: b.icon),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(b.text, style: theme.textTheme.titleMedium),
                      ),
                    ],
                  ),
                ),
              const Spacer(),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _message!,
                    key: GssPurchaseScreen.messageKey,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              SizedBox(
                height: 56,
                child: FilledButton(
                  key: GssPurchaseScreen.buyKey,
                  onPressed: price == null || _busy ? null : _buy,
                  child: _loading || _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          price == null ? widget.title : widget.buyLabel(price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
