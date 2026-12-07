extends State

## Phase-2 star volley: launches stars one by one toward the player's current
## position.

@export var cast_state: State
@export var projectile: PackedScene
@export var ray_cast: RayCast2D
@export var amount := 7
@export var delay := 0.3

var boss: TheSorceress
var _stars_left := 0

func _ready() -> void:
	boss = actor

func enter() -> void:
	if not boss.phase2:
		transition_to(cast_state)
		return

	boss.velocity = Vector2.ZERO
	_stars_left = amount
	if await boss.run_action_animation("Cast"):
		_launch_next_star()
	else:
		transition_to(cast_state)

func _update_raycast() -> void:
	var player := Global.player as Node2D
	if player == null:
		return
	var direction = (player.global_position - boss.global_position).normalized()
	ray_cast.global_rotation = direction.angle()

func _launch_projectile() -> void:
	if projectile == null:
		return
	var proj = projectile.instantiate()
	proj.rotation = ray_cast.rotation
	get_tree().current_scene.add_child(proj)
	proj.global_position = boss.global_position + Vector2(0, -40)  # chest height

func _launch_next_star() -> void:
	if _stars_left <= 0:
		transition_to(cast_state)
		return
	_stars_left -= 1
	_update_raycast()
	_launch_projectile()
	get_tree().create_timer(delay).timeout.connect(_next_star)

func _next_star() -> void:
	if boss.is_dead:
		return
	_launch_next_star()