// © 2026 G-SS CO.,LTD
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:in_app_review/in_app_review.dart';

import '../rating.dart';

/// IF-REVIEW via Google Play In-App Review.
class InAppReviewAdapter implements ReviewPort {
  InAppReviewAdapter([InAppReview? review])
    : _review = review ?? InAppReview.instance;
  final InAppReview _review;

  @override
  Future<bool> isAvailable() => _review.isAvailable();

  @override
  Future<void> requestReview() => _review.requestReview();
}

/// Network state from the system (no request is sent).
class ConnectivityNetwork implements NetworkPort {
  ConnectivityNetwork([Connectivity? c]) : _c = c ?? Connectivity();
  final Connectivity _c;

  @override
  Future<bool> isOnline() async {
    final r = await _c.checkConnectivity();
    return r.any((x) => x != ConnectivityResult.none);
  }
}
