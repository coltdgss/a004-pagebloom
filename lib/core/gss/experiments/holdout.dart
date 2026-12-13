// © 2026 G-SS CO.,LTD
// FN-21 for every GSS app: a small ad-free holdout cohort of new installs, to
// measure what ads cost in retention (BR-05). The draw happens once per
// install and never changes; the cohort is a user property, never content.
import 'dart:math';

import '../analytics.dart';
import '../ports.dart';

class HoldoutCohort {
  HoldoutCohort({
    required this.store,
    required this.remote,
    required this.analytics,
    this.defaultShare = 0.05,
    Random? random,
  }) : _random = random ?? Random.secure();

  final PrivacyStore store;
  final RemoteConfigPort remote;
  final GssAnalytics analytics;

  /// Share of new installs held out when Remote Config has no value.
  final double defaultShare;
  final Random _random;

  static const key = 'gss.ad_cohort';
  static const remoteKey = 'ad_holdout_share';
  static const property = 'gss_ad_cohort';
  static const holdout = 'holdout';
  static const ads = 'ads';

  String? _cohort;

  /// True for the holdout cohort: no ad is ever requested.
  bool get inHoldout => _cohort == holdout;

  Future<void> load() async {
    var c = await store.read(key);
    if (c != holdout && c != ads) {
      final share = ((await _share()) ?? defaultShare).clamp(0.0, 1.0);
      c = _random.nextDouble() < share ? holdout : ads;
      await store.write(key, c);
    }
    _cohort = c;
    await analytics.setUserProperty(property, c);
  }

  Future<double?> _share() async {
    try {
      return await remote.number(remoteKey);
    } on Object {
      return null; // offline: built-in default
    }
  }
}
