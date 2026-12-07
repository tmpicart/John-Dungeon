extends Node

## Headless regression probe for the desire-based EnemyRetreat. Run:
## Godot_v4.7.2-stable_win64.exe --headless --path . res://tests/retreat_probe.tscn
## Exits 0 on pass, 1 on failure. Real enemy scenes are driven through their
## state machines against a stub player body on a synthetic baked room. The
## stages cover open-field kiting (flight opens distance under pressure and
## exits through comfort instead of the hard cap), cornered geometry (a
## dead-end corridor leaves no qualifying escape route, so the archer
## disengages into the chase suppression latch and fights instead of
## grinding the back wall), obstacle-backed flight (a wall at the archer's
## back keeps the flight local — hop to comfort or cornered stand, never
## a tour — with the width-aware aim gate and attack facing pinned against
## the same wall), and the necromancer hit-triggered retreat. The firing
## stages cover outcome-gated repositioning (an overhang buries the
## necromancer's volley band, the chase routes the blocked gate into the
## FIRING-desire retreat, and the flight lands a stance whose band spawns
## clear), the sealed-pocket retry contract (no stance connects, so the
## reposition retries on the attack cadence without thrashing), and the
## cooldown standoff (in range with
## an open gate on cooldown, the caster holds the stance instead of
## churning the attack handover), and the live-summon cap (the roll clamps
## to the remaining budget — a near-cap cast fires a partial set, an
## at-cap cast bounces without the flourish).

const CELL_SIZE := 16
const ROOM_COLUMNS := 16
const ROOM_ROWS := 10
## Environment layer: blocker bodies carve their outlines into the bake.
const BLOCKER_MASK := NavBaker.EXCLUSION_MASK
## Region-to-map registration lands on a later sync frame than the region
## node's creation; queries before it see an empty map and false-fail the
## scorer stages (the region-to-map sync race — techContext §Engine facts;
## nav_probe polls the same). Cap for the mesh-readiness poll after each
## bake.
const NAV_READY_TIMEOUT_FRAMES := 240
const ARCHER_SCENE := "res://entities/enemies/arcane_archer/arcane_archer.tscn"
const NECROMANCER_SCENE := "res://entities/enemies/necromancer/necromancer.tscn"
const FLAIL_SKELETON_SCENE := \
		"res://entities/enemies/flail_skeleton/flail_skeleton.tscn"
## Kite-stage press speed: light pressure, so flight must open distance on
## its own merits instead of merely outrunning the press.
const KITE_PLAYER_SPEED := 12.0
## Corridor-stage press speed: deliberate, so the cornered cycle has time
## to repeat inside the window.
const CORNER_PLAYER_SPEED := 40.0
## Corner-stage stand-off: the press halts here, so the collisionless stub
## never body-grinds the archer off the pocket geometry; cornering is a
## scoring-level contract, not a shoving contest.
const CORNER_STAND_OFF := 40.0
## Obstacle-stage press speed: brisk, so the hop must resolve under real
## pressure inside the window.
const HOP_PLAYER_SPEED := 30.0

var _failures := 0
var _completed := false
var _log: FileAccess
var _floor_layer: TileMapLayer
var _player: CharacterBody2D
var _stage_actors: Array[Node] = []


func _ready() -> void:
	var result_path := ProjectSettings.globalize_path("res://retreat_probe_result.txt")
	_log = FileAccess.open(result_path, FileAccess.WRITE)
	_tee("retreat_probe: start")
	await _run()
	_check(_completed, "probe reached the end of the stage list")
	_tee("retreat_probe: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	_log.close()
	get_tree().quit(0 if _failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	if condition:
		_tee("  ok   %s" % label)
	else:
		_failures += 1
		_tee("  FAIL %s" % label)


func _tee(line: String) -> void:
	print(line)
	if _log != null:
		_log.store_line(line)
		_log.flush()


func _run() -> void:
	_build_room()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var nav_layer: TileMapLayer = NavBaker.bake(self)
	_check(nav_layer != null, "bake produced the GeneratedNav layer")
	if nav_layer == null:
		return
	var mesh_live := await _wait_nav_ready()
	_check(mesh_live, "mesh live after bake")
	if not mesh_live:
		return

	_spawn_player()
	Global.player = _player

	await _stage_kite()
	await _teardown()
	await _stage_cornered()
	await _teardown()
	await _stage_obstacle_hop()
	await _teardown()
	await _stage_hit_retreat()
	await _teardown()
	await _stage_firing_reposition()
	await _teardown()
	await _stage_pocket_fallback()
	await _teardown()
	await _stage_standoff_cooldown()
	await _teardown()
	await _stage_summon_cap()
	_completed = true


## Open field: under light pressure flight must open real distance, reach
## comfort (not ride the hard cap), and settle without flapping.
func _stage_kite() -> void:
	_tee("  stage: open-field kite opens distance")
	var archer := await _spawn_enemy(ARCHER_SCENE, Vector2(128, 80))
	_player.global_position = Vector2(68, 80)
	_force_chase(archer)
	var retreat_entries := 0
	var was_retreat := false
	var comfort_seen := false
	var max_gap := 0.0
	var clock := 0.0
	while clock < 6.0:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()
		_player.global_position = _player.global_position.move_toward(
				archer.global_position, KITE_PLAYER_SPEED * get_physics_process_delta_time())
		var in_retreat := _current_state(archer) is EnemyRetreat
		if in_retreat and not was_retreat:
			retreat_entries += 1
		was_retreat = in_retreat
		var gap := _player.global_position.distance_to(archer.global_position)
		max_gap = maxf(max_gap, gap)
		if gap >= 95.0:
			comfort_seen = true
	_check(retreat_entries >= 1, "archer entered retreat under pressure (%d)" % retreat_entries)
	_check(retreat_entries <= 3, "no retreat/chase flapping (%d entries)" % retreat_entries)
	_check(comfort_seen, "flight reached comfort distance (max gap %.1f px)" % max_gap)


## Dead-end corridor sealed at both ends: every escape candidate resolves
## to a short route or doubles back through the player, so retreat must
## disengage into the suppression latch (repeating as it decays) and the
## archer must fight instead of grinding the back wall.
func _stage_cornered() -> void:
	_tee("  stage: cornered archer disengages and fights")
	_build_corridor()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_remove_bake_artifacts()
	var nav_layer: TileMapLayer = NavBaker.bake(self)
	_check(nav_layer != null, "rebake with corridor walls")
	if nav_layer == null:
		return
	var mesh_live := await _wait_nav_ready()
	_check(mesh_live, "mesh live after bake")
	if not mesh_live:
		return

	var archer := await _spawn_enemy(ARCHER_SCENE, Vector2(50, 80))
	_player.global_position = Vector2(220, 80)
	var chase := _chase_state(archer)
	_force_chase(archer)
	var latch_rises := 0
	var was_latched := false
	var max_latch := 0.0
	var retreat_frames := 0
	var attack_seen := false
	var clock := 0.0
	while clock < 8.0:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()
		if _player.global_position.distance_to(archer.global_position) \
				> CORNER_STAND_OFF:
			_player.global_position = _player.global_position.move_toward(
					archer.global_position,
					CORNER_PLAYER_SPEED * get_physics_process_delta_time())
		if _current_state(archer) is EnemyAttack:
			attack_seen = true
		if _current_state(archer) is EnemyRetreat:
			retreat_frames += 1
		var latched: bool = chase._retreat_suppressed > 0.0
		if latched and not was_latched:
			latch_rises += 1
		max_latch = maxf(max_latch, chase._retreat_suppressed)
		was_latched = latched
	_check(latch_rises >= 1,
			"cornered flight disengaged into the latch (%d rises)" % latch_rises)
	# The latch decay is plain arithmetic; what the probe pins is that the
	# cornered handoff carried the configured cooldown. A same-tick
	# re-latch can hide the zero crossing from a per-frame sampler, so the
	# decay is not observable and not asserted.
	var retreat: EnemyRetreat = archer.get_node("State Control/EnemyRetreat")
	_check(is_equal_approx(max_latch, retreat.cornered_cooldown),
			"cornered latch carried the configured cooldown (%.1f s)" % max_latch)
	var retreat_seconds := retreat_frames * get_physics_process_delta_time()
	_check(retreat_seconds <= 0.8,
			"cornered retreat did not grind (%.2f s total)" % retreat_seconds)
	_check(attack_seen, "cornered archer fought instead of freezing")


## Wall at the archer's back with hop room past both ends: flight must
## stay local and keep firing. Either resolving outcome is valid — the
## short hop to comfort, or a cornered stand-and-fight when the wall
## geometry denies a route — never a tour around cover. Also pins the
## width-aware aim gate and attack facing against this geometry.
func _stage_obstacle_hop() -> void:
	_tee("  stage: obstacle-backed flight stays local")
	var wall := StaticBody2D.new()
	wall.collision_layer = BLOCKER_MASK
	wall.collision_mask = 0
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8.0, 80.0)
	shape_node.shape = shape
	wall.add_child(shape_node)
	add_child(wall)
	wall.position = Vector2(80.0, 80.0)
	_stage_actors.append(wall)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_remove_bake_artifacts()
	var nav_layer: TileMapLayer = NavBaker.bake(self)
	_check(nav_layer != null, "rebake with back wall")
	if nav_layer == null:
		return
	var mesh_live := await _wait_nav_ready()
	_check(mesh_live, "mesh live after bake")
	if not mesh_live:
		return

	var archer := await _spawn_enemy(ARCHER_SCENE, Vector2(128.0, 80.0))
	var sprite: Sprite2D = archer.get_node("Sprite2D")
	var chase := _chase_state(archer)
	var attack_state: EnemyAttack = null
	var control: StateControl = archer.get_node("State Control")
	for state in control.states:
		if state is EnemyAttack:
			attack_state = state
	_player.global_position = Vector2(220.0, 80.0)
	_force_chase(archer)
	var comfort_seen := false
	var attack_seen := false
	var facing_broke := false
	var latch_rises := 0
	var was_latched := false
	var max_gap := 0.0
	var max_displacement := 0.0
	var start := archer.global_position
	# Outlives retreat entry (~0.6 s) plus the 6.0 s flight hard cap, so
	# a cap-resolved cornered fight lands inside the sampling.
	var clock := 0.0
	while clock < 9.0:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()
		_player.global_position = _player.global_position.move_toward(
				archer.global_position,
				HOP_PLAYER_SPEED * get_physics_process_delta_time())
		if _current_state(archer) is EnemyAttack:
			attack_seen = true
			var to_player_x := _player.global_position.x - archer.global_position.x
			if absf(to_player_x) > 10.0 \
					and (sprite.scale.x > 0.0) != (to_player_x > 0.0):
				facing_broke = true
		var latched: bool = chase._retreat_suppressed > 0.0
		if latched and not was_latched:
			latch_rises += 1
		was_latched = latched
		max_gap = maxf(max_gap,
				_player.global_position.distance_to(archer.global_position))
		max_displacement = maxf(max_displacement,
				start.distance_to(archer.global_position))
		if max_gap >= 95.0:
			comfort_seen = true
	_check(max_displacement <= 170.0,
			"flight stayed local instead of touring (%.0f px)" % max_displacement)
	_check(comfort_seen or latch_rises >= 1,
			"flight resolved to comfort or a cornered fight (comfort=%s, latches=%d, max gap %.1f)" % [
					str(comfort_seen), latch_rises, max_gap])
	_check(attack_seen, "archer fired around the obstacle")
	_check(not facing_broke, "attack facing tracked the player")

	# Width-aware aim gate against the wall under test: a lane that
	# clears the wall top by 1 px reads blocked (the 2 px clearance
	# parallel sweeps the wall face), while a fully clear lane stays
	# clear — a thin center ray alone would pass both.
	_check(not archer.aim_line_clear(Vector2(128.0, 39.0), Vector2(30.0, 39.0)),
			"corner-grazing aim line reads blocked")
	_check(archer.aim_line_clear(Vector2(128.0, 20.0), Vector2(30.0, 20.0)),
			"clear aim lane reads clear")

	# A muzzle line through the wall swallows the shot: no projectile
	# joins the group across the synchronous spawn call.
	_player.global_position = Vector2(220.0, 80.0)
	var projectiles_before := get_tree().get_nodes_in_group("Enemies").size()
	attack_state._spawn_projectile(Vector2(30.0, 39.0), VolleyReport.new())
	var projectiles_after := get_tree().get_nodes_in_group("Enemies").size()
	_check(projectiles_after == projectiles_before,
			"grazing muzzle line swallowed the shot")


## Hit-triggered retreat (necromancer): a hit must route into flight,
## open real distance along the navmesh, and return through comfort.
func _stage_hit_retreat() -> void:
	_tee("  stage: necromancer hit-retreat opens distance")
	_remove_bake_artifacts()
	var nav_layer: TileMapLayer = NavBaker.bake(self)
	_check(nav_layer != null, "rebake open room")
	if nav_layer == null:
		return
	var mesh_live := await _wait_nav_ready()
	_check(mesh_live, "mesh live after bake")
	if not mesh_live:
		return

	var necro := await _spawn_enemy(NECROMANCER_SCENE, Vector2(128, 80))
	# The hit-retreat path is staged alone: the panic summon would play
	# its animation detour inside the 0.3 s approach window. Both the
	# chase trigger and the flight reflex are pinned off.
	_chase_state(necro).proximity_summon_range = 0.0
	(necro.get_node("State Control/EnemyRetreat") as EnemyRetreat) \
			.proximity_summon_range = 0.0
	_player.global_position = Vector2(148, 80)
	_force_chase(necro)
	await _wait_seconds(0.3)
	var gap_before := _player.global_position.distance_to(necro.global_position)
	necro.take_damage(1, _player.global_position)
	var retreat_seen := await _wait_until(
			func() -> bool: return _current_state(necro) is EnemyRetreat, 2.0)
	_check(retreat_seen, "hit routed into retreat")
	var max_gap := gap_before
	var clock := 0.0
	while clock < 2.5:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()
		max_gap = maxf(max_gap,
				_player.global_position.distance_to(necro.global_position))
	_check(max_gap > gap_before + 40.0,
			"flight opened real distance (%.0f -> %.0f px)" % [gap_before, max_gap])
	var back_to_chase := await _wait_until(
			func() -> bool: return _current_state(necro) is EnemyChase, 3.0)
	_check(back_to_chase, "comfort exit returned to chase")
	# Panic reflex live: a hit with the player inside the trigger radius
	# bursts the close-range set even though the flight wants out.
	_chase_state(necro).proximity_summon_range = 112.0
	(necro.get_node("State Control/EnemyRetreat") as EnemyRetreat) \
			.proximity_summon_range = 112.0
	_player.global_position = necro.global_position + Vector2(60, 0)
	necro.take_damage(1, _player.global_position)
	var panicked := await _wait_until(
			func() -> bool: return _current_state(necro) is EnemySummon, 2.0)
	_check(panicked, "the fleeing necromancer panic-summoned under pressure")
	await _wait_seconds(0.8)
	for stray in get_tree().get_nodes_in_group("Enemies"):
		if stray != necro:
			stray.queue_free()
	await get_tree().physics_frame


## Outcome-gated repositioning (necromancer): an overhang buries the whole
## volley band at the park, so the chase handover gate closes while the
## player stands in attack range. The chase must route the closure to the
## FIRING-desire retreat (not approach the player it cannot shoot), the
## flight must land a stance whose band spawns clear, and the state must
## hand back to chase with the gate open.
func _stage_firing_reposition() -> void:
	_tee("  stage: buried muzzle band repositions to a firing stance")
	_add_blocker(Vector2(128.0, 76.0), Vector2(64.0, 8.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_remove_bake_artifacts()
	var nav_layer: TileMapLayer = NavBaker.bake(self)
	_check(nav_layer != null, "rebake with overhang wall")
	if nav_layer == null:
		return
	var mesh_live := await _wait_nav_ready()
	_check(mesh_live, "mesh live after bake")
	if not mesh_live:
		return

	var necro := await _spawn_enemy(NECROMANCER_SCENE, Vector2(128, 96))
	var attack_state: EnemyAttack = necro.get_node("State Control/EnemyAttack")
	var firing: EnemyRetreat = necro.get_node(
			"State Control/EnemyReposition")
	# The player parks inside the panic-summon trigger radius: the summon
	# detour would starve the routing window, so both the chase trigger
	# and the flight reflex are pinned off.
	_chase_state(necro).proximity_summon_range = 0.0
	(necro.get_node("State Control/EnemyReposition") as EnemyRetreat) \
			.proximity_summon_range = 0.0
	_check(not attack_state.band_clear_at(necro.global_position),
			"overhang park buries the volley band")
	_player.global_position = Vector2(128, 32)
	_force_chase(necro)
	var routed := await _wait_until(
			func() -> bool: return _current_state(necro) == firing, 2.0)
	_check(routed, "blocked gate routed into the firing reposition")
	var park := necro.global_position
	var attack_entered := false
	var cleared := false
	var clock := 0.0
	while clock < 4.0:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()
		if _current_state(necro) is EnemyAttack:
			attack_entered = true
		if attack_state.band_clear_at(necro.global_position):
			cleared = true
			break
	_check(not attack_entered, "no attack while the band was buried")
	_check(cleared, "flight landed a band-clear stance (%.1f s)" % clock)
	var displacement := necro.global_position.distance_to(park)
	_check(displacement >= 20.0,
			"reposition moved the body (%.0f px)" % displacement)
	var handed_back := await _wait_until(
			func() -> bool: return _current_state(necro) is EnemyChase, 1.0)
	_check(handed_back, "clear stance handed back to chase")
	necro.queue_free()
	await get_tree().physics_frame


## Cooldown standoff (necromancer): in attack range, gate open, attack on
## cooldown — the chase must hold the stance (no attack-handover churn,
## no drift toward the player) until the cooldown lapses.
func _stage_standoff_cooldown() -> void:
	_tee("  stage: cooldown standoff holds instead of churning")
	_remove_bake_artifacts()
	var nav_layer: TileMapLayer = NavBaker.bake(self)
	_check(nav_layer != null, "rebake open room")
	if nav_layer == null:
		return
	var mesh_live := await _wait_nav_ready()
	_check(mesh_live, "mesh live after bake")
	if not mesh_live:
		return

	_player.global_position = Vector2(248, 128)
	var necro := await _spawn_enemy(NECROMANCER_SCENE, Vector2(128, 80))
	# The hold pins drift: the shuffle would break the velocity
	# assertion under test. The summon roll is pinned off with it — a
	# cast would hijack the held state.
	_chase_state(necro).standoff_shuffle = false
	_chase_state(necro).summon_chance = 0.0
	var attack_state: EnemyAttack = necro.get_node("State Control/EnemyAttack")
	necro.start_attack_cooldown()
	_force_chase(necro)
	_check(attack_state.band_clear_at(necro.global_position),
			"open-field park keeps the band clear")
	var chase := _chase_state(necro)
	var held := true
	var clock := 0.0
	while clock < 0.75:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()
		if _current_state(necro) != chase:
			held = false
		if necro.velocity.length() > 1.0:
			held = false
	_check(held, "standoff held chase with no state churn or drift")
	# The shuffle drift must not fight the facing pin: sprite scale.x may
	# not flip while the body wanders the stance.
	_chase_state(necro).standoff_shuffle = true
	var sprite := necro.get_node("Sprite2D") as Sprite2D
	var facing_sign := signf(sprite.scale.x)
	var stable := true
	for i in 90:
		await get_tree().physics_frame
		if signf(sprite.scale.x) != facing_sign:
			stable = false
	_check(stable, "the shuffle drift never flipped the sprite")
	necro.queue_free()
	await get_tree().physics_frame


## Sealed-pocket repositioning (necromancer): the pocket seals the volley
## band off from the player, so no stance connects and volleys from the
## band's clear edge die on the wall. The reposition must retry on the
## attack cadence — bounded entries, no state-machine thrash, body held
## inside the band — instead of grinding or freezing.
func _stage_pocket_fallback() -> void:
	_tee("  stage: sealed pocket retries without thrashing")
	_add_blocker(Vector2(138.0, 40.0), Vector2(236.0, 8.0))
	_add_blocker(Vector2(138.0, 140.0), Vector2(236.0, 8.0))
	_add_blocker(Vector2(28.0, 90.0), Vector2(8.0, 116.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_remove_bake_artifacts()
	var nav_layer: TileMapLayer = NavBaker.bake(self)
	_check(nav_layer != null, "rebake with pocket walls")
	if nav_layer == null:
		return
	var mesh_live := await _wait_nav_ready()
	_check(mesh_live, "mesh live after bake")
	if not mesh_live:
		return

	var necro := await _spawn_enemy(NECROMANCER_SCENE, Vector2(60, 52))
	var chase := _chase_state(necro)
	chase.proximity_summon_range = 0.0
	# The shuffle drift straddling the band-clear boundary would dominate
	# the entry count with micro-repositions; the stage pins the whiff
	# retry cadence, so the wander is pinned off here.
	chase.standoff_shuffle = false
	# A summon roll detours the attack handover into a cast, so the roll
	# is pinned off — this stage tests the whiff retry cadence alone (and
	# a materialized set would roam into the later stages).
	chase.summon_chance = 0.0
	(necro.get_node("State Control/EnemyReposition") as EnemyRetreat) \
			.proximity_summon_range = 0.0
	_player.global_position = Vector2(220, 20)
	var attack_state: EnemyAttack = necro.get_node("State Control/EnemyAttack")
	var reposition := necro.get_node("State Control/EnemyReposition")
	_check(not attack_state.band_clear_at(necro.global_position),
			"the pocket park buries the volley band")
	_force_chase(necro)
	var entries := 0
	var in_reposition := false
	var clock := 0.0
	while clock < 6.5:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()
		var current := _current_state(necro)
		if current == reposition and not in_reposition:
			entries += 1
		in_reposition = current == reposition
	_check(entries >= 2,
			"the sealed pocket retried the reposition (%d entries)" % entries)
	_check(entries <= 12,
			"the retries held a bounded cadence (%d entries)" % entries)
	var in_band := necro.global_position.y > 44.0 \
			and necro.global_position.y < 136.0
	_check(in_band, "the retries stayed inside the band")


## Live-summon cap (necromancer): the close summon rolls 3-5 against four
## budget slots with three live summons already held, so the cast must
## fire a partial set, and an at-cap cast must bounce without the
## flourish.
func _stage_summon_cap() -> void:
	_tee("  stage: summon cap clamps the roll to the remaining budget")
	_remove_bake_artifacts()
	var nav_layer: TileMapLayer = NavBaker.bake(self)
	_check(nav_layer != null, "rebake open room")
	if nav_layer == null:
		return
	var mesh_live := await _wait_nav_ready()
	_check(mesh_live, "mesh live after bake")
	if not mesh_live:
		return

	# Earlier stages can leave stray summons behind (a summon roll inside
	# the pocket or standoff stage materializes them, and teardown only
	# tracks what it spawned itself): sweep them so the budget count is
	# deterministic.
	for child in get_tree().current_scene.get_children():
		if child.scene_file_path == FLAIL_SKELETON_SCENE:
			child.queue_free()
	await get_tree().physics_frame

	_player.global_position = Vector2(240, 144)
	var necro := await _spawn_enemy(NECROMANCER_SCENE, Vector2(128, 80))
	var close_summon := necro.get_node(
			"State Control/EnemySummonClose") as EnemySummon
	# The cap stage drives the close summon directly: every other summon
	# faucet is pinned off, the attack flow parks on a long cooldown, and
	# the cast cooldown zeroes so the at-cap bounce cannot hide behind it.
	close_summon.max_alive_summons = 4
	close_summon.min_summons = 3
	close_summon.max_summons = 5
	close_summon.summon_cooldown_duration = 0.0
	_chase_state(necro).proximity_summon_range = 0.0
	_chase_state(necro).summon_chance = 0.0
	(necro.get_node("State Control/EnemyRetreat") as EnemyRetreat) \
			.proximity_summon_range = 0.0
	(necro.get_node("State Control/EnemyReposition") as EnemyRetreat) \
			.proximity_summon_range = 0.0
	necro.attack_cooldown_duration = 60.0
	necro.start_attack_cooldown()
	# Three live summons hold three of the four budget slots.
	var held: Array[BaseEnemy] = []
	for offset in [Vector2(-32, 0), Vector2(32, 0), Vector2(0, 32)]:
		var skeleton := await _spawn_enemy(
				FLAIL_SKELETON_SCENE, Vector2(128, 80) + offset)
		held.append(skeleton)
		necro.register_summon(skeleton)

	necro.get_node("State Control").transition_to(close_summon)
	var cast_seen := await _wait_until(
			func() -> bool: return _current_state(necro) is EnemySummon, 2.0)
	_check(cast_seen, "the capped cast entered the summon state")
	var cast_done := await _wait_until(
			func() -> bool: return _current_state(necro) is EnemyChase, 4.0)
	_check(cast_done, "the capped cast resolved back to chase")
	# The clamped single spawn materializes after the 0.5 s telegraph.
	await _wait_seconds(1.2)
	_check(_count_flail_skeletons() == 4,
			"cap clamps the roll: 3 held + one partial spawn")
	_check(not close_summon.is_ready(),
			"at cap the close summon reads not ready")
	necro.get_node("State Control").transition_to(close_summon)
	await _wait_seconds(0.3)
	_check(_current_state(necro) is EnemyChase,
			"at cap the cast bounced without the flourish")
	_check(_count_flail_skeletons() == 4,
			"at cap nothing materialized")
	# Death and freeing must both release slots, and the ledger must
	# survive freed references: a typed call on a freed object errors at
	# the call boundary, so the final read runs after the body is gone.
	var victim := held[0]
	victim.take_damage(99, _player.global_position)
	_check(close_summon.is_ready(),
			"a dying summon releases its slot at once")
	# The wait polls the instance id, not the reference: a lambda captures
	# by value, and a freed captured object logs a lambda-capture error on
	# every call (instance_from_id returns null for a dead id).
	var victim_id := victim.get_instance_id()
	var freed := await _wait_until(
			func() -> bool: return instance_from_id(victim_id) == null, 4.0)
	_check(freed, "the killed summon freed through its death animation")
	_check(close_summon.is_ready(),
			"a freed summon prunes cleanly off the ledger")
	# The materialized skeleton joins the stage actors so teardown frees it.
	for child in get_tree().current_scene.get_children():
		if child.scene_file_path == FLAIL_SKELETON_SCENE:
			_stage_actors.append(child)


func _count_flail_skeletons() -> int:
	var count := 0
	for child in get_tree().current_scene.get_children():
		if child.scene_file_path == FLAIL_SKELETON_SCENE:
			count += 1
	return count


func _build_corridor() -> void:
	# Sealed flight pocket: a full-height west wall plus north/south walls
	# spanning to the room's east edge leave a 48 px dead-end band — no
	# leak around the west end into the outer strips.
	var specs := [
		[Vector2(28.0, 80.0), Vector2(8.0, 160.0)],
		[Vector2(138.0, 52.0), Vector2(236.0, 8.0)],
		[Vector2(138.0, 108.0), Vector2(236.0, 8.0)],
	]
	for spec in specs:
		_add_blocker(spec[0], spec[1])


## Rect blocker on the Environment layer: bodies carve their outlines into
## the NavBaker bake, same as level walls.
func _add_blocker(center: Vector2, size: Vector2) -> StaticBody2D:
	var wall := StaticBody2D.new()
	wall.collision_layer = BLOCKER_MASK
	wall.collision_mask = 0
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	shape_node.shape = shape
	wall.add_child(shape_node)
	add_child(wall)
	wall.position = center
	_stage_actors.append(wall)
	return wall


func _teardown() -> void:
	for actor in _stage_actors:
		if is_instance_valid(actor):
			actor.queue_free()
	_stage_actors.clear()
	for projectile in get_tree().get_nodes_in_group("Enemies"):
		var script: Script = projectile.get_script()
		if script != null and (script.resource_path.ends_with("arcane_arrow.gd")
				or script.resource_path.ends_with("magic_missile.gd")):
			projectile.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame


func _remove_bake_artifacts() -> void:
	for node_name in [NavBaker.GENERATED_LAYER_NAME, NavBaker.GENERATED_REGION_NAME]:
		var node := get_node_or_null(NodePath(node_name))
		if node != null:
			# Detach now, free deferred: NavBaker reuses same-named nodes, so
			# a bare queue_free lets the next bake repaint the doomed node
			# and the frame-end free silently empties the nav map.
			remove_child(node)
			node.queue_free()


func _build_room() -> void:
	var tile_set := _build_plain_tile_set()
	_floor_layer = _make_layer("Floor", tile_set, true)
	for x in ROOM_COLUMNS:
		for y in ROOM_ROWS:
			_floor_layer.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)


func _make_layer(layer_name: String, tile_set: TileSet, nav_enabled: bool) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	layer.navigation_enabled = nav_enabled
	add_child(layer)
	return layer


func _build_plain_tile_set() -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(CELL_SIZE, CELL_SIZE)
	var source := TileSetAtlasSource.new()
	var image := Image.create_empty(CELL_SIZE, CELL_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	source.texture = ImageTexture.create_from_image(image)
	source.texture_region_size = Vector2i(CELL_SIZE, CELL_SIZE)
	source.create_tile(Vector2i.ZERO)
	# The floor is summonable so EnemySummon's flood-fill finds placement
	# cells in the probe room (the real tilesets' custom-data contract).
	tile_set.add_source(source, 0)
	tile_set.add_custom_data_layer()
	tile_set.set_custom_data_layer_name(0, "is_summonable")
	tile_set.set_custom_data_layer_type(0, TYPE_BOOL)
	source.get_tile_data(Vector2i.ZERO, 0).set_custom_data("is_summonable", true)
	return tile_set


func _spawn_player() -> void:
	var stub: CharacterBody2D = preload("res://tests/stub_player_body.gd").new()
	add_child(stub)
	stub.global_position = Vector2(200, 88)
	_player = stub


func _spawn_enemy(scene_path: String, spawn_position: Vector2) -> BaseEnemy:
	var enemy: BaseEnemy = (load(scene_path) as PackedScene).instantiate()
	add_child(enemy)
	enemy.global_position = spawn_position
	_stage_actors.append(enemy)
	await get_tree().physics_frame
	return enemy


func _chase_state(enemy: BaseEnemy) -> EnemyChase:
	var control: StateControl = enemy.get_node("State Control")
	for state in control.states:
		if state is EnemyChase:
			return state
	push_error("no EnemyChase state under %s" % enemy.name)
	return null


func _force_chase(enemy: BaseEnemy) -> void:
	var chase := _chase_state(enemy)
	if chase != null:
		enemy.get_node("State Control").transition_to(chase)


func _current_state(enemy: BaseEnemy) -> State:
	var control: StateControl = enemy.get_node("State Control")
	return control.current_state


## True once the baked mesh answers at the center floor cell (8,5 — no
## stage blocker covers it): the nav_probe readiness poll, guarding the
## region-to-map sync race after every bake.
func _wait_nav_ready() -> bool:
	var map: RID = get_viewport().get_world_2d().navigation_map
	var center: Vector2 = _floor_layer.map_to_local(Vector2i(8, 5))
	# Let the bake's queued region remove/add sync before the first query
	# so the poll judges the new map, not the previous bake's mesh.
	await get_tree().physics_frame
	for i in NAV_READY_TIMEOUT_FRAMES:
		var closest := NavigationServer2D.map_get_closest_point(map, center)
		if closest.distance_to(center) <= 2.0:
			return true
		await get_tree().physics_frame
	return false


func _wait_until(predicate: Callable, budget: float) -> bool:
	var clock := 0.0
	while clock < budget:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()
		if predicate.call():
			return true
	return false


func _wait_seconds(duration: float) -> void:
	var clock := 0.0
	while clock < duration:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()

