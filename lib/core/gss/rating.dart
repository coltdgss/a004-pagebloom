// © 2026 G-SS CO.,LTD
import 'analytics.dart';
import 'ports.dart';

/// IF-REVIEW: the store's in-app review sheet (STD-SCR-09@1, drawn by the system).
abstract interface class ReviewPort {
  Future<bool> isAvailable();
  Future<void> requestReview();
}

/// Is there a network right now? Answered from the system, no traffic is sent.
abstract interface class NetworkPort {
  Future<bool> isOnline();
}

/// Why a rating request did or did not happen (the gss_rating_prompt result).
enum RatingResult {
  requested,

  /// Too few pages or days yet; nothing is logged.
  notEligible,

  /// Last action was an error, an ad, or a low-mood page (AC FN22-02).
  suppressed,

  /// Shown in the last [RatingService.cooldown].
  cooldown,

  /// No network: retried at the next eligible save (AC FN22-03).
  offline,

  /// The store cannot show the sheet on this device.
  unavailable,
}

/// STD-SCR-09@1 rating prompt rules (FN-22, CR-001). The app reports its own
/// counters; this class decides and asks the store. The store may still choose not
/// to draw the sheet, so "requested" is the most the app can know.
class RatingService {
  RatingService({
    required this.store,
    required this.review,
    required this.network,
    required this.analytics,
    DateTime Function()? clock,
    this.minPages = 5,
    this.minDays = 3,
    this.cooldown = const Duration(days: 60),
  }) : _clock = clock ?? DateTime.now;

  static const lastRequestKey = 'gss.rating.last_request';

  final PrivacyStore store;
  final ReviewPort review;
  final NetworkPort network;
  final GssAnalytics analytics;
  final int minPages;
  final int minDays;
  final Duration cooldown;
  final DateTime Function() _clock;

  bool _blocked = false;

  /// The last action was an error or an ad: the next success does not ask.
  void noteError() => _blocked = true;
  void noteAd() => _blocked = true;

  /// After a save completed. [lowMood] is true for a mood 1–2 page.
  Future<RatingResult> afterSuccess({
    required int pages,
    required int days,
    required bool lowMood,
  }) async {
    final blocked = _blocked || lowMood;
    _blocked = false;
    if (pages < minPages || days < minDays) return RatingResult.notEligible;
    if (blocked) return RatingResult.suppressed;
    final last = DateTime.tryParse(await store.read(lastRequestKey) ?? '');
    if (last != null && _clock().difference(last) < cooldown) {
      return RatingResult.cooldown;
    }
    final RatingResult result;
    if (!await network.isOnline()) {
      result = RatingResult.offline; // nothing stored, so the next save retries
    } else if (!await review.isAvailable()) {
      result = RatingResult.unavailable;
    } else {
      await review.requestReview();
      await store.write(lastRequestKey, _clock().toIso8601String());
      result = RatingResult.requested;
    }
    await analytics.logEvent('gss_rating_prompt', {'result': result.name});
    return result;
  }
}
