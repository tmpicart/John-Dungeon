# Active Context — Session Snapshot

> **Purpose:** Where work stands and what's next — pointers only; facts live in their owning files (phase/mission → projectbrief, conventions → systemPatterns, engine facts → techContext, tasks & decisions → devPlan).

## Phase
Development phase — charter: `projectbrief.md` §Current Phase; task order: `devPlan.md`.

## Just Landed
- Quality-audit program closed (2026-12-07): QA-3..QA-9, QA-4 verify, QA-T, QA-X shipped on `qa-autonomy`; closing spot-checks clean
- Branch review + lint hygiene (2026-12-07): the run's corpse-swing fix was flush-unsafe — `Weapon.disable_hitbox` defers the shape toggle now; pickup ground mask decoupled from the nav carve mask; whitespace/comment/engine-warning lint cleared
- Interaction bounds-cache hardening (2026-12-07): prompt-anchor opaque-bounds cache keyed per scanned window (origin + frame size); region sprites scan the region origin; grid division resolved by `floori`, warning suppression dropped

## Next Up
1. Restart the Godot editor: the class cache lacks `TheSorceress` (branch checked out while the editor ran) — all 12 boss scripts fail to parse until it rescans
2. F-14 player perspective geometry + debug palette standard (re-parks slime_contact + missile reflect stages); verify the north approach in real chase, not staged poses
3. F-13 unpark after F-14: green-slime contact surface redone against the conformant player
4. QA-2 playtest leftovers: red-slime explosion sfx + pounce suicide check

## Pointers
- Conventions & architecture: `systemPatterns.md`
- Engine facts, tests, gates: `techContext.md`
- Open decisions register: `devPlan.md` §Open Decisions
- Work log & history: `progress.md` (pre-2026-09-30 lines in `archive/`)

## Notes
- F-2 stays parked until a dedicated archer look; F-overlap policy: QA segments no-behavior-change, feel lives on the F- rows
- Outstanding playtest checks: die mid-swing to a hitbox (no flush error, corpse swing deals no damage); arrow back-hit consume + phase-2 star volley; prop_glow consumers after the restart
- QA-3 scene-side checks (arcane_arrow.tscn connection, energy_star renames) still unconfirmed
- Commit discipline: messages drafted only after task DONE confirmed; never push unless told
