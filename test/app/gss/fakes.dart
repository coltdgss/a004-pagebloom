// © 2026 G-SS CO.,LTD
import 'package:pagebloom/core/gss/consent.dart';
import 'package:pagebloom/core/gss/ports.dart';

class FakeStore implements PrivacyStore {
  final Map<String, String> data = {};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

class FakeAgeSignal implements AgeSignalPort {
  FakeAgeSignal([this.value]);
  int? value;
  @override
  Future<int?> minAge() async => value;
}

class FakeConsent implements ConsentPort {
  FakeConsent(this.snapshot);
  ConsentSnapshot snapshot;
  final List<String> calls = [];
  bool? lastUnderAge;
  @override
  Future<ConsentSnapshot> gatherConsent({
    required bool underAgeOfConsent,
  }) async {
    calls.add('gather');
    lastUnderAge = underAgeOfConsent;
    return snapshot;
  }

  @override
  Future<ConsentSnapshot> showPrivacyOptions() async {
    calls.add('options');
    return snapshot;
  }

  @override
  Future<ConsentSnapshot> current() async => snapshot;
}

class FakeAds implements AdsSdkPort {
  FakeAds(this.log);
  final List<String> log;
  AdRequestSettings? settings;
  @override
  bool initialised = false;
  @override
  Future<void> start(AdRequestSettings s) async {
    log.add('ads.start');
    settings = s;
    initialised = true;
  }

  @override
  Future<void> update(AdRequestSettings s) async {
    log.add('ads.update');
    settings = s;
  }
}

class FakeAnalytics implements AnalyticsPort {
  bool enabled = false;
  final List<String> events = [];
  @override
  Future<void> setCollectionEnabled(bool e) async => enabled = e;
  @override
  Future<void> logEvent(String name, Map<String, Object> params) async =>
      events.add(name);
  final Map<String, String?> userProperties = {};
  @override
  Future<void> setUserProperty(String name, String? value) async =>
      userProperties[name] = value;
}

const consentOk = ConsentSnapshot(
  known: true,
  canRequestAds: true,
  personalisedAllowed: true,
);
const consentNoPersonal = ConsentSnapshot(
  known: true,
  canRequestAds: true,
  personalisedAllowed: false,
);
const consentBlocked = ConsentSnapshot(
  known: true,
  canRequestAds: false,
  personalisedAllowed: false,
);
