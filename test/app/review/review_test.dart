// © 2026 G-SS CO.,LTD
// A004-T-027: STD-SCR-09 rating rules (RatingService) and the SCR-21 trigger.
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/core/gss/rating.dart';

import 'review_fakes.dart';

void main() {
  test('needs 5 pages on 3 days', () async {
    final h = ReviewHarness();
    addTearDown(h.db.close);
    await h.allowAnalytics();
    final id = await h.seed(pages: 4, days: 3);
    expect(await h.trigger.afterSave(id), RatingResult.notEligible);
    final id2 = await h.seed(pages: 1, days: 1);
    expect(await h.trigger.afterSave(id2), RatingResult.requested);
    expect(h.review.requests, 1);
    expect(h.port.events, contains('gss_rating_prompt'));
    expect(h.port.events, contains('gss_feature_use'));
  });

  test('5 pages on 2 days is not enough', () async {
    final h = ReviewHarness();
    addTearDown(h.db.close);
    final id = await h.seed(pages: 5, days: 2);
    expect(await h.trigger.afterSave(id), RatingResult.notEligible);
    expect(h.review.requests, 0);
  });

  test('at most once in 60 days', () async {
    final h = ReviewHarness();
    addTearDown(h.db.close);
    await h.seed(pages: 5, days: 3);
    expect(
      await h.trigger.afterSave(await h.savePage()),
      RatingResult.requested,
    );
    h.now = h.now.add(const Duration(days: 59));
    expect(
      await h.trigger.afterSave(await h.savePage()),
      RatingResult.cooldown,
    );
    h.now = h.now.add(const Duration(days: 1));
    expect(
      await h.trigger.afterSave(await h.savePage()),
      RatingResult.requested,
    );
    expect(h.review.requests, 2);
  });

  test('store cannot show the sheet: nothing stored, retried later', () async {
    final h = ReviewHarness();
    addTearDown(h.db.close);
    h.review.available = false;
    await h.seed(pages: 5, days: 3);
    expect(
      await h.trigger.afterSave(await h.savePage()),
      RatingResult.unavailable,
    );
    expect(h.store.data[RatingService.lastRequestKey], isNull);
  });

  test('a suppressed save clears the block for the next one', () async {
    final h = ReviewHarness();
    addTearDown(h.db.close);
    await h.seed(pages: 5, days: 3);
    h.rating.noteAd();
    expect(
      await h.trigger.afterSave(await h.savePage()),
      RatingResult.suppressed,
    );
    expect(
      await h.trigger.afterSave(await h.savePage()),
      RatingResult.requested,
    );
  });
}
