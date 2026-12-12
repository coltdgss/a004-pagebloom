// © 2026 G-SS CO.,LTD
// A004-T-002 unit tests: lib/core/gss (SVC-12, SVC-13, RULE-08, RULE-11, ADR-0003).
import 'package:flutter_test/flutter_test.dart';
import 'package:pagebloom/core/gss/age.dart';
import 'package:pagebloom/core/gss/analytics.dart';
import 'package:pagebloom/core/gss/consent.dart';
import 'package:pagebloom/core/gss/privacy_policy.dart';
import 'package:pagebloom/core/gss/privacy_service.dart';

import 'fakes.dart';

PrivacyDecision decide(AgeBand? band, ConsentSnapshot c, {bool dns = false}) =>
    PrivacyDecision.from(PrivacyInputs(band: band, consent: c, doNotSell: dns));

void main() {
  group('AgeBand', () {
    test('bands follow CODE-AGE', () {
      expect(AgeBand.fromAge(12), AgeBand.u13);
      expect(AgeBand.fromAge(13), AgeBand.age13to15);
      expect(AgeBand.fromAge(16), AgeBand.age16to17);
      expect(AgeBand.fromAge(18), AgeBand.adult);
    });
    test('birth year uses the lower possible age', () {
      final now = DateTime(2026, 12, 12);
      expect(AgeBand.fromBirthYear(2013, now: now), AgeBand.u13);
      expect(AgeBand.fromBirthYear(2008, now: now), AgeBand.age16to17);
      expect(AgeBand.fromBirthYear(2007, now: now), AgeBand.adult);
    });
    test('analytics band never logs u13', () {
      expect(AgeBand.u13.analyticsBand, isNull);
      expect(AgeBand.age13to15.analyticsBand, '13_17');
      expect(AgeBand.adult.analyticsBand, '18p');
    });
  });

  group('PrivacyDecision', () {
    test(
      'u13: no ads SDK, no analytics, purchases hidden, no rewarded (ADR-0003)',
      () {
        final d = decide(AgeBand.u13, consentOk);
        expect(d.adsSdkAllowed, isFalse);
        expect(d.analyticsAllowed, isFalse);
        expect(d.purchasesVisible, isFalse);
        expect(d.rewardedOffered, isFalse);
      },
    );
    test('age unknown: nothing starts', () {
      final d = decide(null, consentOk);
      expect(d.adsSdkAllowed, isFalse);
      expect(d.analyticsAllowed, isFalse);
      expect(d.maxAdContentRating, AdContentRating.pg);
    });
    test('canRequestAds false or consent unknown blocks ads', () {
      expect(decide(AgeBand.adult, consentBlocked).adsSdkAllowed, isFalse);
      expect(
        decide(AgeBand.adult, ConsentSnapshot.unknown).adsSdkAllowed,
        isFalse,
      );
    });
    test('adult with consent: personalised; without, or Do not sell: non-personalised', () {
      expect(decide(AgeBand.adult, consentOk).personalisedAds, isTrue);
      expect(decide(AgeBand.adult, consentNoPersonal).personalisedAds, isFalse);
      expect(
        decide(AgeBand.adult, consentOk, dns: true).personalisedAds,
        isFalse,
      );
      expect(
        decide(AgeBand.adult, consentOk).maxAdContentRating,
        AdContentRating.t,
      );
    });
  });

  group('PrivacyService', () {
    late List<String> log;
    late FakeStore store;
    late FakeConsent consent;
    late FakeAds ads;
    late FakeAnalytics analytics;

    PrivacyService make({int? signal}) => PrivacyService(
      store: store,
      ageSignal: FakeAgeSignal(signal),
      consent: consent,
      ads: ads,
      analytics: GssAnalytics(analytics),
      clock: () => DateTime(2026, 12, 12),
    );

    setUp(() {
      log = [];
      store = FakeStore();
      consent = FakeConsent(consentOk);
      ads = FakeAds(log);
      analytics = FakeAnalytics();
    });

    test('no signal: asks the birth year and starts nothing', () async {
      final s = make();
      expect(await s.start(), isTrue);
      expect(consent.calls, isEmpty);
      expect(ads.initialised, isFalse);
      expect(analytics.enabled, isFalse);
    });

    test(
      'consent is gathered before the ads SDK starts (AC FN19-01 order)',
      () async {
        final order = <String>[];
        consent = _OrderedConsent(consentOk, order);
        ads = FakeAds(order);
        await make(signal: 18).start();
        expect(order, ['gather', 'ads.start']);
      },
    );

    test('u13 birth year: no consent form, no ads SDK, no analytics', () async {
      final s = make();
      await s.start();
      await s.setBirthYear(2015);
      expect(s.band, AgeBand.u13);
      expect(consent.calls, isEmpty);
      expect(ads.initialised, isFalse);
      expect(analytics.events, isEmpty);
      expect(store.data[PrivacyService.ageBandKey], 'u13');
    });

    test('stored band is reused on next start', () async {
      store.data[PrivacyService.ageBandKey] = '18p';
      final s = make();
      expect(await s.start(), isFalse);
      expect(s.band, AgeBand.adult);
      expect(ads.initialised, isTrue);
      expect(
        analytics.events,
        containsAll(['gss_age_band', 'gss_consent_result']),
      );
    });

    test('Do not sell switches requests to non-personalised', () async {
      store.data[PrivacyService.ageBandKey] = '18p';
      final s = make();
      await s.start();
      expect(ads.settings!.nonPersonalised, isFalse);
      await s.setDoNotSell(true);
      expect(ads.settings!.nonPersonalised, isTrue);
    });
  });

  group('GssAnalytics', () {
    late FakeAnalytics port;
    late GssAnalytics a;
    setUp(() async {
      port = FakeAnalytics();
      a = GssAnalytics(port);
      await a.apply(decide(AgeBand.adult, consentOk));
    });
    test('drops everything when not allowed', () async {
      await a.apply(decide(AgeBand.u13, consentOk));
      expect(
        await a.logEvent('gss_core_action', {'action': 'entry_saved'}),
        isFalse,
      );
      expect(port.events, isEmpty);
    });
    test('rejects names outside the catalogue', () {
      expect(() => a.logEvent('entry_text'), throwsArgumentError);
    });
    test('rejects free text in params (RULE-07)', () {
      expect(
        () => a.logEvent('gss_core_action', {'action': 'I felt sad today'}),
        throwsArgumentError,
      );
    });
    test('accepts code values', () async {
      expect(
        await a.logEvent('gss_core_action', {'action': 'entry_saved'}),
        isTrue,
      );
    });
  });
}

class _OrderedConsent extends FakeConsent {
  _OrderedConsent(super.snapshot, this.order);
  final List<String> order;
  @override
  Future<ConsentSnapshot> gatherConsent({
    required bool underAgeOfConsent,
  }) async {
    order.add('gather');
    return snapshot;
  }
}
