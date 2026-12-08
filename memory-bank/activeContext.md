# Active Context — Session Snapshot

> **Purpose:** Where work stands and what's next — pointers only; facts live in their owning files (phase/mission → projectbrief, conventions → systemPatterns, engine facts → techContext, tasks & decisions → devPlan).

## Phase
Development phase — charter: `projectbrief.md` §Current Phase; task order: `devPlan.md`.

## Just Landed
- Merge to master (2026-12-07): `qa-autonomy` published to origin and fast-forwarded into `master` — the audit program's 42 commits are master's linear history (net −802 lines); `origin/master` live at a783698
- Quality-audit program closed (2026-12-07): QA-3..QA-9, QA-4 verify, QA-T, QA-X shipped; closing spot-checks clean
- Editor restart done: class cache rescanned, all 12 boss scripts parse

## Next Up
1. F-14 player perspective geometry + debug palette standard (re-parks slime_contact + missile reflect stages); verify the north approach in real chase, not staged poses
2. F-13 unpark after F-14: green-slime contact surface redone against the conformant player
3. QA-2 playtest leftovers: red-slime explosion sfx + pounce suicide check

## Pointers
- Conventions & architecture: `systemPatterns.md`
- Engine facts, tests, gates: `techContext.md`
- Open decisions register: `devPlan.md` §Open Decisions
- Work log & history: `progress.md` (pre-2026-09-30 lines in `archive/`)

## Notes
- F-2 stays parked until a dedicated archer look; F-overlap policy: QA segments no-behavior-change, feel lives on the F- rows
- Outstanding playtest checks: die mid-swing to a hitbox (no flush error, corpse swing deals no damage); arrow back-hit consume + phase-2 star volley; prop_glow consumers
- QA-3 scene-side checks (arcane_arrow.tscn connection, energy_star renames) still unconfirmed
