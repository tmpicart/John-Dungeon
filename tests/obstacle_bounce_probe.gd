extends "res://tests/probe_harness.gd"

## Deterministic regression: loot scattered straight into obstacle bricks
## must settle on free ground, never inside an occupied cell. Seeded
## sweep over several scatter rolls in one process. Run:
## Godot_v4.7.2-stable_win64.exe --headless --path . res://tests/obstacle_bounce_probe.tscn
## Exit 0 = pass.

const SCATTER_STRENGTH := 60.0
const ITERATIONS := 6
const SEED_VALUE := 20260912
const MAX_SETTLE_FRAMES := 150
const MAX_SYNC_FRAMES := 30


func _run() -> void:
	seed(SEED_VALUE)
	var room: Node2D = load("res://levels/test_room.tscn").instantiate()
	add_child(room)
	var obstacles: TileMapLayer = room.get_node("Obstacles")
	var cells := obstacles.get_used_cells()
	if cells.is_empty():
		_check(false, "no obstacle cells painted")
		return
	# Spawn three cells above the first brick with free air, drop straight in.
	var spawn := Vector2i(-1, -1)
	for candidate in cells:
		var above := candidate + Vector2i(0, -3)
		if obstacles.get_cell_source_id(above) == -1:
			spawn = above
			break
	if spawn == Vector2i(-1, -1):
		_check(false, "no free spawn cell above bricks")
		return
	var brick := spawn + Vector2i(0, 3)
	var spawn_pos := obstacles.to_global(Vector2(spawn) * 16.0 + Vector2(8.0, 8.0))
	var brick_pos := obstacles.to_global(Vector2(brick) * 16.0 + Vector2(8.0, 8.0))
	var item: PickupItem = load("res://entities/interactables/pickups/coin.tscn").instantiate()
	room.add_child(item)
	item.global_position = spawn_pos
	# TileMapLayer registers its collision quadrants a few frames after
	# entering the tree: poll until the space actually reports the target
	# brick before scattering, so the validation sees real geometry.
	var waited := 0
	while item._is_free(brick_pos) and waited < MAX_SYNC_FRAMES:
		await get_tree().physics_frame
		waited += 1
	if waited >= MAX_SYNC_FRAMES:
		_check(false, "space never reported the brick")
		return
	for i in ITERATIONS:
		item.global_position = spawn_pos
		item.scatter(SCATTER_STRENGTH, PI * 0.5, 0.0)
		var frames := 0
		while item._flying and frames < MAX_SETTLE_FRAMES:
			await get_tree().physics_frame
			frames += 1
		if item._flying:
			_check(false, "roll %d never settled" % i)
			return
		var landing := obstacles.local_to_map(obstacles.to_local(item.global_position))
		if obstacles.get_cell_source_id(landing) != -1:
			_check(false, "roll %d settled inside cell %s" % [i, landing])
			return
	_check(true, "all %d scattered rolls settled on free ground" % ITERATIONS)
	_completed = true
