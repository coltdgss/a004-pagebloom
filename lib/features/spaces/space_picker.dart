// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../core/gss/billing/ad_free.dart';
import '../../core/gss/ports.dart';
import '../../core/gss/screens/unlock_sheet.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../templates/themes.dart';
import 'space_layer.dart';
import 'space_unlocks.dart';

String spaceName(AppLocalizations l, PagebloomTheme t) => switch (t) {
  PagebloomTheme.classic => l.themeClassic,
  PagebloomTheme.fairyland => l.themeFairyland,
  PagebloomTheme.sky => l.themeSky,
  PagebloomTheme.galaxy => l.themeGalaxy,
  PagebloomTheme.ocean => l.themeOcean,
  PagebloomTheme.firefly => l.themeFirefly,
  PagebloomTheme.candy => l.themeCandy,
  PagebloomTheme.futuristic => l.themeFuturistic,
  PagebloomTheme.kpop => l.themeKpop,
};

/// A004-CR-032 SCR-13 Spaces sheet: every Space as a small live preview.
/// A tap on an open one applies it at once; a locked one shows the SCR-16
/// unlock sheet (value first: its live preview, then a user-started ad, then
/// the quieter Spaces pack when the store has a price).
class SpacePicker extends StatefulWidget {
  const SpacePicker({
    super.key,
    required this.current,
    required this.onChoose,
    this.unlocks,
    this.pack,
  });

  final PagebloomTheme current;
  final Future<void> Function(PagebloomTheme t) onChoose;

  /// Null: every Space is open (tests, previews).
  final SpaceUnlocks? unlocks;
  final AdFreeEntitlement? pack;

  static ValueKey<String> tileKey(String id) => ValueKey('settings.theme.$id');
  static ValueKey<String> lockKey(String id) => ValueKey('space.lock.$id');
  static const packKey = ValueKey('space.pack');

  @override
  State<SpacePicker> createState() => _SpacePickerState();
}

class _SpacePickerState extends State<SpacePicker> {
  bool _open(PagebloomTheme t) => widget.unlocks?.isOpen(t) ?? true;

  Future<void> _tap(PagebloomTheme t) async {
    if (_open(t)) {
      await widget.onChoose(t);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final ok = await _unlock(t);
    if (ok && mounted) {
      await widget.onChoose(t);
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<bool> _unlock(PagebloomTheme t) async {
    final u = widget.unlocks!;
    final l = AppLocalizations.of(context);
    final pack = widget.pack;
    final price = pack == null ? null : await pack.price();
    if (!mounted) return false;
    if (!u.canOfferAd && price == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.msgI04)));
      return false;
    }
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => GssUnlockSheet(
        title: l.unlockTitle(spaceName(l, t)),
        body: l.spaceUnlockBody,
        watchLabel: l.unlockWatch,
        noAdMessage: l.msgI04,
        onWatch: () => u.watchToUnlock(t),
        altLabel: price == null ? null : l.spacePack(price),
        onAlt: price == null
            ? null
            : () async {
                final r = await pack!.buy();
                if (c.mounted && r == StorePurchaseResult.purchased) {
                  Navigator.of(c).pop(true);
                }
              },
        preview: Column(
          children: [
            ClipRRect(
              borderRadius: Brand.signature(16),
              child: SizedBox(
                height: 200,
                child: SpaceLayer(
                  theme: t,
                  preview: true,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            if (t == streakGiftSpace) ...[
              const SizedBox(height: 8),
              Text(l.spaceStreakHint),
            ],
          ],
        ),
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final shown = [
      for (final t in PagebloomTheme.values)
        if (widget.unlocks?.isListed(t) ?? true) t,
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.themePickerTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: .62,
              children: [
                for (final t in shown)
                  _SpaceTile(
                    key: SpacePicker.tileKey(t.id),
                    theme: t,
                    name: spaceName(l, t),
                    selected: widget.current == t,
                    locked: !_open(t),
                    onTap: () => _tap(t),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A Space preview: its live scene, a sample card and the name; a lock badge
/// when it still has to be opened.
class _SpaceTile extends StatelessWidget {
  const _SpaceTile({
    super.key,
    required this.theme,
    required this.name,
    required this.selected,
    required this.locked,
    required this.onTap,
  });
  final PagebloomTheme theme;
  final String name;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: locked ? l.spaceLocked(name) : name,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 3 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SpaceLayer(
              theme: theme,
              preview: true,
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: theme.surface.withValues(alpha: .92),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        name,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  if (locked)
                    Positioned(
                      key: SpacePicker.lockKey(theme.id),
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: theme.surface.withValues(alpha: .92),
                          shape: BoxShape.circle,
                        ),
                        child: IconTheme(
                          data: IconThemeData(color: theme.ink),
                          child: const GlyphIcon(GssGlyph.lock, size: 14),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
