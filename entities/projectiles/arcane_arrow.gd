extends ReflectableProjectile

@export var speed := 350
@export var damage: int = 1
## Missed shots self-clean even if they never leave the screen
## (e.g. spawned off-screen flying away).
@export var max_lifetime := 10.0

var _lifetime := 0.0

func _physics_process(delta):
	var direction = Vector2.RIGHT.rotated(rotation)
	global_position += speed * direction * delta

	_track_arrival(global_position.distance_to(player.global_position))

	_consume_on_player_contact()

	_lifetime += delta
	if _lifetime >= max_lifetime:
		queue_free()

func _on_screen_exited() -> void:
	queue_free()

