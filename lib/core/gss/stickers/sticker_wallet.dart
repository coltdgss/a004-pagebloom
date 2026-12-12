// © 2026 G-SS CO.,LTD
// CR-017/CR-018: what the user owns, kept on the device (no server).
import 'dart:convert';

import '../ports.dart';
import 'sticker_catalog.dart';

class StickerWallet {
  StickerWallet(this._store, this.catalog);

  static const storeKey = 'stickers.wallet';

  /// Rewarded unlocks per day; protects the page from ad fatigue.
  static const rewardedPerDay = 3;

  final PrivacyStore _store;
  final StickerCatalog catalog;

  final Set<String> _packs = {};
  final Set<String> _stickers = {};
  final Set<String> _gifts = {};
  String? _pendingGiftFor;
  String _rewardDay = '';
  int _rewardCount = 0;

  Set<String> get ownedPacks => Set.unmodifiable(_packs);

  /// The pack bought most recently whose gift has not been chosen yet.
  String? get pendingGiftFor => _pendingGiftFor;

  Future<void> load() async {
    final raw = await _store.read(storeKey);
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    _packs.addAll([...(j['packs'] as List? ?? const [])].cast<String>());
    _stickers.addAll([...(j['stickers'] as List? ?? const [])].cast<String>());
    _gifts.addAll([...(j['gifts'] as List? ?? const [])].cast<String>());
    _pendingGiftFor = j['pendingGift'] as String?;
    _rewardDay = j['rewardDay'] as String? ?? '';
    _rewardCount = j['rewardCount'] as int? ?? 0;
  }

  Future<void> _save() => _store.write(
    storeKey,
    jsonEncode({
      'v': 1,
      'packs': _packs.toList()..sort(),
      'stickers': _stickers.toList()..sort(),
      'gifts': _gifts.toList()..sort(),
      'pendingGift': _pendingGiftFor,
      'rewardDay': _rewardDay,
      'rewardCount': _rewardCount,
    }),
  );

  bool owns(String stickerId) {
    final pack = catalog.packOf(stickerId);
    if (pack == null) return false;
    return _packs.contains(pack.id) ||
        pack.freeIds.contains(stickerId) ||
        _stickers.contains(stickerId);
  }

  bool ownsPack(String packId) =>
      _packs.contains(packId) || catalog.pack(packId).stickerIds.every(owns);

  bool get ownsAll => catalog.packs.every((p) => ownsPack(p.id));

  int get collected =>
      catalog.packs.fold(0, (n, p) => n + p.stickerIds.where(owns).length);

  static String _day(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';

  int rewardsLeft(DateTime now) =>
      _rewardDay == _day(now) ? rewardedPerDay - _rewardCount : rewardedPerDay;

  Future<void> grantReward(String stickerId, DateTime now) async {
    final d = _day(now);
    if (_rewardDay != d) {
      _rewardDay = d;
      _rewardCount = 0;
    }
    _rewardCount++;
    _stickers.add(stickerId);
    await _save();
  }

  /// A bought pack. [withGift] is false for the bundle and restores.
  Future<void> grantPack(String packId, {bool withGift = true}) async {
    _packs.add(packId);
    if (withGift && giftOptionsFor(packId).isNotEmpty) {
      _pendingGiftFor = packId;
    }
    await _save();
  }

  Future<void> grantAll() async {
    _packs.addAll(catalog.packs.map((p) => p.id));
    _pendingGiftFor = null;
    await _save();
  }

  /// Up to three gifts from packs the user does not own (CR-018).
  List<GiftOption> giftOptionsFor(String boughtPackId) => [
    for (final g in catalog.gifts)
      if (g.packId != boughtPackId &&
          !_gifts.contains(g.id) &&
          !g.stickerIds.every(owns))
        g,
  ].take(StickerCatalog.giftChoices).toList();

  Future<void> chooseGift(GiftOption gift) async {
    _gifts.add(gift.id);
    _stickers.addAll(gift.stickerIds);
    _pendingGiftFor = null;
    await _save();
  }
}
