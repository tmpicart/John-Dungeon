extends Node

## Shared harness for the headless probe family. Contract: one log file per
## probe (`<probe_id>_result.txt` next to the project root), a final verdict
## line, exit 0 on pass / 1 on failure. Probes adopt via a path-literal
## `extends "res://tests/probe_harness.gd"` and override `_run()`; the base
## `_ready()` opens the log, runs the probe, counts a truncated run as a
## failure (a script error aborts the coroutine without failing a check),
## and quits by the failure count.

## Region-to-map registration lands on a later sync frame than the region
## node's creation; queries before it see an empty map (techContext engine
## fact). Cap for the mesh-readiness poll after every bake.
const NAV_READY_TIMEOUT_FRAMES := 240
## Walker-stage defaults: a clearance-sized disc driven with the states'
## steering — get_next_path_position() every physics frame at
## NavBaker.WAYPOINT_REACH_DISTANCE — through physical blocker bodies.
const WALKER_RADIUS := 7.14
const WALKER_SPEED := 42.0
const WALKER_TIME_BUDGET := 25.0
const WALKER_STALL_SECONDS := 1.0
const WALKER_ARRIVAL_DISTANCE := 12.0
const WALKER_LOG_EVERY_FRAMES := 45

var _failures := 0
var _completed := false
var _log: FileAccess
var _player: CharacterBody2D
var _stage_actors: Array[Node] = []


func _ready() -> void:
	var id := _probe_id()
	var log_path := ProjectSettings.globalize_path("res://%s_result.txt" % id)
	_log = FileAccess.open(log_path, FileAccess.WRITE)
	_tee("%s: start" % id)
	await _run()
	if not _completed:
		# A script error aborts the coroutine without failing a check; a
		# truncated run must count as a failure, never a pass.
		_check(false, "probe ran to completion (aborted mid-run)")
	if _failures > 0:
		_tee("%s: FAILED (%d failure(s))" % [id, _failures])
		_log.close()
		get_tree().quit(1)
	else:
		_tee("%s: PASSED" % id)
		_log.close()
		get_tree().quit(0)


func _run() -> void:
	push_error("probe did not override _run()")


func _probe_id() -> String:
	return scene_file_path.get_file().get_basename()


func _tee(line: String) -> void:
	print(line)
	if _log != null:
		_log.store_line(line)
		_log.flush()


func _check(condition: bool, label: String) -> void:
	if condition:
		_tee("  PASS: " + label)
	else:
		_failures += 1
		_tee("  FAIL: " + label)


func _wait_seconds(duration: float) -> void:
	var clock := 0.0
	while clock < duration:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()


func _wait_until(predicate: Callable, budget: float) -> bool:
	var clock := 0.0
	while clock < budget:
		await get_tree().physics_frame
		clock += get_physics_process_delta_time()
		if predicate.call():
			return true
	return false


## True once the baked mesh answers at `at` (the nav_probe readiness poll,
## guarding the region-to-map sync race after every bake). The pre-poll
## physics frame lets the bake's queued region remove/add sync so the poll
## judges the new map, not the previous bake's mesh.
func _wait_nav_ready(at: Vector2, timeout := NAV_READY_TIMEOUT_FRAMES) -> bool:
	var map: RID = get_viewport().get_world_2d().navigation_map
	await get_tree().physics_frame
	for i in timeout:
		var closest := NavigationServer2D.map_get_closest_point(map, at)
		if closest.distance_to(at) <= 2.0:
			return true
		await get_tree().physics_frame
	return false


## Rebake in the family's ordering discipline: settle frames flush freshly
## added bodies into the space first, the artifacts detach from the tree
## before the bake (NavBaker reuses same-named nodes — see
## _remove_bake_artifacts), then the mesh-readiness poll judges the new
## map at `mesh_at`.
func _rebake(label: String, mesh_at: Vector2, settle_frames := 0) -> bool:
	await get_tree().physics_frame
	await get_tree().physics_frame
	_remove_bake_artifacts()
	var nav_layer: TileMapLayer = NavBaker.bake(self)
	_check(nav_layer != null, label)
	if nav_layer == null:
		return false
	var mesh_live := await _wait_nav_ready(mesh_at)
	_check(mesh_live, "mesh live after bake")
	if not mesh_live:
		return false
	for i in settle_frames:
		await get_tree().physics_frame
	return true


func _remove_bake_artifacts() -> void:
	for node_name in [NavBaker.GENERATED_LAYER_NAME, NavBaker.GENERATED_REGION_NAME]:
		var node := get_node_or_null(NodePath(node_name))
		if node != null:
			# Detach now, free deferred: NavBaker reuses same-named nodes, so
			# a bare queue_free lets the next bake repaint the doomed node
			# and the frame-end free silently empties the nav map.
			remove_child(node)
			node.queue_free()


## Drives a disc from `from` to `to` with the steering the enemy states use.
## Breaks early on arrival, a stall (snag), or the per-frame `abort_if`
## predicate; tees the periodic trace and the end-of-walk summary.
func _walk_route(parent: Node, from: Vector2, to: Vector2, mask: int,
		budget := WALKER_TIME_BUDGET, abort_if := Callable()) -> Dictionary:
	var walker := CharacterBody2D.new()
	walker.collision_layer = 0
	walker.collision_mask = mask
	var shape_node := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = WALKER_RADIUS
	shape_node.shape = shape
	walker.add_child(shape_node)
	var agent := NavigationAgent2D.new()
	agent.path_desired_distance = NavBaker.WAYPOINT_REACH_DISTANCE
	walker.add_child(agent)
	parent.add_child(walker)
	walker.global_position = from
	agent.target_position = to

	var outcome := {
		"reached": false, "stalled": false, "aborted": false,
		"elapsed": 0.0, "end": from,
	}
	var elapsed := 0.0
	var stalled_clock := 0.0
	var last_distance := from.distance_to(to)
	while elapsed < budget:
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		elapsed += delta
		# get_next_path_position() also drives the agent's lazy path update.
		var next := agent.get_next_path_position()
		if Engine.get_physics_frames() % WALKER_LOG_EVERY_FRAMES == 0:
			_tee("    t=%.2f pos=%s steer=%s idx=%d/%d fin=%s vel=%s contacts=%d" % [
				elapsed, walker.global_position, next,
				agent.get_current_navigation_path_index(),
				agent.get_current_navigation_path().size(),
				agent.is_navigation_finished(), walker.velocity,
				walker.get_slide_collision_count()])
		var to_next := next - walker.global_position
		if to_next.length() > 1.0:
			walker.velocity = to_next.normalized() * WALKER_SPEED
		else:
			walker.velocity = Vector2.ZERO
		walker.move_and_slide()

		var distance := walker.global_position.distance_to(to)
		if distance <= WALKER_ARRIVAL_DISTANCE:
			outcome["reached"] = true
			break
		# The stall gate arms only on contact plus no progress: a real snag is
		# a body pressed against geometry and not moving, not a slow phase.
		if last_distance - distance > 0.05:
			stalled_clock = 0.0
		elif walker.get_slide_collision_count() > 0:
			stalled_clock += delta
			if stalled_clock >= WALKER_STALL_SECONDS:
				outcome["stalled"] = true
				break
		else:
			stalled_clock = 0.0
		last_distance = distance
		if abort_if.is_valid() and abort_if.call(walker.global_position):
			outcome["aborted"] = true
			break
	outcome["elapsed"] = elapsed
	outcome["end"] = walker.global_position
	var verdict := "budget-exhausted"
	if outcome["reached"]:
		verdict = "reached"
	elif outcome["stalled"]:
		verdict = "stalled-on-contact"
	elif outcome["aborted"]:
		verdict = "left-walkable"
	_tee("  mask %d: %s after %.2fs at %s (%.1f px short)" % [
		mask, verdict, elapsed, walker.global_position,
		walker.global_position.distance_to(to)])
	walker.queue_free()
	await get_tree().physics_frame
	return outcome


func _make_layer(layer_name: String, tile_set: TileSet, nav_enabled: bool) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	layer.navigation_enabled = nav_enabled
	add_child(layer)
	return layer


## Synthetic blocker tile set: one full-cell physics polygon on NavBaker's
## exclusion layer, so the bake carves wall cells through their tile physics
## (the ship semantic; physics-free painted atoms are the doorway-threshold
## exception).
func _build_blocker_tile_set(cell_size: int) -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(cell_size, cell_size)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, NavBaker.EXCLUSION_MASK)
	var source := TileSetAtlasSource.new()
	var image := Image.create_empty(cell_size, cell_size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	source.texture = ImageTexture.create_from_image(image)
	source.texture_region_size = Vector2i(cell_size, cell_size)
	source.create_tile(Vector2i.ZERO)
	# The source must join the TileSet before tile physics are set: TileData
	# sizes its physics layers through the owning TileSet (setting them on an
	# unbound source errors with physics.size() = 0).
	tile_set.add_source(source, 0)
	var tile_data: TileData = source.get_tile_data(Vector2i.ZERO, 0)
	tile_data.set_collision_polygons_count(0, 1)
	tile_data.set_collision_polygon_points(0, 0, PackedVector2Array([
		Vector2(-cell_size / 2.0, -cell_size / 2.0),
		Vector2(-cell_size / 2.0, cell_size / 2.0),
		Vector2(cell_size / 2.0, cell_size / 2.0),
		Vector2(cell_size / 2.0, -cell_size / 2.0),
	]))
	return tile_set


func _spawn_player(at := Vector2(200, 88)) -> CharacterBody2D:
	var stub: CharacterBody2D = preload("res://tests/stub_player_body.gd").new()
	add_child(stub)
	stub.global_position = at
	_player = stub
	return stub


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


## Live volley shots: the projectile scripts parent to the current scene
## at spawn (enemy_attack.gd), so a children scan with the script filter
## replaces the retired "Enemies" group ledger (D-9c).
func _live_projectiles() -> Array[Node]:
	var shots: Array[Node] = []
	for node in get_tree().current_scene.get_children():
		var script: Script = node.get_script()
		if script != null and (script.resource_path.ends_with("arcane_arrow.gd")
				or script.resource_path.ends_with("magic_missile.gd")):
			shots.append(node)
	return shots


func _teardown() -> void:
	for actor in _stage_actors:
		if is_instance_valid(actor):
			actor.queue_free()
	_stage_actors.clear()
	for projectile in _live_projectiles():
		projectile.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame
