extends Node2D
class_name Shield

var can_block: bool = true

@onready var reflect_sfx: AudioStreamPlayer = $reflect_sfx
@onready var block_player = $BlockPlayer
@onready var block_sfx = $block_sfx
@onready var cooldown_timer = $CooldownTimer
@onready var sprite = $Sprite2D

func set_direction(direction: int, foreground: bool = true) -> void:
	# Update the shield's sprite frame based on direction
	match direction:
		Global.Direction.LEFT:
			sprite.frame = 1  # Shield facing left
		Global.Direction.RIGHT:
			sprite.frame = 2  # Shield facing right
		Global.Direction.UP:
			sprite.frame = 3  # Shield facing up (away from camera)
		Global.Direction.DOWN:
			sprite.frame = 0  # Shield facing down (toward the camera)

	# Update the z-index based on whether it's in the foreground or background
	sprite.z_index = Global.player.z_index + 1 if foreground else Global.player.z_index - 1

func block() -> void:
	if not can_block:
		return

	# Play block sound and animation
	block_sfx.play()
	block_player.play("Block")
	await block_player.animation_finished

	can_block = false
	cooldown_timer.start()

func parry():
	reflect_sfx.play()
	# stop() first — a same-name play() does not restart a running animation;
	# value-only tracks keep the stop flush-safe.
	block_player.stop()
	block_player.play("Extend")

func _on_cooldown_timer_timeout() -> void:
	can_block = true
