# Quality Audit — Whole-Codebase Program

> **Purpose:** Restore and enforce consistent professional code quality, logic, and convention conformance across the whole codebase — not only anti-drift of the auto-compaction era.
> **Execution model:** In parts. One segment at a time (vertical): Part 1 audit → Part 2 review/plan → Part 3 fix, then the segment leaves this log. Segments never run in parallel; no segment advances without the user's route decisions. Route decisions are made by the PLAN cards per user decision 2026-12-06 (standing default: route (a) = the local fix; park anything without one); branch review of `qa-autonomy` replaces per-plan approval.
> **Expiry (one-off working log):** Delete this file at program completion — durable engine facts land in `techContext.md`, conventions in `systemPatterns.md`, history in `progress.md`.

## Prime directive
One standard, uniform depth, all 170 files. Era data decides queue order only — never depth or rigor. Untouched rework-era files are audited just as hard as auto-compaction-era files, and may need bringing forward to conventions that evolved after they were written.

## Scope — closed set
- Unit: current state of the 170 tracked code files (`.gd`/`.tscn`/`.tres`/`.gdshader`); per-file assignment appendix below must always sum to 170/170.
- 0 files survive from before the 2026-09-02 gated rework — "how far back" is settled: there is nothing older.
- 24 files born + 63 touched in the auto-compaction era (2026-09-30..HEAD, everything after `9c15168` recorded the failed AI rework for restart); ~107 untouched since the gated era.
- History is context only, never an audit object (see History's role below the segment queue).

## Part 1 — audit checklist (identical for every segment)
1. **Logic correctness** — edge cases; init/order assumptions; signal lifecycle (connect/disconnect, freed-object safety); physics-frame semantics; state-machine integrity (transition validity, interrupt tokens); numeric sanity (magic numbers vs exported tuning).
2. **Architecture & convention conformance** — `systemPatterns.md` conventions; hybrid-tree placement; state-core and interaction-framework usage; `Global.player` access (D-9); layer/mask discipline vs the `techContext.md` map.
3. **Engine-mechanic fit** — built-ins used instead of hand-rolled equivalents (`move_and_slide`, NavigationServer, tweens, timers, physics callbacks); every nontrivial API verified against the pinned 4.7.2 class reference.
4. **Professional quality & drift** — redundancy (duplication within and across files); iterative drift (vestiges of superseded approaches); overcomplicated logic; unprofessional workarounds; naming; dead/commented-out code; comment quality (the F-12 sweep generalized to every file); print remnants; gdlint findings; function cohesion.
5. **Design-intent alignment** — `productContext.md` decisions and `devPlan.md` open decisions respected; no superseded patterns extended.

Sources: systemPatterns · techContext (layers, engine facts) · productContext · devPlan decisions · raw 4.7.2 class-reference XML · Godot demos / Game Programming Patterns where a pattern applies (fit-filtered to project scope).

Findings format (one line each): `- [H|M|L] file:line — issue. Routes: (a)… (b)… Decision: —` (H = correctness/regression risk, M = convention/architecture, L = polish). Cross-segment findings park in §Cross-cutting instead of forcing a local fix.

## Part 2 — review/plan protocol
Per segment: findings elaborated; each offered with fix routes + benefit vs cost; user picks the route; concrete step-by-step fix plan recorded under the segment before any code moves.

## Part 3 — fix protocol
Implement the chosen plan on the user's go. Intent: functionality remains unchanged unless the plan explicitly changes it; no new bugs. Gates: gdlint on touched files · the segment's own probe where one exists · `tests/interaction_smoke.tscn` (66) · `tests/missile_probe.tscn` (39) when projectiles are touched · headless scene boots · user playtest for anything feel-affecting. Lands as a series of patch/quality commits per `commit-protocol.md`. Then: remove the segment from this log, one `progress.md` line.

## Segments — queue (risk-ordered; uniform depth)
| ID | Scope | Status |
|---|---|---|
| QA-1 | Nav foundation: `nav_baker.gd` + nav/level_nav/scene probes | closed 2026-10-15 |
| QA-2 | Enemy movement/combat states + chase probe family | closed 2026-10-15 |
| QA-3 | Projectiles & reflect (magic_missile, volley_report, player_combat) + missile_probe | closed 2026-12-06 |
| QA-4 | Necromancer & summon loop (retreat/standoff, ledger) + retreat/room_spawn probes | closed 2026-12-06 |
| QA-5 | Doors, z-bands, level scenes | planned 2026-12-06 |
| QA-6 | Player subsystem (movement, inventory, states, shield, camera) | pending |
| QA-7 | Boss — Sorceress states | pending |
| QA-8 | Systems (dialogue, shop, interaction, loot, state_core, global) + UI | pending |
| QA-9 | Pickups, interactables, NPCs, props | pending |
| QA-T | Test-suite consolidation: all 16 test scripts (~4,700 lines) — keep/retire/dedupe | pending |
| QA-X | Cross-cutting consolidation + conventions codified | pending |

## QA-0 — closed 2026-10-15 (triage register; rows consumed by their owning segments)
Appendix 170/170 verified · 12 probe lenses (git grep — search_codebase excludes code files) · every candidate context-validated · spot-samples per cluster. No H findings at sweep depth.

### Conventions verified holding (repo-wide)
| Convention | Result |
|---|---|
| D-9 accessor | all 27 production reads via `Global.player` |
| Velocity px/s | 0 violations; all 12 delta uses legit (accel/angle/manual integration) |
| Inventory API | all mutations inside `player_inventory.gd` |
| NodePath wiring | root→child + state→`../` sibling everywhere (loader quirk clean) |
| .tres authoring | no StringName/PackedStringArray serialized |
| Layers/masks | all values match the techContext map; .gd masks via named constants |
| Connect style | method-reference everywhere but bomb.gd:16 |
| Production hygiene | no print/TODO/FIXME/dead markers; 32 uniform push_error/warning sites |
| stop() sites | boss_stagger (documented pause), base_enemy (post-frame, token-guarded), the_sorceress (timer ctx) sanctioned; shield.gd:57 → finding below |
| create_timer awaits | 25 sites; explicit guards in 7 files; full exit-safety → X-5 |

Baselines refreshed: appendix 170/170 · gdlint unchanged (44: player 41, bomb.gd 3).

### Findings — segment-triaged (decisions recorded 2026-10-15)
- [M] shield.gd:57 — parry() stop() may run mid-physics-flush (parry routes from hurtbox contact). Routes: (a) QA-6 verifies; re-route via pause/deferred if flush-timed (b) prove safe, document. Decision: (a)
- [L] player_animation.gd:12, shield.gd:10, weapon.gd:11 — `var Direction = Global.Direction` aliases drive most player gdlint findings. Routes: (a) inline during QA-6 (b) standalone cleanup now. Decision: (a)
- [L] character.tscn:700 — body mask 31 (layers 1–5) vs enemy standard 7. Routes: (a) tighten at QA-6 (b) document exception. Decision: (a)
- [L] character.tscn:813 — z_index 50 outlier. Routes: (a) QA-6 verify purpose (b) comment/normalize. Decision: (a)
- [L] bomb.gd:3,16,19 — dead `player` var; string connect + redundant disconnect; explode()/_ready double play. Routes: (a) QA-3 batch (b) now. Decision: (a)
- [L] bomb.tscn:102 — composite collision values 160/320 undocumented. Routes: (a) QA-3 verify + comment (b) split surfaces. Decision: (a)
- [L] enemy_idle.gd:19,30,35 — restating comments (F-12 lens). Routes: (a) QA-2 sweep (b) now. Decision: (a)
- [L] tests/interaction_smoke.gd:216,292 — object-capturing lambdas (freed-capture class). Routes: (a) QA-T audit (b) bind methods now. Decision: (a)
- [L] the_sorceress state names spaced ("Magic Missile") vs enemy PascalCase. Routes: (a) QA-7 normalize (b) codify both styles at QA-X. Decision: (b)
- [L] boss_door.tscn:106 — mask default while siblings set 3 — recorded pre-standard exception; act at boss-arena reseating only. Decision: baseline exception stands

History's role — context only, never an audit object:
- The audit unit is the file cluster at current state; commit content may already be overwritten or redesigned, and commit messages may not describe current behavior.
- Three cheap supports: the churn map (already set the queue order — enemy states, projectiles, nav churn hardest); per-segment commit subjects skimmed for intent-vs-reality contrast; blame on demand via `git log -p <file>`.

Closing gate — the Lookback: (1) re-run the QA-0 sweep for drift introduced by our own fixes; (2) verify the appendix still accounts for 170/170; (3) confirm baselines (gdlint, techContext §Tests) reflect reality; (4) wider lens down the chain — do older commit series flag the same shortcomings, is continuing further worth it, and to what point? Standing default (scope settled): the current-state audit already covers every surviving file; extension means process-archaeology of superseded commits only — user decides.

## QA-1/QA-3 context — restart-intent baseline (`9c15168` ai-rework-log, pre-restart)
- Intent: missiles navigate (necromancer never angle-hunts); archer stays simple with LOS; enemies must not snag on props; crowds must not jam; **keep code small** — originals 68 (missile) / 121 (chase) lines; rolled-back iterations reached 165 / 349; today: **315 / 501** (prime drift metric for QA-3/QA-2).
- Named keeper concepts: runtime NavBaker (prop-exclusion radius 12), `require_line_of_sight = false` necromancer, RVO crowd wiring, nav/missile probes.
- Missile-gate failure chain (audit lenses for QA-3): zero-clearance cell-boundary paths · `local_to_map` boundary flooring · overhang polys poking into walkable cells · pure-pursuit orbit when acceptance window < turn radius (advance by projection) · waypoint anchoring near corner cells.

## QA-1 — closed 2026-10-15
Audit + fixes landed: nav_probe mesh-readiness poll closes the region→map sync flake (fact → techContext); `_bake_region` doc drift and the F-12 comment site rewritten; duplicate-layer warning, assumption/contract comments, `BLOCKER_MASK` → `NavBaker.EXCLUSION_MASK`. No behavior change; gates green (gdlint · nav_probe ×3 · level_nav · scene · smoke 66). All 8 findings resolved en route (a).
- [M] tests/nav_probe.gd:113 — flaky fixed-frame settle: the route query can precede region-to-map registration (sync lands on a later frame than the region node's creation; level_nav_probe.gd:124-134 documents the same race and polls `map_get_closest_point` until the mesh answers — nav_probe waits a fixed 5+5 frames). Observed: baseline run 1 returned an empty route; identical geometry passed on rerun (diag: 29 polygons, endpoint mesh gaps 0.0 px). Routes: (a) port the readiness poll before the path stage (b) retry loop around the path assertion only. Decision: (a)
- Standing note for QA-5: level_nav_probe pins ~30 hardcoded `test_room.tscn` coordinates (spawn, mouths, lane sweeps) — room edits must re-run the probe.
- Structural probe dedupe → X-6; main_scene await guard → X-7 (§Cross-cutting).

## QA-2 — closed 2026-10-15
Audit (24 files) + fixes landed; all 11 findings route (a), no behavior change. Gates: gdlint (8 files) · chase family · smoke 66 · missile 39 · 4/4 scene boots green; slime_contact hardened (below). Two implementation-time notes: F1's planned post-await guard cannot run in the fatal case — the engine drops the resume into the freed instance (the X-7 error class itself) — so the pounce timer became a physics_update countdown (nothing outlives the node); F7 retracted on ground truth — kill()'s queue_free (:266) is already outside both has_animation guards, no corpse path exists. L-fix summary: explode() re-entry guard + docstring drift fixed (slime_red explodes on every death), chase enter null-player fallback to idle (velocity_computed connected before the bail-out — exit() disconnects unconditionally) + time_since_last_path reset, hurtbox damage contract mirrored from player_hurtbox (own `damage` → owner fallback), idle comment sweep + normalized wander vector, D-9c exemption for enemy_attack.gd:148 recorded on its devPlan row.
- [M] enemy_pounce.gd:28 — the 3.0 s timer await was orphaned on every contact explosion (state node freed mid-await; X-7-class error). Fixed structurally: physics-tick countdown in the state.
- [M] base_enemy.gd:370 + enemy_attack.gd:51 — a variant wired to EnemyAttack without an "Attack" animation hung its machine silently on the first swing (config-only E-1..E-8 exposure). Fixed: has_animation guard (push_error + false) in run_action_animation; the attack state hands back to chase on every non-routed false (from-state guard no-ops routed interrupts).
- [M] slime_red.tscn:262 — explode_sfx shipped streamless: pounce-explosion deaths were silent. Fixed: explosion randomizer assigned, 6.0 dB (F-4 tunes if it feels off).
## QA-10 — closed 2026-11-01
Contact-damage re-drive stall: the expiry tick read the physics pair cache, which the player's i-frame body-layer toggles can leave empty while shapes still overlap — standing grinds stalled silent until re-entry. Fix: expiry re-drives contact_hit through a direct space-state shape query on the hitbox surface (get_aim_target pattern), one retry re-arm covering i-frames / animation-off surface / no-overlap; landed hits re-arm the full cooldown. Shape-agnostic — reads whatever geometry the scene carries. Gates: gdlint · slime_contact 5/5 (pre-tuning scene) · smoke 66 · boot; user playtest green.
- Probe fixture: freezing the state machine left the last idle wander velocity on the body (BaseEnemy integrates move_and_slide itself) — the slime glided out of grind range on a random stroll, flipping runs. Fixture zeroes velocity + freezes body physics; the poll samples hp/is_hit/rearm/surface/live-query/positions.
- Post-close: perspective dead zone traced — the art above the shadow sits outside feet-circle reach, and the green slime's contact hitbox was the game's only feet-bound damage surface (every other enemy is body-height already) → F-13.

## QA-3 — closed 2026-12-06
Audit (16 files) + fixes landed per the recorded plan; 19 findings route (a), 1 parked to QA-T. User-approved behavior changes: the arcane arrow mirrors the missile's consume contract (pre-reflect post-flush tick sweep, walls-only `body_entered`, post-reflect mask Environment + EnemyHurtbox with `area_entered` consume — back-hits consume, torso hits can no longer pierce) and the curse glyph is a pure sensor (`collision_layer = 0`: summons may place inside glyphs; the latent missile self-free closed). Gates: qa_gate.ps1 (missile,smoke,chase) — self-heal ok · gdlint every changed file now ≤ base (player_combat 13→0, bomb 3→0) · probes missile PASS / smoke PASSED / chase PASS · the parse step false-failed on the three `Global`-referencing files: instrument artifact, not a regression — `--check-only` does not resolve autoload singletons; proven on an unchanged file (enemy_attack.gd, byte-identical to base) failing identically while the same scripts compile and pass inside the probes (fact → techContext). Drift: magic_missile 315 → 308 non-blank — the ≈285 estimate overshot; the kept routing/cone-seek rationale carries the remainder. Baselines refreshed: missile_probe 18 stages / 58 checks (arrow pinned into the torso + blocked-back-hit stages); gdlint repo-wide player 28, projectiles 0.

### Findings
- [M] magic_missile.gd:323-325 — `_resume_tracking_later()` awaits a tree-owned `SceneTreeTimer` (0.5 s pass-by window); a shot freed inside the window (wall contact, lifetime expiry, stage cleanup) makes the timer resume on a freed instance → "class instance is gone" error in debug/headless (X-5/X-7 class). Not reproduced by the baseline probe (no stage frees a shot inside the window). Routes: (a) physics-tick countdown in `_physics_process` (QA-2 pattern — nothing outlives the node; −1 line) (b) `create_timer(...).timeout.connect(_resume_tracking)` bound method (dropped on free). Decision: (a)
- [L] magic_missile.gd:12 — `BLOCKING_MASK := 1 << 2` re-declares `BaseEnemy.AIM_BLOCKING_MASK`, the aim-gate convention the file cites (QA-1 precedent `NavBaker.EXCLUSION_MASK`; the file already depends on `BaseEnemy`). Routes: (a) `const BLOCKING_MASK := BaseEnemy.AIM_BLOCKING_MASK` (b) keep the literal. Decision: (a)
- [L] magic_missile.gd:340-351 + arcane_arrow.gd:60-71 — tutorial-remnant comments ("Replace with your actual node path", "Set flash value to max" over 0.60); `$Hitbox`/`$Sprite2D` re-lookups beside the cached `_hitbox`. Routes: (a) delete remnants, use `_hitbox` + a cached `_sprite`, one intent line (b) leave. Decision: (a)
- [L] magic_missile.gd:28-35,44-47,56-61,138-142,163-171,245-249,258-262,296-299,336-339 — drift weight: provenance/narrative comment fragments ("unchanged", "(probe-verified)", "Tuned at the necromancer playtest", "Same medicine as…"), a 5-line body loop that is `get_overlapping_bodies().has(player)`, a two-step temp in `_steer_direct`, stray blank runs (172-174, 319, 352, 357-358). Routes: (a) current-behavior voice + collapse loop/temp (≈ −30 non-blank; routing + cone-seek rationale kept) (b) leave. Decision: (a)
- [M] systemPatterns.md:129-131 vs magic_missile.gd:283-318 — the reflectable rows document the superseded 2026-09-04 design (`reflect_arc_deg` wide launch, `get_aim_target()` re-lock — replaced by the 2026-10-13/14 cone-seek) and a post-reflect mask ("Enemies + Environment") that is true only for the arrow. Routes: (a) rewrite the rows to the current design (b) revert the code. Decision: (a)
- [M] arcane_arrow.gd:40-46,62 — the pre-fix missile logic (`9c15168`): (i) a blocked back-hit (damage, no parry) is never consumed — the arrow passes through the player; (ii) post-reflect consume rides enemy BODIES (mask 2|4) while damage lands on enemy HURTBOXES (layer 9) — torso hits damage without consuming (the split the missile fixed 2026-10-13; live on every body-height hurtbox). Routes: (a) mirror the missile — post-reflect mask Environment|EnemyHurtbox + `area_entered` consume, pre-reflect post-flush tick sweep, `body_entered` walls-only; pin the arrow beside the missile in the torso/back-hit probe stages. Explicit behavior change (no torso pierce; back-hits consume) → playtest (b) park to F-14 (pierces meanwhile). Decision: (a) — user-approved behavior change; `chase` added to the gate probes
- [L] bomb.gd:3,5,7-20 — dead `@onready var player`; dead `explode()` (no caller — `use_bomb()` only instantiates; the QA-0 "double play" is reachable only through it); string connect + redundant `_exit_tree` disconnect; gdlint ×3. Routes: (a) reduce to `damage` + `_ready` play + method-ref finished handler (gdlint clean) (b) leave. Decision: (a)
- [L] bomb.tscn:102-103 — verified: layer 160 = EnemyHitbox (reaches the player hurtbox, mask 128 → the bomber takes 3 unless blocking toward the blast) + PlayerHitbox (reaches enemy hurtboxes, mask 32); mask 320 unused (`monitoring = false`); self-damage is original-game behavior (predates the 2026-09-02 rework). Routes: (a) document both halves on the script, zero the dead mask — self-damage intended (b) layer 64 only — behavior change → F-row. Decision: (a) — self-damage confirmed intended (user)
- [M] curse_glyph.gd:20 — `await get_tree().create_timer(duration).timeout` (10 s, tree-owned): scene teardown inside the window (death → restart, quit) → freed-instance resume error (X-5/X-7). Routes: (a) `create_timer(duration).timeout.connect(destroy)` (bound method, dropped on free — the energy_star.gd:18 pattern) (b) Timer node. Decision: (a)
- [M] curse_glyph.gd:9,15 — `"Player"` group read outside `global.gd` (D-9; D-9a lists this file; magic_missile already migrated). Routes: (a) `player = Global.player` now (b) leave to the D-9a batch (QA-2 precedent for enemy_idle). Decision: (a)
- [L] curse_glyph.tscn:69 — root Area2D ships the default layer 1 (Player); consumers: `EnemySummon` occupancy (areas on, mask 23; `boss_summon` extends it → an active glyph reserves its disc against summon placement) and, in principle, the missile's pre-reflect `area_entered` consume (mask 5 carries bit 1 — unreachable: no shared encounter). Routes: (a) `collision_layer = 0` — pure sensor (deltas: summons may place inside glyphs; latent missile self-free closed) (b) keep + document. Decision: (a) — user: untag
- [L] energy_star.gd:13, force_wave.gd:12 — dead `shooter` var (never assigned/read; intervention_light.gd:11 same → QA-7). Routes: (a) delete both (b) leave. Decision: (a)
- [L] force_wave.gd:21 — `$AnimationPlayer.play("Play")` re-issued every physics frame + per-frame node lookup; "Play" loops (`loop_mode = 1`) and `play()` on the assigned animation only resumes-if-paused (4.7.2 AnimationPlayer.play). Routes: (a) play once in `_ready()` (energy_star.gd:16 pattern; no visible change) (b) leave. Decision: (a)
- [L] energy_star.tscn:19,49,60,79 — node naming: Area2D `hitbox` containing a `CollisionShape2D` named `Hitbox`; siblings use `Hitbox` + `CollisionShape2D`. Routes: (a) rename both + track path + connection source (scene text edit; verified by a headless boot of the_sorceress.tscn + the phase-2 star volley in playtest — no probe instantiates it) (b) leave. Decision: (a) — user: rename
- [M] player_combat.gd:8-10,51-76 — `get_aim_target()` + `aim_snap_radius` have no caller in production or tests — a vestige of the superseded cursor-snap re-lock; systemPatterns.md:80-83 ("soft lock", "feeds … reflect launches") and the devPlan aim-controller row describe it. Routes: (a) delete both; rewrite the docs to the current design (`aim_direction()` feeds the parry cone; reflect launches read the cursor from the shot; the lock is the missile's cone-seek) (b) keep as the F-3 landing pad, documented as reserved. Decision: (a) — user: delete
- [L] player_combat.gd:21,40,131 — `damage` cache is write-only (the weapon hitbox carries `weapon.damage`); systemPatterns.md:11 "resyncs cached damage" describes it. Routes: (a) delete var + both syncs + the doc phrase (b) keep. Decision: (a)
- [L] player_combat.gd:1-36,85-137 — restating/section comments (F-12 lens), "reticle" wording on a reticle-less design (:9,:52), `get_parent()` vs the `player` alias (:137), no intent note on the 1.5× block hurtbox; gdlint ×13 (definitions order ×7, trailing whitespace ×6). Routes: (a) comment sweep + declaration reorder (signals → exports → pubvars → `@onready`; `shield: Shield`, `hurtbox: PlayerHurtbox`) → gdlint clean (b) leave to QA-6. Decision: (a)
- [L] tests/missile_probe.gd:311-315 — `_stage_buried_volley` inlines the group diff that `_fire_and_diff` (:394-398) provides. Routes: (a) use the helper (b) leave to QA-T. Decision: (a)
- [L] tests/missile_probe.gd:233-238,273-278,342-346,410-416 — necro park + freeze + attack-state lookup ×4 (comment ×2). Routes: (a) `_park_necro(at, frozen := true) -> EnemyAttack` helper (−8 net) (b) leave to QA-T. Decision: (a)
- [L] tests/missile_probe.gd:16-17 + techContext.md:83 — header docstring breaks mid-sentence ("it), the"); techContext says 13 stages / 39 checks — today 18 / 55 (cone-seek stages unlisted). Routes: (a) fix the header; refresh §Tests at close (b) leave. Decision: (a)
- [L] tests/missile_probe.gd:380-382,853-857 — private-member access by string (`call("_line_to_player_clear")`, `get("_route_points")`) — X-6 harness family. Routes: (a) QA-T (b) local. Decision: parked to QA-T

Standing notes (QA-3; no code here):
- D-9c — missile_probe's spawn ledger is the `"Enemies"` group (`_fire_and_diff`, :311-315) via the missile scene tag + enemy_attack.gd:150; the strip must re-base it (the D-9c row lists chase_probe's arrow stages only). Projectile scene tags stay until D-9c; the star's tag is also read by beam.gd's raycast-exception loop (`is CharacterBody2D` filter) — benign (star body layer 0).
- F-14 — both shots consume on the player BODY pre-reflect (layer 1); the body-height hurtbox will split torso damage from consume → re-key the sweep on PlayerHurtbox when F-14 lands (it already re-parks the reflect stages).
- QA-7 — intervention_light.gd:11 dead `shooter`; intervention.gd:428 instances curse_glyph.tscn (4×) as the phase warning, slow effect riding along; the boss spawners (`stars.gd`, `force_current.gd`, `intervention.gd`) still carry the pre-framework patterns — `"Player"` group read (stars.gd), manual `add_to_group("Enemies")`, `create_timer` await loops, fixed-offset spawns with no `spawn_point_clear`/`aim_line_clear` gating.

### Landed
All 20 plan steps as specified · magic_missile 315 → 308 non-blank · missile_probe 990 lines (gdlint cap 1000). The fix-plan step list is removed here — git history on `qa-autonomy` carries it. Outstanding user-side checks: verify arcane_arrow.tscn's `area_entered` connection and energy_star.tscn's node renames in the editor; playtest the arrow back-hit/torso consume and the_sorceress phase-2 star volley (the scene boot was outside the recorded gate).

## QA-4 — closed 2026-12-06
Audit (9 files) + fixes landed per the recorded plan; 7 findings route (a), 1 parked to D-7 (necromancer summon_sfx — a content choice, outside the delegated default). No behavior change: every routed fix is crash-path hardening or dead-weight removal, and summon caps + panic reflexes ship as-is (2026-10-14 playtest verdict). QA-0 triage consumed here: X-5 → enemy_summon:121; X-1/D-9a — the retreat mention was over-coverage (the state already reads `Global.player`); X-2 — necromancer.tscn's `"Enemies"` root tag is a sanctioned combatant tag. Gates: qa_gate.ps1 (retreat,room_spawn,smoke) — self-heal ok · gdlint every changed file ≤ base (enemy_summon / enemy_retreat / retreat_probe, all 0→0) · probes retreat PASS / room_spawn done / smoke PASSED — retreat + room_spawn headless-boot necromancer.tscn and the summon effect, the scene-edit boot gate · the parse step false-failed on the two Global-referencing files (enemy_retreat.gd, retreat_probe.gd): the recorded instrument artifact, not a regression — the probes compile the same scripts with autoloads live (techContext §Tests). Baselines unchanged (gdlint all-clean preserved; no probe-count baselines recorded for this family). User playtest optional per the plan — no step is feel-affecting.

### Findings
- [M] enemy_summon.gd:121 — the 0.5 s telegraph awaits a tree-owned `SceneTreeTimer`; a summoner freed inside the window (room teardown, restart, quit — kill()'s 0.85 s death animation normally outraces the telegraph, an external free does not) drops the resume into a dead instance → "class instance is gone" error (X-5/X-7 class; QA-2 precedent: the post-await guard cannot run in the fatal case, so :122's `is_instance_valid` check is unreachable exactly when it matters). Routes: (a) state-owned one-shot Timer per telegraph, `timeout` → `_materialize(position, creature)` bound callable + timer self-free (the `_summon_cooldown` / curse_glyph pattern — nothing outlives the node; dead-summoner-cancels kept; materialization timing identical) (b) leave — debug-error-only class. Decision: (a)
- [M] enemy_retreat.gd:108-119 — enter() dereferences the cached `player` unconditionally (`_pick_escape_route` → :223/:308); a null player at entry (`Global.player` re-resolves a freed player to null) crashes enter mid-transition and strands the state — physics_update's :126 guard then holds the body on chase's last velocity (drift). QA-2 closed the identical chase class (connect first so exit()'s unconditional disconnect stays valid, then a null-player bail). Routes: (a) mirror the chase guard after the connect — null player → `transition_to(chase_state)` (chase's own guard terminals the case in idle) (b) leave. Decision: (a)
- [M] tests/retreat_probe.gd:92-93 + 7 rebake settles (:160,:230,:312,:373,:427,:485,:537) — fixed `FRAMES_TO_SETTLE = 5` waits after each `NavBaker.bake` carry the QA-1 flake class: region-to-map registration lands on a later sync frame than the region node's creation, so scorer queries on an empty map false-fail stages (QA-1 observed the identical race at baseline; nav_probe now polls). Routes: (a) port the mesh-readiness poll (`map_get_closest_point` ≤ 2 px at a known on-mesh cell, frame-capped — the nav_probe.gd:113-124 shape) after every bake (b) leave. Decision: (a)
- [L] enemy_summon.gd:4-6,136-137 — doc drift: the flood-fill is described as "bounded by summon_radius, so summons stay in the same room"; the radius (:150) filters only the accepted spawn list — exploration runs the whole connected summonable region, and same-room comes from summonable connectivity (walls), not the radius. Routes: (a) reword the class doc + the function doc (b) leave. Decision: (a)
- [L] necromancer.tscn:243-254 — the Walk animation ships an empty value track (times/values empty, target `Sprite2D:frame`); the real keys live on the frame_coords track. Unique in entities/ (repo grep). Routes: (a) delete the dead track, renumber tracks/1 → tracks/0 (scene text edit) (b) leave. Decision: (a)
- [L] summon_effect.tscn:38 — baked `position = (0, -13)` is unreachable: both consumers (enemy_summon.gd:119 and the Sorceress's shared EnemySummon path via boss_summon.gd) assign `global_position` right after `add_child`, same frame. Routes: (a) drop to the origin — no visual delta, the spawner-owned placement is the only placement (b) keep + document. Decision: (a)
- [L] tests/retreat_probe.gd:29-30 — `const BLOCKER_MASK := 1 << 2` re-declares the Environment bit; both sibling probes alias it (`NavBaker.EXCLUSION_MASK` — nav_probe.gd:35, level_nav_probe.gd:44; QA-1's rename) and QA-3 flagged the same re-declaration class in magic_missile. Routes: (a) alias `NavBaker.EXCLUSION_MASK` (b) keep. Decision: (a)
- [L] necromancer.tscn:449 — `summon_sfx` ships streamless while both summon states wire it (:373,:384) — casts are silent by unfulfilled intent, not a wiring defect: no candidate stream exists anywhere in the scene (unlike QA-2's slime_red explode_sfx, where an authored randomizer sat unassigned). The also-empty attack_sfx matches the archer's shipped-silent precedent. Routes: (a) pick + assign a stream — a content choice, outside the delegated default (b) park to D-7 (the audio design pass). Decision: parked to D-7

### Landed
All 8 plan steps as specified · the fix-plan step list is removed here — git history on `qa-autonomy` carries it · retreat_probe's eight post-bake fixed settles became the nav_probe mesh-readiness poll (+8 "mesh live after bake" assertions; the probe family carries no count baselines). Outstanding user-side checks: none required.

Standing notes (QA-4; no code here):
- X-5 lens result: enemy_retreat carries no tree-owned timer awaits (its flows ride base_enemy's token-guarded animation machinery — QA-2-owned); enemy_summon:121 was the segment's only tree-timer site (fixed above); summon_effect awaits its own child's animation_finished (dies together — safe).
- D-9a — retreat already reads `Global.player`; the row's retreat mention is over-coverage (X-1 recorded the same). The row update belongs to the D-9a batch, not this segment.
- Summon tile scanning + the legacy TileMapLayer walk (`_find_tilemap_layer`) are recorded pending migration (systemPatterns; devPlan W-1 room markers) — verified, not extended.
- the_sorceress.tscn consumes summon_effect.tscn through the shared EnemySummon spawn path — step 5 is invisible to her summons too (same overwrite). Boss-side summon patterns remain QA-7's.

## QA-5 - plan (2026-12-06)

Audit of the 6 segment files complete (Part 1 depth: logic + crash paths with the X-5 exit-safety lens, convention conformance vs systemPatterns/techContext including the z-band ladder, engine fit vs the pinned 4.7.2 class reference, drift + scene hygiene). QA-0 triage consumed here: boss_door.tscn:106 (StaticBody2D mask default vs the siblings' 3) — the recorded baseline exception stands, verified unchanged (act at the boss-arena reseating only); X-3's `"health"` tag (test_room.tscn:149) re-verified consumerless — stays with D-9c per its recorded decision. QA-1's standing note honored: no step touches test_room geometry, door seats, or PassageLink endpoints (level_nav_probe pins ~30 coordinates plus per-door link-reach ≤ 2 px and physics sweeps of every door lane). Route decisions delegated to this card (2026-12-06 standing default): (a) = the local fix, park anything without one. No behavior change: the one code fix is crash-path hardening with observable behavior identical.

### Findings
- [M] door.gd:67 — `_show_warning()` awaits a tree-owned `SceneTreeTimer` (1.0 s locked-flash window); a door freed inside the window (room teardown — scene change, restart, quit) drops the resume into a freed instance → "class instance is gone" error in debug/headless (X-5/X-7 class; QA-2/QA-3/QA-4 precedent: a post-await guard cannot run in the fatal case). Not exercised by any probe (level_nav opens doors through the animation directly; the doorway battery's door_red carries no lock). Routes: (a) `get_tree().create_timer(MESSAGE_TIME).timeout.connect(_restore_prompt.bind(prompt))` — bound method, connection dropped on free (energy_star.gd:18 / the QA-3 curse_glyph fix); timing semantics identical, including the first window truncating a re-flash (b) leave — debug-error-only class. Decision: (a)
- [L] door.gd:63-72 + chest.gd:66-75 — `_show_warning` is duplicated verbatim across the two scripts (constants included: `MESSAGE_TIME`, `LOCKED_PROMPT`), both on the same tree-timer await; the pair are `InteractionManager.refresh_prompt()`'s only consumers. Routes: (a) dedupe now into a shared helper (touches chest.gd — QA-9's file — and interactable.gd — QA-8's) (b) park to QA-X: both segments land the identical local X-5 conversion and QA-X dedupes the converged twins (X-8 precedent). Decision: parked to QA-X — X-9 (§Cross-cutting); QA-9 lands the chest-side twin (standing note)
- [L] door.gd:12,49-56 — a `LockType.BOSS_KEY` failure flashes `LOCKED_PROMPT` ("You Need a Key To Open!") — the wrong item for a boss-key door (productContext: a dedicated boss key gates each arena). Latent today: boss_door.tscn has no instantiation site (orphan pending the arena). Routes: (a) a per-lock message constant selected by `lock_type` — a user-visible string choice (b) park to R-42 — the boss-door package (pre-standard geometry + message) reseats with the arena. Decision: parked to R-42 (content choice — the QA-4 summon_sfx precedent); recorded on the R-42 row in step 4
- [L] door.gd:22-23 — the passage_link doc qualifier "only the openable door scenes ship one" is a vestige of the removed door roster (63bfff2); all three shipped scenes carry a PassageLink. Routes: (a) reword to the current roster — every scene ships one, the guard tolerates a linkless door (b) leave. Decision: (a)
- [M] systemPatterns.md:145 — the door-geometry row drifted from the scenes it standardizes: the interaction offset (0, −2) is door_red's alone — door_key ships (0, −3) as authored art-centering on the key sheet (634a8b3 "match the key door to the red door") — and the PassageLink endpoints are transposed ((−25, 0)/(17, 0) vs both scenes' (0, −25)/(0, 17); the recorded pairs would run along the slab, not across the doorway, so an author copying the row gets a dead link). Routes: (a) rewrite the row to current truth (b) align door_key to (0, −2) and fix the doc anyway. Decision: (a) — the 1 px sibling delta is authored, not drift
- [L] devPlan.md:38 — R-42 still carries "remove `Global.door` flag coupling"; no `door` reference remains in global.gd or any script (the coupling left with the R-24 door-flow removal) — a stale clause that sends the future implementer hunting. Routes: (a) drop the clause; record the parked boss-door message (finding above) on the row (b) leave. Decision: (a)
- [L] test_room.tscn:91-93,117-121 — hand-placement drift: DoorRed3 rotation 1.5714059 (≈0.035° off square) at y 96.00001, wall shackle/torch rotations 0.5–2.1° off their snap axes, and the "…UnlitWest" candlesticks seated north/south of the room. Routes: (a) normalize transforms + rename nodes (b) leave — editor-authored placement, sub-visible deltas, zero functional effect (probe sweeps pass as-is). Decision: parked — editor-owned hand placement (godot-collaboration precedence) in a probe-pinned room; any normalization belongs to the R-40 room-block pass

Clean: obstacle_outline.gd (gdlint 0; engine fit verified against the pinned 4.7.2 reference — `TileMapLayer.changed` exists and covers cell/property/TileSet changes, and CanvasItem sanctions draw_* from "methods connected to the [signal draw] signal"; the reference's "may be emitted very often… consider delaying" note is a scale advisory, inapplicable at the reference room's 18-cell layer). gdlint: door.gd clean at baseline. z-bands: consistent with the documented ladder in all 6 files (Floor −1 · Walls/Decals/Obstacles 0 · Overhead 10 · doors 0; outline mirrors inherit the Obstacles layer's 0 behind the parent) — X-4's codification stays at QA-X. boss_door.tscn: orphan by design — no instantiation site until the arena (R-42/W-5); its pre-standard geometry is the recorded exception.

### Fix plan
1. door.gd:63-72 — replace the tree-timer await with a bound-callable connection: `_show_warning()` keeps the capture + flash and ends with `get_tree().create_timer(MESSAGE_TIME).timeout.connect(_restore_prompt.bind(prompt))`; new private `_restore_prompt(prompt: String)` carries the existing re-flash guard and the restore + `InteractionManager.refresh_prompt()`. Timing semantics identical (the first window still truncates a re-flash — preserved, not introduced).
2. door.gd:22-24 — reword the passage_link doc comment to the current roster (every shipped door scene carries one; the guard tolerates a linkless door).
3. systemPatterns.md:145 — rewrite the "Door key geometry" row to current truth: door_red interaction 20×26 @ (0, −2); door_key @ (0, −3), authored art-centering on the key sheet — not drift; both slab 16×6 @ (0, −3) on Environment 4/mask 3; `PassageLink` on the origin, endpoints (0, −25)/(0, 17); sprites art-centered.
4. devPlan.md:38 (R-42 row) — drop the stale `Global.door` clause; note that the boss-door package reseats here (pre-standard geometry per systemPatterns; the BOSS_KEY locked message reads "a Key" — door.gd:12).
5. Gates — gdlint on the touched .gd (door.gd; baseline clean), then:
   powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Silent\Documents\Code\John-Dungeon-qa\qa_gate.ps1" -BaseRef qa-autonomy -Probes level_nav,scene,smoke
   level_nav boots test_room with all three door scenes headlessly (the segment's own probe — door geometry and link reach are its pinned facts); smoke adds the regression suite. Expected instrument artifact: the parse step false-fails on door.gd (`Global` reference — techContext §Tests); the probes are the compile authority. No step is feel-affecting (crash-path hardening + docs); user playtest optional.

Standing notes (QA-5; no code here):
- QA-9 — chest.gd:70 carries the identical tree-timer await; land the same bound-callable conversion there so X-9 dedupes identical twins.
- R-42 — boss_door.tscn is uninstantiated; its pre-standard geometry (systemPatterns exception) and the BOSS_KEY message reseat with the arena.

## Cross-cutting findings (parked → resolved in QA-X)
- X-1 [M] D-9a gap — enemy_idle.gd:31 reads the `"Player"` group (the plan names chase/pounce/retreat only); its cached ref also never re-resolves after a player free. Routes: (a) extend D-9a scope, migrate in batch (b) migrate now in QA-0. Decision: (a) — D-9a row updated in devPlan
- X-2 [M] D-9c scope — `"Enemies"` also tags 6 combatant roots (the_sorceress + 5 enemy .tscn roots); chase/missile/retreat/room_spawn probes consume the tag. Routes: (a) extend the D-9c strip + update probes (b) sanction combatant-root tags, strip only projectile/boss-script sites. Decision: (b) — D-9c row updated in devPlan
- X-3 [L] D-9c confirm — `"health"` tag (test_room.tscn:149 HeartBar) has no consumer; main_scene wires the node path directly. Routes: (a) strip with D-9c (b) keep. Decision: (a)
- X-4 [L] z-ladder (0 floor / 3 entities / 4 projectiles / 10 overhead) consistent repo-wide but uncoded. Routes: (a) codify in systemPatterns at QA-X (b) leave tribal. Decision: (a)
- X-5 [M] create_timer awaits in state scripts (25 sites; explicit guards in 7 files) — per-segment exit-safety verification is a standing checklist item. Routes: (a) fold into each segment's checklist (QA-2/3/6/7/9) (b) dedicated pass at QA-X. Decision: (a)
- X-6 [L] probe harness duplication — `_check`/`_tee` helpers in 8 probe scripts; the nav walker harness (`_walk_the_route`/`_walk_route`, stall gates, `WALKER_*` consts) duplicated across nav_probe/level_nav_probe. QA-1 decision (2026-10-15): park to QA-T — one consolidation design for the whole 16-script family beats a 2-of-8 local fix; a new shared file would also grow the closed set (appendix updates then). Routes: (a) shared probe base/util at QA-T (b) keep probes self-contained, codify the pattern. Decision: parked to QA-T (QA-1, 2026-10-15); consolidation shape decided at QA-T
- X-7 [L] ui/main_scene.gd:39-42 — `_bake_nav()` awaits 2 physics frames unguarded; scene teardown inside the window logs a freed-instance resume error (X-5 family, outside the 25 state-script sites). Found during QA-1; file is QA-8's. Routes: (a) `is_inside_tree` guard after the awaits (fix at QA-8) (b) accept — the main-scene chain is persistent. Decision: —
- X-8 [L] reflectable-projectile boilerplate duplicated across arcane_arrow.gd / magic_missile.gd (retint + cursor relaunch in `reflect()`, volley retire/arrival telemetry, `_exit_tree` bookkeeping — ~15 lines each; QA-3 found it). Routes: (a) `ReflectableProjectile` base class at QA-X (−≈ 12 lines net; +1 file → appendix 170→171) (b) keep the two scripts self-contained. Decision: parked to QA-X (QA-3, 2026-12-06); shape decided at QA-X
- X-9 [L] Locked-prompt flash duplicated — door.gd:63-72 ≡ chest.gd:66-75 (`_show_warning` + `MESSAGE_TIME`/`LOCKED_PROMPT`, both on tree-timer awaits until their segments land the X-5 conversion; QA-5 found it). Routes: (a) `Interactable.flash_prompt(message, seconds)` at QA-X — door/chest shrink to one call (interactable.gd is QA-8's file) (b) keep the two self-contained. Decision: parked to QA-X (QA-5, 2026-12-06); shape decided at QA-X

## Per-file assignment — must always sum to 170/170 (Lookback re-verifies)

### QA-1 — Nav foundation — 6
- `systems/nav/nav_baker.gd` (1)
- `tests/`: nav_probe.gd/.tscn, level_nav_probe.gd/.tscn, scene_probe.gd (5)

### QA-2 — Enemy movement/combat states — 24
- `entities/enemies/`: base_enemy.gd, contact_hitbox.gd, hitbox.gd, hurtbox.gd (4)
- `entities/enemies/states/`: enemy_attack.gd, enemy_chase.gd, enemy_hurt.gd, enemy_idle.gd, enemy_pounce.gd, enemy_stun.gd (6)
- `entities/enemies/` scenes: arcane_archer/arcane_archer.tscn, flail_skeleton/flail_skeleton.tscn, slime_green/slime_green.tscn, slime_red/slime_red.gd/.tscn (5)
- `assets/effects/on_hit_flash.gdshader` (1)
- `tests/`: chase_probe.gd/.tscn, chase_probe_corners.gd, chase_probe_doorway.gd, chase_probe_flicker.gd, chase_probe_press.gd, slime_contact_probe.gd/.tscn (8)

### QA-3 — Projectiles & reflect — 16
- `entities/projectiles/`: arcane_arrow, bomb, curse_glyph, energy_star, force_wave, magic_missile (each .gd/.tscn = 12), volley_report.gd (13)
- `entities/player/player_combat.gd` (1)
- `tests/`: missile_probe.gd/.tscn (2)

### QA-4 — Necromancer & summon loop — 9
- `entities/enemies/`: necromancer/necromancer.tscn, states/enemy_retreat.gd, states/enemy_summon.gd (3)
- `entities/projectiles/`: summon_effect.gd/.tscn (2)
- `tests/`: retreat_probe.gd/.tscn, room_spawn_probe.gd/.tscn (4)

### QA-5 — Doors, z-bands, level scenes — 6
- `levels/`: obstacle_outline.gd, test_room.tscn (2)
- `entities/interactables/doors/`: door.gd, boss_door.tscn, door_key.tscn, door_red.tscn (4)

### QA-6 — Player subsystem — 17
- `entities/player/`: camera_2d.gd, character.gd/.tscn, player_animation.gd, player_hurtbox.gd, player_inventory.gd, player_movement.gd, player_progress.gd, shield.gd/.tscn, weapon.gd/.tscn (12)
- `entities/player/states/`: player_attack.gd, player_block.gd, player_dash.gd, player_dead.gd, player_move.gd (5)

### QA-7 — Boss: Sorceress — 17
- `entities/boss/the_sorceress/`: beam.gd, boss_stagger.gd, boss_summon.gd, cast.gd, curse.gd, engage.gd, force_current.gd, intervention.gd, magic_missile.gd, melee.gd, slide_away.gd, slide_into.gd, stars.gd, the_sorceress.gd/.tscn (15)
- `entities/projectiles/`: intervention_light.gd/.tscn (2)

### QA-8 — Systems & UI — 40
- `systems/dialogue/`: blacksmith.tres, boss_taunt_sorceress.tres, dialogue_data.gd, dialogue_stage.gd, npc_dialog.gd/.tscn, potion_seller.tres, tutorial.tres (8)
- `systems/global/global.gd` (1)
- `systems/interaction/`: interactable.gd/.tscn, interaction_manager.gd/.tscn (4)
- `systems/loot/`: loot_table.gd, loot_table_tier_1.tres (2)
- `systems/state_core/`: state.gd, state_control.gd (2)
- `systems/shop/`: altar_shop.tres, blacksmith_shop.tres, potion_shop.tres, shop.gd/.tscn, shop_card.gd/.tscn, shop_data.gd, shop_item.gd, items/bomb_item.gd, items/max_hp_item.gd, items/potion_item.gd, items/sword_upgrade_item.gd (13)
- `ui/`: heart.gd/.tscn, heart_bar.gd/.tscn, item_box.tscn, item_hud.gd/.tscn, main_menu.gd/.tscn, main_scene.gd (10)

### QA-9 — Pickups, interactables, NPCs, props — 31
- `entities/interactables/altar/`: altar.gd/.tscn (2)
- `entities/interactables/chests/`: chest.gd, chest.tscn, chest_no_key.tscn (3)
- `entities/interactables/pickups/`: boss_key.gd/.tscn, coin.gd/.tscn, key.gd/.tscn, pickup.gd/.tscn, pickup_item.gd, potion.gd/.tscn (11)
- `entities/npcs/`: blacksmith.tscn, npc.gd, potion_seller.tscn, tutorial_npc.tscn (4)
- `entities/props/`: candlestick.tscn, candlestick_2.tscn, candlestick_2_unlit.tscn, candlestick_unlit.tscn, side_torch.tscn, wall_shackle.tscn, wall_shackle_2.tscn, wall_torch.tscn, wall_torch_unlit.tscn (9)
- `tests/`: obstacle_bounce_probe.gd/.tscn (2)

### QA-T — Test-suite core — 4
- `tests/`: interaction_smoke.gd/.tscn, stub_player.gd, stub_player_body.gd (4)

**Total: 6+24+16+9+6+17+17+40+31+4 = 170** · QA-0/QA-X own no exclusive files (cross-cutting sweeps).

