extends Node2D
class_name Weapon

@export var damage: int = 1
@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var swing = $AudioStreamPlayer

func set_foreground(foreground: bool = true) -> void:
	z_index = Global.player.z_index + 1 if foreground else Global.player.z_index - 1

func enable_hitbox() -> void:
	hitbox.disabled = false
	swing.play()

func disable_hitbox() -> void:
	# Deferred: death routes here from PlayerHurtbox's area signal, inside
	# the physics flush, where a direct shape toggle is rejected.
	hitbox.set_deferred("disabled", true)

func upgrade() -> void:
	if sprite.frame < 3:
		damage += 1
		sprite.frame += 1
		hitbox.scale += Vector2(0.05, 0.05)
