// © 2026 G-SS CO.,LTD
/// Consent state as the app knows it (IF-UMP). Built by a ConsentPort adapter.
class ConsentSnapshot {
  const ConsentSnapshot({
    required this.known,
    required this.canRequestAds,
    required this.personalisedAllowed,
    this.privacyOptionsRequired = false,
  });

  /// Not asked yet, or the consent service could not be reached and nothing is stored.
  static const unknown = ConsentSnapshot(
    known: false,
    canRequestAds: false,
    personalisedAllowed: false,
  );

  /// UMP has answered (or a stored answer exists).
  final bool known;

  /// UMP canRequestAds(). False blocks every ad request.
  final bool canRequestAds;

  /// The user agreed to personalised ads (or no consent is required in their region).
  final bool personalisedAllowed;

  /// A Privacy options entry point must be shown (AC FN19-03).
  final bool privacyOptionsRequired;
}

/// The Privacy options form could not be shown (offline or consent service error).
/// The app shows its own "offline" message (SCR-13 state, MSG-E-15).
class PrivacyOptionsUnavailable implements Exception {
  const PrivacyOptionsUnavailable();
}
