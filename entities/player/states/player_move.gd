extends State

@export var attack_state: State
@export var block_state: State
@export var dash_state: State

var player: Node

func _ready() -> void:
	player = actor

func handle_input(event: InputEvent) -> void:
	# Dash input
	if event.is_action_pressed("dash") and player.movement.can_dash:
		transition_to(dash_state)

	if event.is_action_pressed("attack"):
		transition_to(attack_state)

	if event.is_action_pressed("block"):
		transition_to(block_state)

	if event.is_action_pressed("bomb"):
		player.inventory.use_bomb()

	if event.is_action_pressed("potion"):
		player.inventory.use_potion()

	if event.is_action_pressed("quit"):
		player.return_to_title()

func physics_update(delta: float) -> void:
	player.movement.move(delta)

	player.animation.update_animation(player.movement.velocity)
