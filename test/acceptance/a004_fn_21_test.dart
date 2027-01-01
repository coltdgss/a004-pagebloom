// © 2026 G-SS CO.,LTD
// A004-FN-21: ad-free holdout cohort, 5% of new installs (A004-T-026, BR-05).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pagebloom/core/gss/ads/ad_service.dart';
import 'package:pagebloom/core/gss/age.dart';
import 'package:pagebloom/core/gss/analytics.dart';
import 'package:pagebloom/core/gss/experiments/holdout.dart';
import 'package:pagebloom/core/gss/ports.dart';
import 'package:pagebloom/core/gss/privacy_policy.dart';
import 'package:pagebloom/features/ads/ad_placements.dart';

import '../app/ads/ad_fakes.dart';
import '../app/gss/fakes.dart';
import '../app/stats/stats_fakes.dart';

class FixedRandom implements Random {
  FixedRandom(this.value);
  final double value;
  @override
  double nextDouble() => value;
  @override
  int nextInt(int max) => 0;
  @override
  bool nextBool() => false;
}

class FakeRemote implements RemoteConfigPort {
  FakeRemote([this.share]);
  final double? share;
  @override
  Future<double?> number(String key) async => share;
}

void main() {
  group(
    'A004-FN-21 Ad-free holdout cohort (5% of new installs) to measure BR-05',
    () {
      testWidgets('A004-AC-FN21-01', (tester) async {
        // Given: New install assigned to the ad-free holdout cohort
        // When:  User uses the app for 7 days
        // Then:  No ad is requested; cohort flag (not user content) is
        //        attached to gss_* events so D1 can be compared
        final h = StatsHarness();
        addTearDown(h.db.close);
        final store = FakeStore();
        final port = FakeAnalytics();
        final analytics = GssAnalytics(port);
        HoldoutCohort cohort() => HoldoutCohort(
          store: store,
          remote: FakeRemote(), // offline: built-in 5%
          analytics: analytics,
          random: FixedRandom(0.03), // draws under 5%: holdout
        );
        var c = cohort();
        await tester.runAsync(c.load);
        expect(c.inHoldout, isTrue);
        expect(store.data[HoldoutCohort.key], 'holdout');

        for (var i = 0; i < 6; i++) {
          await h.addPage(daysAgo: i);
        }
        final w = AdWorld(h.settings);
        final ads = AdService(
          settings: () => adultAds,
          loader: w.loader,
          units: testUnits,
          adFree: () => c.inHoldout,
        );
        final placements = AdPlacements(ads, w.pacing);
        for (var day = 0; day < 7; day++) {
          // Each day is a new app start: the cohort never changes.
          c = HoldoutCohort(
            store: store,
            remote: FakeRemote(1.0), // even a new share leaves it alone
            analytics: analytics,
            random: FixedRandom(0.99),
          );
          await tester.runAsync(c.load);
          expect(c.inHoldout, isTrue, reason: 'day $day');
          await h.pumpStats(tester, adSlot: placements.stats);
          expect(await placements.afterShare(5), isFalse);
          expect(
            await ads.rewarded(AdPlacements.framePackUnit).isReady('x'),
            isFalse,
          );
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        }
        expect(w.loader.requests, isEmpty);

        // The flag goes to analytics as a user property once analytics is
        // allowed, so every gss_* event carries it; it is a code, not text.
        expect(port.userProperties, isEmpty);
        await analytics.apply(
          PrivacyDecision.from(
            const PrivacyInputs(band: AgeBand.adult, consent: consentOk),
          ),
        );
        expect(port.userProperties[HoldoutCohort.property], 'holdout');
        await analytics.logEvent('gss_feature_use', {'fn_id': 'A004-FN-01'});
        expect(port.events, contains('gss_feature_use'));

        // The share is 5% of new installs: a draw at 0.06 joins the ads side.
        final other = HoldoutCohort(
          store: FakeStore(),
          remote: FakeRemote(),
          analytics: GssAnalytics(FakeAnalytics()),
          random: FixedRandom(0.06),
        );
        await tester.runAsync(other.load);
        expect(other.inHoldout, isFalse);
      });
    },
  );
}
