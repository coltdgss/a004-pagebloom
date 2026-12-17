// © 2026 G-SS CO.,LTD
import 'package:pagebloom/core/gss/rating.dart';
import 'package:pagebloom/data/repos/entry_repository.dart';
import 'package:pagebloom/features/review/review_trigger.dart';

import '../editor/editor_fakes.dart';
import '../gss/fakes.dart';
import '../today/today_fakes.dart';

class FakeReview implements ReviewPort {
  bool available = true;
  int requests = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<void> requestReview() async => requests++;
}

class FakeNetwork implements NetworkPort {
  bool online = true;
  @override
  Future<bool> isOnline() async => online;
}

/// Pages in the DB + the trigger wired like the app (analytics allowed).
class ReviewHarness extends EditorHarness {
  DateTime now = testNow;
  final review = FakeReview();
  final network = FakeNetwork();
  final store = FakeStore();
  late final rating = RatingService(
    store: store,
    review: review,
    network: network,
    analytics: allowed,
    clock: () => now,
  );
  late final trigger = ReviewTrigger(
    reader: reader,
    rating: rating,
    analytics: allowed,
  );

  /// [pages] pages spread over [days] days; returns the last id.
  Future<String> seed({
    required int pages,
    required int days,
    int lastMood = 4,
  }) async {
    late String id;
    for (var i = 0; i < pages; i++) {
      id = await addPage(
        daysAgo: i % days,
        mood: i == pages - 1 ? lastMood : 4,
      );
    }
    return id;
  }

  /// Saves one more page today, like the editor does.
  Future<String> savePage({int mood = 4}) => EntryWriter(
    db,
    clock: () => now,
  ).create(EntryDraft(mode: 'personal', mood: mood, localDate: '2026-12-12'));
}
