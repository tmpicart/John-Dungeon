# Active Context — Session Snapshot

> **Purpose:** Where work stands and what's next — pointers only; facts live in their owning files (phase/mission → projectbrief, conventions → systemPatterns, engine facts → techContext, tasks & decisions → devPlan).

## Phase
Development phase — charter: `projectbrief.md` §Current Phase; task order: `devPlan.md`.

## Just Landed
- Quality-audit program closed (2026-12-07): QA-3..QA-9, QA-4 verify, QA-T, QA-X shipped; closing audit ran behavior/conventions/hygiene spot-checks against the closure records — clean
- Final polish closed (2026-12-07): audit findings landed — prop_glow.tres resource repair, force-current rotation-offset reset, slide `approach_damping` rename (no behavior change); docs pass (progress reword, techContext + devPlan compression, gate-caveat fold); full qa_gate green (10/10 probes)
- Changes uncommitted — Kanban commits on qa-autonomy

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
- Outstanding user-side checks (QA-3): arcane_arrow.tscn connection + energy_star.tscn renames in the editor; playtest arrow back-hit consume + phase-2 star volley
- Outstanding user-side checks (polish): reload the prop_glow consumers (candlestick ×2, side/wall torch, force_wave) in the editor (Scene > Reload Saved Scene) and restart for the force_current/slide script-cache edits; F-1 verified headless (fill == 1)
- Commit discipline: messages drafted only after task DONE confirmed; never push unless told
