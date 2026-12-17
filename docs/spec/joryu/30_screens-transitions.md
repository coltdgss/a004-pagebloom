# 30 · Screens and transitions

- Input documents: P2 system requirements (J2 approved, A004-DEC-06), `_db/registry.yaml`
- Revision: v1.1 2026-12-11 P3 draft after independent review (PROVISIONAL until J3)
- IDs omit the `A004-` prefix inside this app's documents; registry, ADRs, tasks and commits use full IDs.

Tabs: Today / History (List | Calendar) / Stats / Settings. 22 screens; standard screens are inherited from GSS library v1 (`uses`).

| SCR | Name | FN | Standard | Kind | Ad slots |
|---|---|---|---|---|---|
| SCR-01 | Lock | FN-10 | — | full-screen gate | none |
| SCR-02 | Age check | FN-19 | STD-SCR-02@1 | — | none |
| SCR-03 | Privacy consent | FN-19 | STD-SCR-01@1 | — | none |
| SCR-04 | Welcome: mode and profile | FN-19, FN-08 | STD-SCR-03@1 | deviation: 2 cards (mode, name+avatar), skippable | none |
| SCR-05 | Today | FN-09, FN-01, FN-11 | — | tab 1 (home) | none |
| SCR-06 | Editor | FN-01, FN-02, FN-03, FN-04, FN-05, FN-06 | — | full screen | none |
| SCR-07 | Layout and frame picker | FN-05, FN-06, FN-13 | — | bottom sheet | none |
| SCR-08 | Voice recorder | FN-02 | — | inline panel in Editor | none |
| SCR-09 | Page view and export | FN-07 | — | full screen | AD-03 |
| SCR-10 | History | FN-09 | — | tab 2 (list | calendar) | AD-01 |
| SCR-11 | Calendar month | FN-17 | — | segment of tab 2 | none |
| SCR-12 | Stats | FN-09 | — | tab 3 | AD-02 |
| SCR-13 | Settings | FN-10, FN-11, FN-12, FN-19, FN-20 | STD-SCR-04@1 | tab 4; deviation: profile card on top, Lock, Reminder, Backup rows | none |
| SCR-14 | Profile and avatar | FN-08 | — | full screen | none |
| SCR-15 | Remove ads | FN-12 | STD-SCR-06@1 | — | none |
| SCR-16 | Unlock frame pack | FN-13 | STD-SCR-07@1 | — | AD-04 |
| SCR-17 | Backup and restore | FN-20 | STD-SCR-10@1 | deviation: password-protected file + Google backup status | none |
| SCR-18 | Legal and about | FN-19 | STD-SCR-05@1 | — | none |
| SCR-19 | Trash | FN-01 | — | full screen | none |
| SCR-20 | Reminder permission pre-prompt | FN-11 | STD-SCR-11@1 | — | none |
| SCR-21 | Rating prompt | FN-22 | STD-SCR-09@1 | system in-app review sheet | none |
| SCR-22 | Home-screen widget | FN-11 | — | Android app widget | none |

```mermaid
flowchart LR
  start((Cold start)) --> L{Lock on?}
  L -- yes --> S01[SCR-01 Lock] --> S05
  L -- first run --> S02[SCR-02 Age] --> S03[SCR-03 Consent] --> S04[SCR-04 Welcome] --> S05
  L -- no --> S05[SCR-05 Today]
  T{{Tab bar}} --> S05 & S10 & S12 & S13
  S05 --> S06[SCR-06 Editor] --> S07[SCR-07 Picker] --> S16[SCR-16 Unlock pack] --> S15
  S06 -- save, eligible --> S21[SCR-21 Rating sheet]
  S06 --> S08[SCR-08 Voice]
  S05 & S10 & S11 --> S09[SCR-09 Page view] --> S06
  S10[SCR-10 History] <--> S11[SCR-11 Calendar]
  S12[SCR-12 Stats]
  S13[SCR-13 Settings] --> S14[SCR-14 Profile] & S15[SCR-15 Remove ads] & S17[SCR-17 Backup] & S18[SCR-18 Legal] & S19[SCR-19 Trash] & S20[SCR-20 Notif pre-prompt] & S03
  W[SCR-22 Widget] --> L
```

Rationale cards for every non-standard screen are in `_db/registry.yaml` (`rationale`).
