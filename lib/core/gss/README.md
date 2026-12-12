# lib/core/gss: shared GSS core (source for the future `gss_core` package)

Owner agreed on 2026-12-12 (via G-001) that `gss_core` is extracted from this folder once the
age, consent, ads and analytics tasks are done. Rules for this folder:

- No import from the rest of Pagebloom (`package:pagebloom/...` outside `lib/core/gss/`), no
  Pagebloom screens, tables or copy. Apps pass data in through the ports in `ports.dart`.
- Event names come only from the GIC catalogue (`events.yaml`, master in coltdgss/gss-core).
- Pure policy (`age.dart`, `privacy_policy.dart`) has no SDK import, so it is unit-testable.
  SDK bindings live in `adapters/`.

Spec links (Pagebloom): SVC-10, SVC-12, SVC-13, IF-UMP, IF-AGE, IF-ADMOB, IF-ANALYTICS,
IF-CRASH, RULE-08, RULE-11, ADR-0003.
