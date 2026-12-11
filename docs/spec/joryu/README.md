# A004 Pagebloom: joryu design store

- `_db/` is the source of truth (gss-joryu-brain skill v4.1). The registry holds 117 elements: BR, UC, FN, AC, RULE, IF, NFR.
- Human-readable views live in Claude Docs:
  - J1 requirements skeleton (approved, A004-DEC-03): https://claude.ai/artifact/NnCMGSt6Afvdq1XfGytov7
  - P2 system requirements (waiting for J2): https://claude.ai/artifact/VJnaEc3wXps8JuyjBhcpcz
- Checks to run with the skill's scripts:
  - `python3 validate_db.py docs/spec/joryu/_db --phase P2`
  - `python3 gic_check.py gss-app.yaml <G-001 events.yaml> docs/spec/joryu/_db`

Status on 2026-12-11: phase P2, mode C. validate_db --phase P2 reports critical 0, major 0, minor 4.
