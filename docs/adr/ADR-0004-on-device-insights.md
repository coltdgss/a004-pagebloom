# ADR-0004: On-device insights without AI; assistant hooks deferred

- Status: accepted (A004-DEC-13, 2026-12-12)
- Context: The Owner wants Pagebloom to understand its users better and to work with Siri and Google. Pagebloom is local-first (ADR-0001) and diary content is sensitive (RULE-07). Some users are 13-17.
- Options:
  1. A language model reads the diary: rejected. It needs a server or a large on-device model, it reads private text, and it risks medical-sounding claims.
  2. Rule-based statistics on metadata (dates, moods, mode, media kinds, tag ids): chosen. Cheap, explainable, offline, testable.
  3. Assistant integration now: Gemini AppFunctions is experimental (Android 16+, private preview with trusted testers, May 2026). Siri needs the iOS release. Deferred.
- Decision: InsightsService (SVC-14) computes insight candidates on device under RULE-13 and RULE-14. Every card explains itself and can be turned off. Android app shortcuts (static, deep links) give one-tap actions now. Assistants may only open the app or start a new page; they never read entries.
- Revisit when: AppFunctions opens to all apps, the iOS release starts (App Intents, Journaling Suggestions), or release 2 adds Health Connect (opt-in, Play health permission review).
