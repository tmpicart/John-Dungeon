extends Node2D

const DIRECTION_NAMES := ["Right", "Left", "Down", "Up"]

var is_attacking := false
var is_blocking := false

@onready var anim = $AnimationPlayer
@onready var on_hit_player = $"../PlayerCombat/OnHitPlayer"
@onready var shield = $"../PlayerCombat/Shield"
@onready var weapon = $"../PlayerCombat/Weapon"
@onready var player = get_parent()

func update_animation(velocity: Vector2):
	if player.movement.is_dashing or is_attacking or is_blocking:
		return

	var dir = get_mouse_facing_enum()
	if velocity.length() < 1:
		play_animation("Idle", dir)
	else:
		play_animation("Move", dir)

func play_animation(action: String, dir: int):
	anim.play("%s_%s" % [get_direction_string(dir), action])

func play_attack():
	is_attacking = true
	weapon.show()

	var dir = get_mouse_facing_enum()
	update_equipment_layers(dir)
	play_animation("Attack", dir)

	await wait_for_animation(anim.current_animation)
	weapon.hide()
	is_attacking = false

func play_block():
	is_blocking = true

	var dir = get_mouse_facing_enum()
	update_equipment_layers(dir)
	play_animation("Block", dir)

	await shield.block()
	is_blocking = false

func play_dash_animation(direction: Vector2) -> void:
	var anim_name = "%s_Dash" % get_direction_string_from_vector(direction)
	anim.play(anim_name)
	await wait_for_animation(anim_name)

func play_hit():
	on_hit_player.play("OnHit")
	await wait_for_animation("OnHit", on_hit_player)

func play_death():
	weapon.hide()
	shield.hide()

	anim.play("Death_Roll")
	await wait_for_animation("Death_Roll")

	# Death loops on its last frame.
	anim.play("Death")

func update_equipment_layers(dir: int):
	var weapon_foreground := dir == Global.Direction.DOWN or dir == Global.Direction.LEFT

	weapon.set_foreground(weapon_foreground)
	shield.set_direction(dir, weapon_foreground)

func get_direction_string(dir: int) -> String:
	if dir >= 0 and dir < DIRECTION_NAMES.size():
		return DIRECTION_NAMES[dir]
	return "Right"  # Default fallback


func get_mouse_facing_enum() -> int:
	var delta = get_global_mouse_position() - player.global_position
	var angle = delta.angle()

	if angle >= -PI/4 and angle < PI/4:
		return Global.Direction.RIGHT
	if angle >= PI/4 and angle < 3 * PI/4:
		return Global.Direction.DOWN
	if angle >= -3 * PI/4 and angle < -PI/4:
		return Global.Direction.UP
	return Global.Direction.LEFT


func get_direction_string_from_vector(vec: Vector2) -> String:
	if abs(vec.x) > abs(vec.y):
		return "Right" if vec.x > 0 else "Left"
	return "Down" if vec.y > 0 else "Up"

func wait_for_animation(anim_name: String, anim_player: AnimationPlayer = anim) -> void:
	if not anim_player.has_animation(anim_name) or anim_player.current_animation != anim_name:
		return

	while true:
		if await anim_player.animation_finished == anim_name:
			break
