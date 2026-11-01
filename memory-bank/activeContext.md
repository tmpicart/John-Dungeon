# Active Context — Session Snapshot

> **Purpose:** Where work stands and what's next — pointers only; facts live in their owning files (phase/mission → projectbrief, conventions → systemPatterns, engine facts → techContext, tasks & decisions → devPlan).

## Phase
Development phase — charter: `projectbrief.md` §Current Phase; task order: `devPlan.md`.

## Just Landed
- F-13 compensation aborted (2026-11-01): enemy-side capsule + reach extension passed staged probes but did not hold in real-chase play; all edits reverted, working tree clean at HEAD (QA-10's commits 07fc387/8924afc stand)
- Root cause: the player breaks the perspective-geometry convention — body circle lifted (0,−2), round hurtbox = movement twin — manufacturing the north dead zone; debug palette drift found alongside (player hurtbox reads red) → F-14 registered

## Next Up
1. F-14 player perspective-geometry conformity + debug palette standard; verify the north approach in real chase, not staged poses (staged probes passed while play failed)
2. F-13 unpark: green-slime contact surface redone against the conformant player
3. QA-3 projectiles & reflect — next audit segment
4. QA-2 playtest leftovers: red-slime explosion sfx + pounce suicide check

## Pointers
- Conventions & architecture: `systemPatterns.md`
- Engine facts, tests, gates: `techContext.md`
- Quality-audit program (closed registers, queue): `memory-bank/quality-audit.md`
- Open decisions register: `devPlan.md` §Open Decisions
- Work log & history: `progress.md` (pre-2026-09-30 lines in `archive/`)

## Notes
- F-2 stays parked until a dedicated archer look; F-overlap policy: QA segments no-behavior-change, feel lives on the F- rows
- Commit discipline: messages drafted only after task DONE confirmed; never push unless told



