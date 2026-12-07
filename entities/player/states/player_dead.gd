extends State

var player: Node

func _ready() -> void:
	player = actor

func enter() -> void:
	player.movement.set_disabled(true)
	player.combat.set_disabled(true)

	get_tree().create_timer(1.0).timeout.connect(player.death_label.show)

func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit"):
		player.return_to_title()

