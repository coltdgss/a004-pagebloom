// © 2026 G-SS CO.,LTD
import 'events.dart';
import 'ports.dart';
import 'privacy_policy.dart';

/// gss_* analytics (SVC-13). Only catalogue events, only code-like values, and nothing
/// at all while analytics is not allowed (u13 or age unknown, RULE-08, ADR-0003).
class GssAnalytics {
  GssAnalytics(this._port);

  final AnalyticsPort _port;
  bool _enabled = false;

  /// Code-like string: lower case, digits, '_', '-', '.', at most 40 chars.
  /// Free text cannot pass, so diary content never reaches analytics (RULE-07).
  static final RegExp _code = RegExp(
    r'^[a-z0-9_.\-]{1,40}$',
    caseSensitive: false,
  );

  bool get enabled => _enabled;

  Future<void> apply(PrivacyDecision decision) async {
    _enabled = decision.analyticsAllowed;
    await _port.setCollectionEnabled(_enabled);
    if (_enabled) {
      for (final e in _props.entries) {
        await _port.setUserProperty(e.key, e.value);
      }
    }
  }

  final Map<String, String?> _props = {};

  /// Sets a catalogue user property (code-like value). Kept while analytics
  /// is off and sent once it is allowed, so the cohort is on every event.
  Future<void> setUserProperty(String name, String? value) async {
    if (!gssUserProperties.contains(name)) {
      throw ArgumentError.value(name, 'name', 'not a GIC user property');
    }
    if (value != null && !_code.hasMatch(value)) {
      throw ArgumentError.value(value, 'value', 'must be a short code');
    }
    _props[name] = value;
    if (_enabled) await _port.setUserProperty(name, value);
  }

  /// Logs a catalogue event. Returns false when the event was dropped.
  Future<bool> logEvent(
    String name, [
    Map<String, Object> params = const {},
  ]) async {
    if (!_enabled) return false;
    final spec = gssEventCatalogue[name];
    if (spec == null) {
      throw ArgumentError.value(name, 'name', 'not in the GIC event catalogue');
    }
    for (final e in params.entries) {
      final type = spec[e.key];
      final v = e.value;
      final ok = switch (type) {
        'int' => v is int,
        'bool' => v is bool,
        'str' => v is String && _code.hasMatch(v),
        _ => false,
      };
      if (!ok) {
        throw ArgumentError.value(
          e.key,
          'params',
          'not allowed for $name (type ${type ?? 'unknown'})',
        );
      }
    }
    await _port.logEvent(name, params);
    return true;
  }
}
