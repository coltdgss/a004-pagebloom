// © 2026 G-SS CO.,LTD
// CR-017/CR-018: shared sticker catalog. The art is drawn once here and reused
// by every GSS app; each app sells the packs under its own product IDs.
import 'character_stickers.dart';

enum PackTier { standard, animated }

class StickerPackInfo {
  const StickerPackInfo({
    required this.id,
    required this.tier,
    required this.stickerIds,
    required this.freeCount,
  });

  /// Stable id, also the product id suffix (`<app prefix>.stk_<id>`).
  final String id;
  final PackTier tier;
  final List<String> stickerIds;

  /// The first [freeCount] stickers of the pack are free for everyone.
  final int freeCount;

  Iterable<String> get freeIds => stickerIds.take(freeCount);
}

/// A gift a buyer may choose after buying a pack (CR-018): part of a pack the
/// buyer does not own yet. Never random.
class GiftOption {
  const GiftOption({
    required this.id,
    required this.packId,
    required this.stickerIds,
  });
  final String id;
  final String packId;
  final List<String> stickerIds;
}

class StickerCatalog {
  StickerCatalog({
    required this.packs,
    required this.gifts,
    this.bundleId = 'all_packs',
  });

  /// The packs drawn so far. Grows to 60-96 stickers (CR-018).
  factory StickerCatalog.standard() {
    List<String> ids(StickerPack p) => [
      for (final s in characterStickers)
        if (s.pack == p) s.id,
    ];
    final goofy = ids(StickerPack.goofyBuds);
    final grump = ids(StickerPack.grumplings);
    return StickerCatalog(
      packs: [
        StickerPackInfo(
          id: 'goofy_buds',
          tier: PackTier.standard,
          stickerIds: goofy,
          freeCount: 3,
        ),
        StickerPackInfo(
          id: 'grumplings',
          tier: PackTier.standard,
          stickerIds: grump,
          freeCount: 3,
        ),
      ],
      gifts: [
        GiftOption(
          id: 'goofy_buds_a',
          packId: 'goofy_buds',
          stickerIds: goofy.sublist(3, 7),
        ),
        GiftOption(
          id: 'goofy_buds_b',
          packId: 'goofy_buds',
          stickerIds: goofy.sublist(7, 11),
        ),
        GiftOption(
          id: 'grumplings_a',
          packId: 'grumplings',
          stickerIds: grump.sublist(3, 7),
        ),
        GiftOption(
          id: 'grumplings_b',
          packId: 'grumplings',
          stickerIds: grump.sublist(7, 11),
        ),
      ],
    );
  }

  final List<StickerPackInfo> packs;
  final List<GiftOption> gifts;

  /// "All packs" bundle: every pack in [packs].
  final String bundleId;

  /// The most gift choices shown after one purchase (CR-018: one of three).
  static const giftChoices = 3;

  int get total => packs.fold(0, (n, p) => n + p.stickerIds.length);

  StickerPackInfo pack(String id) => packs.firstWhere((p) => p.id == id);

  StickerPackInfo? packOf(String stickerId) {
    for (final p in packs) {
      if (p.stickerIds.contains(stickerId)) return p;
    }
    return null;
  }
}
