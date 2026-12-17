# 31 · Events

- Input documents: P2 (J2), 30_screens-transitions, `_db/registry.yaml`
- Revision: v1.3 2026-12-11 (generated from the registry after P4 W0–W3 and review RV-010)
- IDs omit the `A004-` prefix inside this app's documents.

All events are local (no BFF: no server, ADR-0001).

| EVT | Name | Trigger | Service | Message | Next | AC |
|---|---|---|---|---|---|---|
| EVT-SCR01-01 | Unlock with biometric | Screen shown | SVC-07 | — | 05 | FN10-01 |
| EVT-SCR01-02 | Enter PIN | 4-6 digits typed | SVC-07 | MSG-E-01 | 05 | FN10-01 |
| EVT-SCR01-03 | Lockout after 5 wrong PINs | 6th attempt within lockout | SVC-07 | MSG-E-10 | — | FN10-02 |
| EVT-SCR01-04 | Forgot PIN | Tap Forgot PIN? | — | — | info sheet | FN10-03 |
| EVT-SCR02-01 | Read store age signal | Screen opened | SVC-12 | — | 03 | FN19-02 |
| EVT-SCR02-02 | Enter birth year | No signal; year picked | SVC-12 | — | 03 | FN19-04 |
| EVT-SCR03-01 | Consent result | UMP form closed or not required | SVC-12 | — | 04 | FN19-01 |
| EVT-SCR04-01 | Pick mode | Tap Work or Personal | SVC-01 | — | 04 | FN19-04 |
| EVT-SCR04-02 | Save profile | Tap Continue | SVC-01 | — | 05 | FN08-01 |
| EVT-SCR04-03 | Skip | Tap Skip | SVC-01 | — | 05 | FN08-02 |
| EVT-SCR04-04 | Use my photo | Tap Use my photo | SVC-01 | — | Photo Picker | FN08-02 |
| EVT-SCR05-01 | New page | Tap + | — | — | 06 | FN01-01 |
| EVT-SCR05-02 | Open entry | Tap entry card | — | — | 09 | FN09-01 |
| EVT-SCR05-03 | Switch mode | Tap Work/Personal | SVC-01 | — | — | FN05-01 |
| EVT-SCR06-01 | Pick mood | Tap 1 of 5 moods | — | — | — | FN01-01 |
| EVT-SCR06-02 | Save | Tap Save | SVC-02 | MSG-V-01 | 05 | FN01-01 |
| EVT-SCR06-03 | Add voice | Tap Voice | SVC-03 | MSG-I-02 | 08 | FN02-01 |
| EVT-SCR06-04 | Add photo | Tap Photo | SVC-03 | MSG-E-03 | — | FN04-01 |
| EVT-SCR06-05 | Scan paper page | Tap Scan | SVC-03 | MSG-E-04 | — | FN03-01 |
| EVT-SCR06-06 | Change layout | Tap Layout | — | — | 07 | FN05-01 |
| EVT-SCR06-07 | Discard draft | Back with unsaved changes | SVC-02 | MSG-W-02 | prev | FN01-02 |
| EVT-SCR06-08 | Rating check after save | Save succeeded | SVC-06 | — | 21 | FN22-01 |
| EVT-SCR06-09 | Change date | Tap date | — | — | date picker | FN17-02 |
| EVT-SCR06-10 | Remove tag | Tap ✕ on chip | — | — | — | FN09-03 |
| EVT-SCR06-11 | Photo slot menu | Long-press slot | SVC-03 | — | — | FN04-01 |
| EVT-SCR06-12 | Play voice note | Tap voice chip | — | — | — | FN02-01 |
| EVT-SCR07-01 | Apply layout/frame | Tap item | SVC-04 | — | stay (sheet open) | FN06-01 |
| EVT-SCR07-02 | Unlock pack | Tap locked pack | — | — | 16 | FN13-01 |
| EVT-SCR08-01 | Record | Hold button | SVC-03 | MSG-I-01 | — | FN02-01 |
| EVT-SCR08-02 | Stop and attach | Release (or second tap) | SVC-03 | MSG-I-10 | — | FN02-01 |
| EVT-SCR08-03 | Close recorder | Tap chevron | — | — | 06 | FN02-01 |
| EVT-SCR09-01 | Export/share image | Tap Share | SVC-05 | MSG-E-05 | share sheet | FN07-01 |
| EVT-SCR09-02 | Delete page | Tap Delete + confirm | SVC-02 | MSG-W-03 | prev | TR-01 |
| EVT-SCR09-03 | Edit | Tap Edit | — | — | 06 | FN01-01 |
| EVT-SCR09-04 | Share result | Share target chosen | SVC-10 | — | AD-03 check | AD03-01 |
| EVT-SCR09-05 | Move page from Page view | Tap Move to branch | SVC-15 | — | branch sheet | FN27-02 |
| EVT-SCR10-01 | Search | Type in search | SVC-06 | — | — | FN09-03 |
| EVT-SCR10-02 | Filter by tag | Tap tag chip | SVC-06 | — | — | FN09-03 |
| EVT-SCR10-03 | Switch to calendar | Tap Calendar segment | — | — | 11 | FN17-01 |
| EVT-SCR10-04 | Clear search | Tap Clear search | — | — | — | FN09-03 |
| EVT-SCR10-05 | Write first page | Tap Write your first page | — | — | 06 | FN09-03 |
| EVT-SCR10-06 | Switch to Tree | Tap Tree segment | SVC-15 | — | tree view | FN27-01 |
| EVT-SCR10-07 | Save branch | Tap Save in the branch dialog | SVC-15 | — | tree refresh | FN27-02 |
| EVT-SCR10-08 | Branch option | Pick Edit, Move up, Move down or Delete | SVC-15 | — | dialog or tree refresh | FN27-03 |
| EVT-SCR10-09 | Drop page on branch | Long press a page row and release on a branch node | SVC-15 | — | tree refresh | FN27-02 |
| EVT-SCR10-10 | Move page from tree | Tap a page row move button | SVC-15 | — | branch sheet | FN27-02 |
| EVT-SCR11-01 | Open day | Tap day | SVC-06 | — | 09/06 | FN17-02 |
| EVT-SCR11-02 | Change month | Tap arrow or swipe | SVC-06 | — | — | FN17-01 |
| EVT-SCR12-01 | Change range | Tap 7 / 30 days | SVC-06 | — | — | FN09-02 |
| EVT-SCR13-01 | Toggle lock | Switch Lock | SVC-07 | — | 01 setup | FN10-01 |
| EVT-SCR13-02 | Set reminder | Pick time | SVC-08 | — | time picker, then 20 if permission missing | FN11-01 |
| EVT-SCR13-03 | Privacy options | Tap Privacy options | SVC-12 | — | 03 | FN19-03 |
| EVT-SCR13-04 | Restore purchases | Tap Restore | SVC-09 | MSG-I-03 | — | FN12-03 |
| EVT-SCR13-05 | Do not sell or share my info | Inside the Privacy options form (US or GPC) | SVC-12 | MSG-I-06 | — | FN19-05 |
| EVT-SCR13-06 | Open Remove ads | Tap Remove ads row (hidden for under 13) | — | — | 15 | FN12-04 |
| EVT-SCR13-07 | Turn on reminder notifications | Notification permission denied | SVC-08 | MSG-I-07 | system settings | FN11-02 |
| EVT-SCR14-01 | Pick avatar | Tap avatar | SVC-01 | — | — | FN08-02 |
| EVT-SCR14-02 | Save profile | Tap Save | SVC-01 | — | prev | FN08-01 |
| EVT-SCR14-03 | Leave with unsaved changes | Back with changes | — | MSG-W-08 | prev | FN08-01 |
| EVT-SCR15-01 | Buy Remove ads | Tap price button | SVC-09 | MSG-E-06 | prev | FN12-01 |
| EVT-SCR16-01 | Watch ad to unlock | Tap Watch | SVC-10 | MSG-I-04 | 07 | FN13-01 |
| EVT-SCR16-02 | Open Remove ads | Tap Remove ads instead | — | — | 15 | FN12-01 |
| EVT-SCR17-01 | Export backup file | Tap Export + password | SVC-11 | MSG-E-07 | share sheet | FN20-01 |
| EVT-SCR17-02 | Import backup file | Pick file + password, confirm replace | SVC-11 | MSG-W-04 | 05 | FN20-02 |
| EVT-SCR17-03 | Google backup info | Screen opened | SVC-11 | — | — | FN20-01 |
| EVT-SCR17-04 | Export as text | Tap Export as text, confirm MSG-W-06 | SVC-11 | MSG-W-06 | share sheet | FN20-05 |
| EVT-SCR17-05 | Delete all data | Tap Delete all data, confirm MSG-W-07 + type DELETE | SVC-11 | MSG-W-07 | SCR-02 (fresh start) | FN20-04 |
| EVT-SCR18-01 | Open legal text | Tap a legal row | — | — | text view | — |
| EVT-SCR18-02 | Open the store developer page | Tap More apps from G-SS | — | — | store app (or browser) at the developer page | FN19-06 |
| EVT-SCR19-01 | Restore page | Tap Restore | SVC-02 | — | — | TR-02 |
| EVT-SCR19-02 | Delete now | Tap Delete now + confirm | SVC-02 | MSG-W-05 | — | TR-03 |
| EVT-SCR20-01 | Allow notifications | Tap Allow | SVC-08 | — | system prompt | FN11-01 |
| EVT-SCR20-02 | Not now | Tap Not now | SVC-08 | — | 13 | FN11-02 |
| EVT-SCR21-01 | Review sheet | Eligibility met (AC FN22-01) | IF-REVIEW | — | prev | FN22-01 |
| EVT-SCR22-01 | Widget + | Tap + | — | — | 01/06 | FN11-03 |
