# Tech Context — Engine & Environment

> **Purpose:** Engine facts and environment configuration.

## Engine
- Godot **4.7.2 stable** (win64), Forward Plus renderer, GDScript
- **Engine hazard (4.7.2):** editor saves omit `PackedStringArray`/`StringName` property values on scripted sub-resources in `.tres` — they silently revert to script defaults
- The headless engine `ResourceSaver` is unaffected; the smoke suite's "shipped dialogue playable" canary guards this
- Author shipped resource data with `String`/`Array[String]`/`int`/`Texture` fields (the ShopData pattern)
- **Editor hazard (script cache):** a stale editor script cache strips unknown exported properties on save — restart the editor after agent-side disk edits
- `self_modulate` cannot hue-shift — recoloring needs a shader (slime colors, elite tints; planned hue-rotation shader)
- **Loader quirk (4.7):** bare sibling `NodePath`s in `.tscn` load as null — sibling references must be `../`-prefixed (typed state refs rely on this)
- `AnimationPlayer.pause()` holds the current frame (applies no track values)
- `AnimationPlayer.stop()` seeks to frame 0 and applies first-frame keys immediately — why mid-signal `stop()` is banned (systemPatterns interrupts)
- Editor path (VS Code setting): `c:\Users\Silent\Documents\Code\Godot_v4.7.2-stable_win64.exe`
- Linting/formatting: `gdlint` / `gdformat` (gdtoolkit 4.5 via pip; config `gdlintrc`) — verification gate per `.clinerules/code-style.md`
- Display: 1920×1080, `canvas_items` stretch mode, nearest texture filter (pixel art)
- Main scene chain: `ui/main_menu.tscn` → `levels/test_room.tscn` (official test room)

## Autoloads
| Name | Path | Role |
|---|---|---|
| `Global` | `systems/global/global.gd` | player reference (property-backed; re-resolves freed/missing refs), `Direction` enum |
| `InteractionManager` | `systems/interaction/interaction_manager.tscn` | interaction registry + binding-derived "…" prompt (screen-space layer; world anchor projected per frame) |

## Physics Layers
| # | Name | # | Name |
|---|---|---|---|
| 1 | Player | 6 | PlayerHitbox |
| 2 | Enemies | 7 | PlayerHurtbox |
| 3 | Environment | 8 | EnemyHitbox |
| 4 | Pickups | 9 | EnemyHurtbox |
| 5 | Interactables | 10 | NPC |

Render layers 1–2: Player, Enemies.

## Layer consumers (verified 2026-09-30)
| Consumer | Mask | Role |
|---|---|---|
| Bodies (player/enemies) | Environment = layer 3, `1 << 2` | walls/props solid; NPC foot bodies sit on bit 3 too |
| Aim gate | `AIM_BLOCKING_MASK := 1 << 2` (`base_enemy.gd`) | the only blocking geometry for attack decisions |
| Arrow flight | mask 5 = bits 1+3 | a blocking player passes; Environment ends flight |
| Nav bake | `EXCLUSION_MASK := 1 << 2` (`nav_baker.gd`) | Environment cells carved from the baked navmesh |
| Reflected arrow | layer bit 6, mask bits 2+3 | retagged player-owned projectile |
| Summon occupancy | mask 23 = bits 1,2,3,5 | spawn placement guard |

Unwalkable ≠ solid: carve nav without collision (water/pits) by adding the layer name to `BLOCKER_LAYER_NAMES`; never reuse the Environment bit — water that must block the player gets its own bit.

## Input Map
`right/left/up/down` (WASD) · `attack` (LMB) · `block` (RMB) · `dash` (Space) · `interact` (E, physical) · `bomb` (Q) · `potion` (Shift) · `quit` (Esc — also closes modals)

> `interact` is the single interaction action — the old `pickup`/`Interact` pair is consolidated into it; controller support later = adding an event to the action. Prompts derive their key label from this binding.

## Engine facts (4.7.2 — navigation & physics)
- `PhysicsDirectSpaceState2D.intersect_ray` returns a single Dictionary (empty when clear) — not an array.
- `NavigationAgent2D.get_next_path_position()` must be called every physics frame, finished path or not — the agent's internal path state stalls otherwise.
- `NavigationAgent2D.velocity_computed` emits continuously while avoidance is enabled; connect/disconnect it per owning state.
- A hidden TileMapLayer stops updating its nav internals — hide baked nav layers via `modulate.a = 0`, not `visible = false`.
- `simplify_path` corrupts tight-cover routes (corner cuts through blocked cells); leave simplification off for tile navmeshes.
- Tile-navmesh paths hug cell boundaries (zero clearance).
- Obstacle tilesets can carry polygons overhanging past their cell.
- Followers need half-cell margin (steer through walkable-verified cell centers) or slide-or-crash handling.
- `local_to_map` floors boundary points into the +x/+y cell — verify the snapped cell against the layer (`get_cell_tile_data(cell) != null`).
- A proximity waypoint window smaller than speed/turn-rate orbits; advance waypoints by projection past their plane.
- Long/forward-offset Area2D hitboxes detect walls early — keep damage hitboxes centered and small; let the body handle geometry.
- NavigationAgent2D's internal cursor only advances when the follower approaches the cursor point — custom anchors require owning the raw `get_current_navigation_path()` list.
- GDScript lambdas capture by value at creation; a freed captured object passes `null` and logs a capture error per call — poll freed lifetimes via `get_instance_id()` + `instance_from_id()`.
- Typed parameters reject freed objects at the call boundary — guard with `is_instance_valid` at the call site on the value itself (short-circuit first); a callee-side guard never runs.
- Headless probes must drive physics by frame count (tick-based assertions), not wall-clock waits.
- Probe homing locks sit downrange past the assert stop: a lock on the flight line gets overshot and lerp_angle's wrap turns the return into an orbit.
- Headless engine runs on this machine: `Start-Process -FilePath <engine> -ArgumentList ... -Wait -PassThru` to capture exit codes and redirected output.
- `NavigationPolygon.agent_radius` erodes the baked surface — enemy discs run 5.88–7.14 px, inside `AGENT_RADIUS := 7.0` with 2 px slack in 16-px doorways.
- Region-to-map registration lands on a later sync frame than the region node's creation — queries before it see an empty map; probes poll `map_get_closest_point` (≤ 2 px at a known on-mesh point, frame-capped) instead of fixed frame waits. Physics twin: TileMapLayer collision quadrants also register a few frames after tree entry — poll a point query against known tile collision before asserting (obstacle_bounce_probe.gd:40-46).
- `NavigationAgent2D.radius` is avoidance-only and does not affect pathfinding.
- `Area2D.get_overlapping_areas()` pair cache can sit empty while shapes still overlap after runtime collision-layer toggles on the player body (i-frames) — stationary overlap re-creates no pair; level-triggered re-drive must read live geometry via `intersect_shape` (contact_hitbox pattern).
- Freezing a state machine (`set_physics_process(false)`) does not stop body motion — `BaseEnemy._physics_process` integrates `velocity` itself; probes pinning an enemy must zero velocity and freeze body physics too.
- 4.7.2 analyzer: a script override whose parameter count differs from its parent's is a Parse Error ("The function signature doesn't match the parent"); `--check-only --script` catches it (QA-7: the_sorceress.gd:79).
- `AnimationPlayer.play()` with a new name on a paused player starts that animation at 0; `play()` applies no track values until the player is next processed.
- A hard-native-typed var resolves ANY member at runtime, native or script — a `Node`-typed `global_position` passes `--check-only` (QA-9 scratch scripts).

## Tests
- `tests/interaction_smoke.tscn` — headless regression suite (66 assertions; exit 0 = pass): interaction framework, dialogue stage flow, shipped-resource canary, prompt anchoring + tracking. Run: `Godot --headless --path . res://tests/interaction_smoke.tscn`
- Headless probes (manual diagnostics; the result txt files are the record, gitignored): nav_probe (bake invariants), level_nav_probe (room walk matrix + door-link archway sweeps), chase_probe (staging/chase/attack/walk-flip), retreat_probe (corner + standoff + panic reflex + pocket cadence + summon-cap clamp/bounce/slot-release), scene_probe (scene staging audit), obstacle_bounce_probe (scatter settles on free ground over obstacle bricks)
- `tests/missile_probe.tscn` — hybrid missile routing suite (18 stages, 57 checks; exit 0 = pass): contact kill, cover rounding, drift repath, through-wall/buried/band spawn gating, width-aware exit gate, whiff-gate verdicts, reflect pairing (torso consume, shin graze, blocked back-hit, contact-flush parry — missile + arrow), cone-seek set (empty settle, acquisition, exclusion, lock release, around-cover trick)
- gdlint baseline: repo-wide clean (2026-12-06 — the last area, `entities/player` 28, resolved at QA-6; full-tree run verified)
- QA gate `C:\Users\Silent\Documents\Code\John-Dungeon-qa\qa_gate.ps1` (external folder; every QA-audit FIX card's plan records its command; scheduled for removal when the QA program completes) — run from a project root or task worktree: `powershell -NoProfile -ExecutionPolicy Bypass -File <path> -Probes <list> [-BaseRef <ref>]`; gates in order: worktree self-heal → gdlint (no new findings vs `-BaseRef` per changed `.gd`; new files clean) → `--headless --check-only` per changed file → headless probe scenes by exit code
- QA gate probe aliases: smoke, missile, nav, level_nav, scene, chase, retreat, room_spawn, slime, obstacle (`all` = every probe) · logs `%TEMP%\john-dungeon-qa-gate\<root>-<time>\` · exit 0 = green, 1 = gate failed, 2 = script could not run
- QA gate worktree self-heal: copies missing gitignored `assets/` + `.godot/` overlay from the main checkout, never tracked files — fresh task worktrees cannot boot scenes without it (code-only repo)
- QA gate parse-step caveat: `--check-only --script` does not resolve autoload singletons — any changed `.gd` referencing `Global` false-fails ("Identifier not found: Global"); proven on an unchanged file (enemy_attack.gd, QA-3). The probe scenes compile the same scripts with autoloads live — probes are the compile authority for those files. `--script` instruments must also defer scene loads past the first `process_frame` — autoloads register after the instrument's `_init`, so an earlier load errors and never reaches `quit()` (QA-9 instrument notes).
- QA gate class-cache caveat: a new global `class_name` is absent from the self-healed `.godot` global-class cache (the overlay predates the class) until a headless `--import` re-scan registers it — until then the parse step fails the class's dependents with "Could not find type" (QA-7).
- QA gate self-heal caveat: it fires only when the worktree's `.godot` is empty — a hand-run `--import` beforehand silently disables it, and missing imported textures then break asset-loading probes (symptom: preloads fail / dep compiles fail at scene boot) (QA-T).

## Repository
- Remote: `https://github.com/tmpicart/John-Dungeon.git`, branch `master`
- CI: none by decision (2026-10-04) — the lint-only action (`Scony/godot-gdscript-toolkit`) is a 5-minute add once the gdlint baseline is repo-wide clean; test CI is blocked by the code-only asset policy (scene-booting probes need assets on disk)
- `.gitattributes`: `* text=auto eol=lf` · `.gitignore`: `.godot/`, `*.tmp`, `*~`, `.vscode/`, plus the asset policy block (`/assets/*` with whitelists — see `ASSETS.md`)
- Asset policy: code-only repo (manifest + whitelist: `ASSETS.md`); asset blobs purged from history 2026-09-08
- Original-game baseline: `D:\Godot_Games\John Dungeon Guy.pck` (4.2.2 export, 699 entries / 387 real paths) and `John-Dungeon-assets-backup-20260908\` beside the repo — PCK v2 directory: count u32 @0x60 after 16 reserved u32s; entries = u32 len + path + 36 B (offset, size, md5, flags)
- `.uid` sidecar files are tracked (Godot 4.4+); always move them together with their script/scene
- Godot upgrades rewrite `.import` sidecars with new importer metadata — a normal one-time migration (commit procedure: `memory-bank/commit-protocol.md`)
