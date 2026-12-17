// © 2026 G-SS CO.,LTD
/// Age bands (CODE-AGE: u13, 13_15, 16_17, 18p). A null band means "not known yet".
enum AgeBand {
  u13('u13'),
  age13to15('13_15'),
  age16to17('16_17'),
  adult('18p');

  const AgeBand(this.code);

  /// Stored code, as in CODE-AGE.
  final String code;

  bool get isMinor => this != AgeBand.adult;

  static AgeBand? fromCode(String? code) {
    for (final b in values) {
      if (b.code == code) return b;
    }
    return null;
  }

  /// Band for an age in whole years.
  static AgeBand fromAge(int age) {
    if (age < 13) return AgeBand.u13;
    if (age < 16) return AgeBand.age13to15;
    if (age < 18) return AgeBand.age16to17;
    return AgeBand.adult;
  }

  /// Band from a birth year only (neutral question, AC FN19-04).
  /// The birthday may not have passed yet this year, so the lower age is used:
  /// the user is never placed in an older band than they may be.
  static AgeBand fromBirthYear(int birthYear, {required DateTime now}) =>
      fromAge(now.year - birthYear - 1);

  /// Band from a store age range (Play age signals). Uses the lower bound.
  static AgeBand fromStoreRange({required int minAge}) => fromAge(minAge);

  /// Band value logged in gss_age_band (GIC: "13_17|18p"). u13 is never logged.
  String? get analyticsBand => switch (this) {
    AgeBand.u13 => null,
    AgeBand.age13to15 || AgeBand.age16to17 => '13_17',
    AgeBand.adult => '18p',
  };
}
