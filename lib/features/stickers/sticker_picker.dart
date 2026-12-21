// © 2026 G-SS CO.,LTD
// A004-T-032: sticker picker, unlock sheet, gift choice and the single upgrade
// offer (CR-017, CR-018). Prices come from the store; no coins.
import 'package:material_ui/material_ui.dart';

import '../../core/gss/ports.dart';
import '../../core/gss/stickers/character_stickers.dart';
import '../../core/gss/stickers/sticker_catalog.dart';
import '../../core/gss/stickers/sticker_shop.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import '../../theme/glyphs.dart';
import '../styles/paper_stickers.dart';
import '../templates/word_stickers.dart';

final _art = {for (final s in characterStickers) s.id: s};

/// CR-010 word stickers: free for everyone, id `word.<name>`.
const wordPrefix = 'word.';
final _words = {for (final w in WordSticker.values) '$wordPrefix${w.id}': w};

/// Art for a placed or listed sticker id; unknown ids draw nothing.
Widget stickerArt(String id, {double size = 96}) {
  if (PaperSticker.fromStickerId(id) case final p?) {
    return PaperStickerView(p, size: size);
  }
  final w = _words[id];
  if (w != null) {
    return SizedBox.square(
      dimension: size,
      child: Center(child: WordStickerView(w, width: size)),
    );
  }
  final s = _art[id];
  return s == null
      ? SizedBox.square(dimension: size)
      : CharacterStickerView(s, size: size);
}

String packName(AppLocalizations l, String packId) => switch (packId) {
  'goofy_buds' => l.stickerPackGoofyBuds,
  'grumplings' => l.stickerPackGrumplings,
  _ => l.stickerTitle,
};

/// Screen reader name of a sticker (Android check 13/12: every tile used to
/// read only "Sticker").
String stickerName(AppLocalizations l, String id) =>
    switch (PaperSticker.fromStickerId(id)) {
      final p? => paperStickerName(l, p),
      null => _namedSticker(l, id),
    };

String _namedSticker(AppLocalizations l, String id) => switch (id) {
  'goofy.toast' => l.stickerCharGoofyToast,
  'goofy.mochi' => l.stickerCharGoofyMochi,
  'goofy.bean' => l.stickerCharGoofyBean,
  'goofy.cloud' => l.stickerCharGoofyCloud,
  'goofy.egg' => l.stickerCharGoofyEgg,
  'goofy.potato' => l.stickerCharGoofyPotato,
  'goofy.dumpling' => l.stickerCharGoofyDumpling,
  'goofy.frog' => l.stickerCharGoofyFrog,
  'goofy.milk' => l.stickerCharGoofyMilk,
  'goofy.drop' => l.stickerCharGoofyDrop,
  'goofy.sock' => l.stickerCharGoofySock,
  'goofy.sprout' => l.stickerCharGoofySprout,
  'grump.sheet' => l.stickerCharGrumpSheet,
  'grump.cyclops' => l.stickerCharGrumpCyclops,
  'grump.bat' => l.stickerCharGrumpBat,
  'grump.shroom' => l.stickerCharGrumpShroom,
  'grump.zombiecat' => l.stickerCharGrumpZombiecat,
  'grump.pumpkin' => l.stickerCharGrumpPumpkin,
  'grump.eyeball' => l.stickerCharGrumpEyeball,
  'grump.tooth' => l.stickerCharGrumpTooth,
  'grump.devil' => l.stickerCharGrumpDevil,
  'grump.bunny' => l.stickerCharGrumpBunny,
  'grump.slime' => l.stickerCharGrumpSlime,
  'grump.mummy' => l.stickerCharGrumpMummy,
  'word.oneul' => l.stickerWordOneul,
  'word.saranghae' => l.stickerWordSaranghae,
  'word.hwaiting' => l.stickerWordHwaiting,
  'word.daebak' => l.stickerWordDaebak,
  'word.haengbok' => l.stickerWordHaengbok,
  'word.choego' => l.stickerWordChoego,
  'word.kawaii' => l.stickerWordKawaii,
  'word.saikou' => l.stickerWordSaikou,
  'word.arigatou' => l.stickerWordArigatou,
  'word.yume' => l.stickerWordYume,
  'word.ganbatte' => l.stickerWordGanbatte,
  'word.sugoi' => l.stickerWordSugoi,
  _ => l.stickerItem,
};

/// Opens the picker; resolves to the chosen sticker id, or null.
Future<String?> showStickerPicker(BuildContext context, StickerShop shop) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => StickerPicker(shop: shop),
    );

class StickerPicker extends StatefulWidget {
  const StickerPicker({super.key, required this.shop});
  final StickerShop shop;

  static const progressKey = ValueKey('stickers.progress');
  static ValueKey<String> tileKey(String id) => ValueKey('stickers.tile.$id');
  static const watchKey = ValueKey('stickers.unlock.watch');
  static const buyKey = ValueKey('stickers.unlock.buy');
  static ValueKey<String> giftKey(String id) => ValueKey('stickers.gift.$id');
  static const upgradeBuyKey = ValueKey('stickers.upgrade.buy');
  static const upgradeLaterKey = ValueKey('stickers.upgrade.later');

  @override
  State<StickerPicker> createState() => _StickerPickerState();
}

class _StickerPickerState extends State<StickerPicker> {
  StickerShop get shop => widget.shop;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // A gift left unchosen (app closed during the flow) is offered again.
    final pending = shop.wallet.pendingGiftFor;
    if (pending != null && shop.gates().purchases) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _giftThenOffer(pending);
      });
    }
  }

  void _snack(String text) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _tap(String id) async {
    if (id.startsWith(wordPrefix) ||
        id.startsWith(paperPrefix) ||
        shop.wallet.owns(id)) {
      Navigator.of(context).pop(id);
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _unlock(id);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlock(String id) async {
    final l = AppLocalizations.of(context);
    final choices = await shop.choicesFor(id);
    if (!mounted) return;
    final pick = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: stickerArt(id, size: 112)),
              const SizedBox(height: 8),
              Text(
                l.stickerUnlockTitle,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (!choices.any)
                Text(l.stickerUnlockUnavailable, textAlign: TextAlign.center),
              if (choices.watch) ...[
                OutlinedButton(
                  key: StickerPicker.watchKey,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.of(ctx).pop('watch'),
                  child: Text(l.stickerUnlockWatch),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: Text(
                    l.stickerUnlockLeft(choices.rewardsLeft ?? 0),
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ),
              ],
              if (choices.packPrice != null)
                FilledButton(
                  key: StickerPicker.buyKey,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.of(ctx).pop('buy'),
                  child: Text(l.stickerUnlockBuy(choices.packPrice!)),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || pick == null) return;
    if (pick == 'watch') {
      final ok = await shop.watchToUnlock(id);
      if (!mounted) return;
      if (ok) {
        setState(() {});
        _snack(l.stickerUnlocked);
      }
      return;
    }
    final pack = shop.catalog.packOf(id)!;
    final r = await shop.buyPack(pack.id);
    if (!mounted) return;
    setState(() {});
    switch (r) {
      case StorePurchaseResult.purchased:
        await _giftThenOffer(pack.id);
      case StorePurchaseResult.pending:
        _snack(l.stickerPurchasePending);
      case StorePurchaseResult.failed:
        _snack(l.stickerPurchaseFailed);
      case StorePurchaseResult.cancelled:
        break;
    }
  }

  /// CR-018: choose one gift of up to three, then exactly one upgrade offer.
  Future<void> _giftThenOffer(String boughtPack) async {
    final l = AppLocalizations.of(context);
    final gifts = shop.wallet.giftOptionsFor(boughtPack);
    if (gifts.isEmpty) return;
    final gift = await showModalBottomSheet<GiftOption>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.stickerGiftTitle,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(l.stickerGiftBody, textAlign: TextAlign.center),
              ),
              for (final g in gifts)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Material(
                    color: Theme.of(ctx).colorScheme.surfaceContainerLow,
                    borderRadius: Brand.signature(16),
                    child: InkWell(
                      key: StickerPicker.giftKey(g.id),
                      borderRadius: Brand.signature(16),
                      onTap: () => Navigator.of(ctx).pop(g),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          children: [
                            for (final id in g.stickerIds.take(4))
                              stickerArt(id, size: 52),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(packName(l, g.packId)),
                                  Text(
                                    l.stickerGiftCount(g.stickerIds.length),
                                    style: Theme.of(ctx).textTheme.bodySmall,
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
            ],
          ),
        ),
      ),
    );
    if (!mounted || gift == null) return;
    await shop.wallet.chooseGift(gift);
    if (!mounted) return;
    setState(() {});
    final offer = await shop.upgradeOffer();
    if (!mounted || offer == null) return;
    final buy = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.stickerUpgradeTitle,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(l.stickerUpgradeBody, textAlign: TextAlign.center),
              ),
              FilledButton(
                key: StickerPicker.upgradeBuyKey,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l.stickerUpgradeBuy(offer.price)),
              ),
              TextButton(
                key: StickerPicker.upgradeLaterKey,
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l.stickerUpgradeNotNow),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || buy != true) return;
    final r = await shop.buyBundle();
    if (!mounted) return;
    setState(() {});
    if (r == StorePurchaseResult.pending) _snack(l.stickerPurchasePending);
    if (r == StorePurchaseResult.failed) _snack(l.stickerPurchaseFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final wallet = shop.wallet;
    final showLocked = shop.showLocked;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Text(l.stickerTitle, style: theme.textTheme.titleMedium),
            if (showLocked)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.stickerCollected(wallet.collected, shop.catalog.total),
                      key: StickerPicker.progressKey,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    // The text above already says "6 of 24 collected"; the
                    // bar is drawn only, so a screen reader does not add a
                    // percentage (Android check 13/12).
                    ExcludeSemantics(
                      child: LinearProgressIndicator(
                        value: wallet.collected / shop.catalog.total,
                      ),
                    ),
                  ],
                ),
              ),
            for (final p in shop.catalog.packs) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 6),
                child: Text(
                  packName(l, p.id),
                  style: theme.textTheme.labelLarge,
                ),
              ),
              // Even columns across the whole sheet width (Android check
              // 13/12: fixed 72 dp tiles left a gap on the right).
              LayoutBuilder(
                builder: (context, c) {
                  const gap = 8.0;
                  final cols = ((c.maxWidth + gap) / 80).floor().clamp(3, 8);
                  final side = (c.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final id in p.stickerIds)
                        if (wallet.owns(id) || showLocked)
                          _Tile(
                            key: StickerPicker.tileKey(id),
                            id: id,
                            side: side,
                            locked: !wallet.owns(id),
                            label: wallet.owns(id)
                                ? stickerName(l, id)
                                : l.stickerLockedName(stickerName(l, id)),
                            onTap: () => _tap(id),
                          ),
                    ],
                  );
                },
              ),
            ],
            // CR-035: free washi tape and paper bits, for every age band
            // (diary3d/dan-sticker-va-bang-washi).
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Text(l.stickerPaper, style: theme.textTheme.labelLarge),
            ),
            LayoutBuilder(
              builder: (context, c) {
                const gap = 8.0;
                final cols = ((c.maxWidth + gap) / 104).floor().clamp(3, 6);
                final side = (c.maxWidth - gap * (cols - 1)) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final p in PaperSticker.values)
                      _Tile(
                        key: StickerPicker.tileKey(p.stickerId),
                        id: p.stickerId,
                        side: side,
                        locked: false,
                        label: paperStickerName(l, p),
                        onTap: () => _tap(p.stickerId),
                      ),
                  ],
                );
              },
            ),
            // CR-010: free Korean and Japanese words, for every age band.
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Text(l.stickerWords, style: theme.textTheme.labelLarge),
            ),
            LayoutBuilder(
              builder: (context, c) {
                const gap = 8.0;
                final cols = ((c.maxWidth + gap) / 104).floor().clamp(3, 6);
                final side = (c.maxWidth - gap * (cols - 1)) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final id in _words.keys)
                      _Tile(
                        key: StickerPicker.tileKey(id),
                        id: id,
                        side: side,
                        locked: false,
                        label: stickerName(l, id),
                        onTap: () => _tap(id),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.id,
    required this.locked,
    required this.label,
    required this.onTap,
    this.side = 72,
  });
  final String id;
  final double side;
  final bool locked;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: Brand.signature(14),
        child: SizedBox.square(
          dimension: side,
          child: Stack(
            children: [
              Center(
                child: Opacity(
                  opacity: locked ? 0.45 : 1,
                  child: stickerArt(id, size: side * .88),
                ),
              ),
              if (locked)
                Positioned(
                  right: 2,
                  top: 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: IconTheme(
                        data: IconThemeData(color: theme.colorScheme.onSurface),
                        child: const GlyphIcon(GssGlyph.lock, size: 16),
                      ),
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
