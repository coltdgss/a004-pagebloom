# Pagebloom (A004): rules for AI sessions

- Design master: `docs/spec/joryu/_db/`. Write the store first, then the docs. After the J2 gate, every change goes through a CR.
- IDs use the `A004-` prefix. Decisions are recorded as `A004-DEC-nn`, with an ADR in `docs/adr/`.
- Package: `com.gsslabs.pagebloom`. Keep `vn_release_locked: true`, so Vietnam is never a release market.
- Diary content never goes to analytics, logs, ads or lock-screen notifications (RULE-07).
- AI never publishes, deletes, creates or changes accounts, or spends money. The Owner approves those actions.
- App text is in English and goes through ARB files. Text inside ⟦…⟧ is an internal note and never ships.
