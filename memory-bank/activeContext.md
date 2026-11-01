# Active Context — Session Snapshot

> **Purpose:** Where work stands and what's next — pointers only; facts live in their owning files (phase/mission → projectbrief, conventions → systemPatterns, engine facts → techContext, tasks & decisions → devPlan).

## Phase
Development phase — charter: `projectbrief.md` §Current Phase; task order: `devPlan.md`.

## Just Landed
- QA-10 closed (2026-11-01): contact grind re-drive — live space query + retry cadence in contact_hitbox; probe fixture drift pinned (frozen state machine ≠ frozen body); two engine facts → techContext; commits 07fc387/8924afc
- Working tree holds in-editor green-slime tuning (body shrink + hitbox raised to torso) + necromancer removed from test_room — unstaged, F-13's starting point

## Next Up
1. F-13 contact damage perspective geometry — contact hitbox → body-height capsule per the house convention (2026-11-01 audit: every other damage surface already body-height; the slime was the only outlier); re-park the probe fixture; playtest
2. QA-3 projectiles & reflect — next audit segment
3. QA-2 playtest leftovers: red-slime explosion sfx + pounce suicide check; reload saved scenes before editor saves (slime_red.tscn changed; slime_green.tscn + test_room.tscn now changed too)

## Pointers
- Conventions & architecture: `systemPatterns.md`
- Engine facts, tests, gates: `techContext.md`
- Quality-audit program (closed registers, queue): `memory-bank/quality-audit.md`
- Open decisions register: `devPlan.md` §Open Decisions
- Work log & history: `progress.md` (pre-2026-09-30 lines in `archive/`)

## Notes
- F-2 stays parked until a dedicated archer look; F-overlap policy: QA segments no-behavior-change, feel lives on the F- rows
- Commit discipline: messages drafted only after task DONE confirmed; never push unless told



