# ADR-0003: Users under 13 get no ads, free frame packs and no purchases

- Date: 2026-12-12
- Status: Accepted (J4, A004-DEC-09, CR-005, proposal P-022).
- Context: Pagebloom targets ages 16–25 and accepts 13–17. It does not aim at children, but under-13 users may still arrive. The earlier rule RULE-11 sent child-directed ad requests to under-13 users. That keeps ad SDK traffic for children and adds review risk (Play Families policy, COPPA). It also requires a second, child-directed ad configuration. The age band comes from the Play age signal or a neutral birth-year question (SCR-02, CODE-AGE: u13, 13_15, 16_17, 18p).
- Decision:
  1. Age band u13: the app makes no ad request at all. AdMob is not initialised for this band.
  2. Every frame pack is free for u13, so no rewarded ad is offered (SCR-07, SCR-16, AD-04).
  3. Purchase entry points are hidden for u13 (CR-004: Remove ads row, SCR-15 unreachable).
  4. Analytics stays off for u13 (RULE-08, GIC-6). Crash reports carry no identifiers.
  5. Bands 13_15 and 16_17 keep non-personalised ads (RULE-08).
- Options considered:
  - Child-directed ads for u13 (the old RULE-11). Rejected: it keeps ads and SDK traffic aimed at children, for a very small revenue share.
  - Block the app for u13. Rejected: it pushes children to lie about their age, and the design does not need it.
- Consequences:
  - There is no ad revenue from u13 users. This is expected to be negligible because the app is marketed to 16–25.
  - The ad SDK stays out of children's sessions. This makes Data safety answers and policy review simpler.
  - One more branch in the ad and purchase code, covered by AC FN13-03, AC-AD04-01 and AC FN12-04.
- Legal status: this is a design decision, not a legal conclusion. LEG-002 stays NEEDS-CONFIRMATION until the GSS legal master document or a lawyer confirms it.
