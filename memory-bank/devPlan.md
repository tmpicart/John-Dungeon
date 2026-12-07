# Development Plan — Task Backlog
> **Purpose:** The ordered feature task list and open-decisions register; shipped entries move to `progress.md`. Sizes (F-/R-/D-9 tables): S = one sitting, no playtest · M = one session incl. playtest/probe · L = multi-session or blocked.
## Open Decisions
| Topic | Status | Next look |
|---|---|---|
| Aim controller model | Decided: direction input; the lock is the missile's cone-seek (no reticle) | Revisit at F-3 (straight-launch reflect) |
| Archer whiff repositioning | Ships OFF by default | F-2 dedicated look — F-1 closed with no archer read |
| Necromancer fires from bad spots | Resolved: arrival-satisfied whiff gate + EnemyReposition + panic reflexes shipped (cd7473a..2260066) | Tuning continues via scene exports |

Resolved 2026-10-13 decisions landed in owning docs: aim → systemPatterns; wand/potion → productContext + S-5/S-6 rows; S-2 → its row; unknown assets → ASSETS.md (closed as-is).

Quality audit — whole codebase, one segment at a time (audit → plan → fix per segment): `quality-audit.md`.

## Combat feel & verdicts — F-
| ID | Sz | Task | Notes |
|---|---|---|---|
| F-2 | S | Archer whiff-flip decision | Enable or keep OFF the archer whiff-repositioning default; awaits a dedicated archer look — F-1 closed with no archer read |
| F-3 | L | Straight-launch reflect | Alternative to the aim-locked arcing reflect; revisit the aim-controller decision here |
| F-4 | S | Hit feedback pass | On-hit flash duration/timeout up across the board; hit-stop/frame-freeze tuning; damage-scaled shake down, time-freeze up; camera_2d.gd:43 frame_freeze scales Engine.time_scale linearly — the dmg*2 death call is 1.0× (no freeze) at 1 damage and a 2× speed-up for a 2-damage death; the freeze curve is decided here (QA-6) |
| F-5 | M | Stun collision-off | Stunned enemies drop attack hitbox + body collision — they stop eating projectiles and the player phases through (anti-crowding) |
| F-6 | S | Flail skeleton scale | Scale back down (early-development enlargement) |
| F-7 | M | Knockback | Enemy knockback via the knockback-ready damage signature; player knockback evaluation |
| F-8 | M | Coin feel + enemy drops | Pickup magnetism, drop arcs; enemies drop coins/loot |
| F-9 | M | Death/restart flow | Restart prompt/option on player death |
| F-10 | S | Boss pacing | Inter-attack cooldowns, magic missile lifetime |
| F-11 | M | Volley light cost | Projectile PointLight2D burst render cost during volleys |
| F-12 | S | Code-comment sweep | 6 pre-rework comment sites → current-behavior voice: enemy_summon.gd:161,199; player_attack.gd:5; player_block.gd:5; max_hp_item.gd:5; player_movement.gd:4; dedupe the doubled R-40-debt note — absorbed into the quality audit (QA-1/QA-4/QA-6) |
| F-13 | M | Contact damage perspective geometry | PARKED pending F-14: redo the green-slime contact surface (→ body-height capsule, house convention "feet circles move, body shapes hurt"; slime_contact probe re-park rides along) against a conformant player — enemy-side reach compensation cannot bridge the dead zone its lifted body circle manufactures |
| F-14 | M/L | Player perspective geometry + debug palette | Player conforms to the house convention: feet circle r4 @ origin (body circle lifted (0,−2)); body-height capsule hurtbox (round movement-twin now); palette standard hit=red / hurt=green / collision=blue across combat surfaces (outliers: player hurtbox red, weapon + flail-Attack2 pink, archer alpha 0.09); re-park slime_contact + missile reflect stages; unpark F-13; palette row → systemPatterns |
## Frameworks — R- room blocks & descent · D-9 group retirement
D-9 convention (Godot docs + Game Programming Patterns "Service Locator"): `Global.player` at point of use — the `"Player"` group stays private to `global.gd`; physics-contact identity uses collision-layer bits; groups are broadcast/tagging only.
| ID | Sz | Task | Notes |
|---|---|---|---|
| R-40a | M | Layer-stack standard | `TileMapLayer`-only stack + shared navigation; `test_room.tscn` is the reference stack |
| R-40b | M | Room-block anatomy | Door anchors, spawn markers, HUD at level root |
| R-40c | L | Descent room-type templates | Combat / treasure / shop / hallway / duel / gate authored on `custom_dungeon.tres` (16px atoms + patterns) |
| R-41 | L | Tier-1 vertical slice | Hand-assemble the first descent tier from standardized blocks — combat rooms + gate level + arena — proving the standard before the generator exists |
| R-42 | M | Boss arena encounter flow | Trigger, lock/unlock, victory handling; per-arena death checkpoints; the boss-door package reseats here — pre-standard geometry per systemPatterns; the BOSS_KEY locked message reads "a Key" (door.gd:12) |
| R-43 | S | Per-size-class nav maps | When B-1 lands or the first body >8 px wide ships; today's discs (5.88–7.14 px) fit one map (`AGENT_RADIUS := 7.0`) |
| R-44 | S | Width-cast aim query | `cast_motion` ignores already-overlapping shapes — pair with an origin `intersect_shape` / center-ray guard |
| R-45 | M | Const-derivation pass | Runtime-derive cell-size/roster/projectile constants; per-entity values become exports |
| R-46 | S | Tileset nav-polygon cleanup | Delete the dead painted nav polygons from `custom_dungeon.tres` (runtime bakes instead); optional bake debug draw |
| D-10 | — | Enemy brain split threshold | Single shared state tree until an enemy-count/perf threshold justifies splitting chase/attack off |
| D-9a | M | `Global.player` migration | Enemy states remaining: idle (QA-0 X-1) + pounce (its `enter()` reads the group); chase/retreat (QA-2/QA-4) and the boss states (QA-7) are migrated |
| D-9c | M | Vestigial tag strip | `"Enemies"` strip = 4 projectile scene tags + the boss-spawn `add_to_group` sites were stripped at QA-7 (no production reader); combatant-root tags stay (beam + retreat_probe's stray-summon sweep consume — QA-0 X-2); the `enemy_attack.gd:148` volley tag is consumerless since QA-T re-based the probe ledgers on `current_scene` children diffs — strips with the rest; `"health"` confirmed consumerless — strip; keep smoke stubs' `"Player"` |
## Content tracks — S- systems · E- enemies · W- descent slices · B- bosses
Variants = new/modified attack + additional effects (S-2 when unparked) + shading — not config-only tints. Build order: S-1 → E-1 → S-4 → S-3 → S-5 → S-6 → S-7 (S-2 parked).
| ID | Task | Notes |
|---|---|---|
| S-1 | Hue-shift shader | Shared material, per-scene hue param — blue/yellow slimes + elite tints (see techContext) |
| S-2 | Status-effect framework | PARKED; unparks just-in-time at its first consumer (first variant or wand-effect task); application API, ticking, feedback, cleanse synergy |
| S-3 | Stamina + action cancels | Chunk-costed rolls; mutual cancels roll ⇄ attack ⇄ block with hitbox hygiene; upgradeable; stamina HUD (design: productContext "Gear intent") |
| S-4 | Armor | Blacksmith purchase, HUD icon; absorb semantics per productContext "Gear intent" |
| S-5 | Loadout slots + potion belt | Unified slots per productContext "Gear intent"; owned potion collection (typed belt) + cycle input, binding decided here; HUD |
| S-6 | Wand secondary fire | Player-owned projectile (PlayerHitbox conventions); tiers + shop item; HUD icon; owned wand collection + cycle input, binding decided here; art: check `assets/items/weapons.png` first |
| S-7 | Death VFX variety | Per-family particle colors/flash/tweens — no new frames |
| E-1 | Lesser skelly | Sheet pick pending; doubles as the player summon (see D-5) |
| E-2 | Blue slime | S-1; new attack/effect |
| E-3 | Lesser skelly variant | |
| E-4 | Flail skelly variant | |
| E-5 | Archer variant | |
| E-6 | Yellow slime | S-1 |
| E-7 | Lesser skelly variant 2 | |
| E-8 | Necromancer variant | |
| W-1 | `TierProfile` resource + `(tier, depth)` run state | Absorbed R-43: `EnemyData` metadata + spawn markers (room markers supersede EnemySummon tile scanning) |
| W-2 | Room-type library from R-40 blocks | Combat / treasure / shop / hallway / duel / gate |
| W-3 | Level graph generator | Seeded; key-conservation + reachability validation |
| W-4 | Budget spawner | EnemyData costs, tier-gated pools, marker placement |
| W-5 | Gate flow | Key pity, gate levels, arena entry, per-arena checkpoints |
| W-6 | Per-tier loot tables + shop stock tiering | |
| W-7 | Post-victory endless | Frozen dials, full pool |
| W-8 | Knight roaming + duel-room spawn rules | Art pending |
| B-1 | Slime King | Scaled slime art, split mechanic |
| B-2 | Skeleton Lord | AstroBob sheet |
| B-3 | Archer King | AstroBob sheet |
| B-4 | Nightborne | Art to be sourced — intake |
| B-5 | Sorceress finale polish + rift passage | QA-7 parked: boss-spawner framework conformity — fixed-offset volleys without `spawn_point_clear`/`aim_line_clear` gating (missile muzzles, force waves, melee spread, stars, intervention light), beam damage routed through `player.combat` directly, the 4× curse-glyph phase warning carrying the slow effect; the Cast aim ray is wall-blind by design |
| B-6 | Deity | 3-phase, cosmic arena; art to be sourced — intake |
| D-3 | Dialogue & world content | More DialogueData stages/NPCs on the shipped resource format; Sorceress boss intro (dormancy + door flow removed in R-24); Knight taunt stages (escalating per tier via PlayerProgress flags) + deity summoning beat |
| D-5 | Ally summons | Summonable allies fighting alongside the player (faction/targeting groundwork from the state-core/enemy frameworks); likely reuses E-1's lesser-skelly sheet — pick art serving both roles |
| D-7 | Audio | Complete sound and music design pass; player walk_sfx (character.tscn:790) is an empty, unplayed footsteps slot — wire it with a stream or delete it (QA-6); necromancer summon_sfx (necromancer.tscn:437) is streamless while both summon states wire it — pick a stream or drop the wiring (QA-4) |
| D-8 | Lighting & VFX | Item glows, projectile light budget, room mood lighting (boss-key glow explored and shelved 2026-09-06) |