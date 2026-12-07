extends Node2D

## Explosion: the hitbox carries both damage halves — EnemyHitbox reaches
## the player hurtbox (the bomber takes its own 3 damage unless blocking
## toward the blast; intended, original-game behavior) and PlayerHitbox
## reaches enemy hurtboxes. The area's own mask is unused: monitoring is
## off and the explosion animation toggles the collision shape.

var damage: int = 3


func _ready() -> void:
	$AnimationPlayer.play("explosion")
	$AnimationPlayer.animation_finished.connect(_on_animation_finished)


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"explosion":
		queue_free()
