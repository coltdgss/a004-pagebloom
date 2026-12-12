// © 2026 G-SS CO.,LTD
import '../../core/gss/analytics.dart';
import '../../core/gss/rating.dart';
import '../../data/repos/entry_repository.dart';

/// SCR-21 trigger (EVT-SCR21-01): after a page was saved, report the counters to
/// the shared rating rules. A mood 1–2 page never leads to a request (AC FN22-02).
class ReviewTrigger {
  ReviewTrigger({
    required this.reader,
    required this.rating,
    required this.analytics,
  });

  final EntryReader reader;
  final RatingService rating;
  final GssAnalytics analytics;

  Future<RatingResult> afterSave(String entryId) async {
    final entry = await reader.byId(entryId);
    if (entry == null) return RatingResult.notEligible;
    final stats = await reader.liveStats();
    final result = await rating.afterSuccess(
      pages: stats.pages,
      days: stats.days,
      lowMood: entry.mood <= 2,
    );
    if (result == RatingResult.requested) {
      await analytics.logEvent('gss_feature_use', {'fn_id': 'A004-FN-22'});
    }
    return result;
  }

  /// A save failed (MSG-E-12): the next success does not ask.
  void saveFailed() => rating.noteError();
}
