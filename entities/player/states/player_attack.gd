extends State

@export var next_state: State

## Velocity fraction kept per 60 Hz physics tick; frame-rate scaled through delta.
@export var velocity_retention := 0.8

var player: Node

func _ready() -> void:
	player = actor


func enter() -> void:

	await player.combat.attack()
	transition_to(next_state)

func physics_update(delta: float) -> void:
	player.movement.move(delta)

	player.movement.velocity *= pow(velocity_retention, delta * 60.0)

	player.animation.update_animation(player.movement.velocity)
