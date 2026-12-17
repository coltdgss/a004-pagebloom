# A004 Pagebloom: joryu design store

- `_db/` is the source of truth (gss-joryu-brain skill v4.1). The registry holds 117 elements: BR, UC, FN, AC, RULE, IF, NFR.
- Human-readable views live in Claude Docs:
  - J1 requirements skeleton (approved, A004-DEC-03): https://claude.ai/artifact/NnCMGSt6Afvdq1XfGytov7
  - P2 system requirements (approved J2, A004-DEC-06): https://claude.ai/artifact/VJnaEc3wXps8JuyjBhcpcz
  - P3 basic design (approved J3, A004-DEC-07): https://claude.ai/artifact/Xti5EsbCNjRfS2VkoEj8nn
  - P4 screen specs (approved J4, A004-DEC-09): https://claude.ai/artifact/VcYrRg2vcSQJ6d8ySSXkwY
  - P5 build handover (waiting for J5): https://claude.ai/artifact/4Tv93bipGfHqvDahg3sWtG
- Checks to run with the skill's scripts:
  - `python3 validate_db.py docs/spec/joryu/_db --phase P2`
  - `python3 gic_check.py gss-app.yaml <G-001 events.yaml> docs/spec/joryu/_db`

Status on 2026-12-11: phase P2, mode C. validate_db --phase P2 reports critical 0, major 0, minor 4.
