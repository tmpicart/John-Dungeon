extends State

## Rotating three-wave salvos aimed along the aim ray; more rounds in phase 2.

@export var cast_state: State
@export var projectile: PackedScene
@export var ray_cast: RayCast2D
@export var rounds := 5
@export var phase2_rounds := 7
@export var delay_between_rounds := 0.75
@export var spawn_offset := Vector2(0, -40)

var boss: TheSorceress
var _rounds_left := 0
var _rotation_offset := 0.0

func _ready() -> void:
	boss = actor

func enter() -> void:
	boss.velocity = Vector2.ZERO
	_rounds_left = rounds
	_rotation_offset = 0.0
	if boss.phase2:
		_rounds_left = phase2_rounds

	if await boss.run_action_animation("Cast"):
		_fire_round()
	else:
		transition_to(cast_state)

func _fire_round() -> void:
	if _rounds_left <= 0:
		transition_to(cast_state)
		return
	_fire_salvo(_rotation_offset)
	_rounds_left -= 1
	_rotation_offset += 45.0
	get_tree().create_timer(delay_between_rounds).timeout.connect(_next_round)

func _next_round() -> void:
	if boss.is_dead:
		return
	_fire_round()

func _fire_salvo(base_offset_degrees: float) -> void:
	if projectile == null:
		return
	for i in 3:
		var proj = projectile.instantiate()
		get_tree().current_scene.add_child(proj)
		proj.global_position = boss.global_position + spawn_offset
		proj.global_rotation = ray_cast.global_rotation + deg_to_rad(base_offset_degrees + i * 120.0)