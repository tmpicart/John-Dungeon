extends Node2D

## Falling pillar of light: destroys itself when its animation ends.
## Unblockable — shields never stop it.

@export var damage: int = 5

## PlayerHurtbox skips its parry branch for this surface.
var unblockable := true

func destroy():
	queue_free()

func _ready() -> void:
	$AnimationPlayer.play("Play")
	var duration = $AnimationPlayer.current_animation_length
	get_tree().create_timer(duration).timeout.connect(destroy)
