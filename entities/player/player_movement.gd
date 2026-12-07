extends Node

# Rates scale with the velocity range so input responsiveness stays constant.
@export var acceleration: int = 1000
@export var max_speed: int = 100
@export var dash_speed: int = 200

var friction: float = 0.0
var decay_factor: float = 800
var velocity: Vector2 = Vector2.ZERO
var mov_direction: Vector2 = Vector2.ZERO
var dash_direction: Vector2 = Vector2.ZERO

var is_dashing: bool = false
var can_dash: bool = true
var disabled: bool = false

@onready var dash_cooldown_timer = $"Dash Cooldown"
@onready var player: CharacterBody2D = get_parent()
@onready var animation = $"../PlayerAnimation"
@onready var dash_sfx = $"../dash_sfx"

func _ready() -> void:
	# Exported overrides apply after member initializers.
	friction = max_speed * 8

func set_disabled(value: bool):
	disabled = value

func move(delta):
	if disabled:
		player.velocity = Vector2.ZERO
		return

	mov_direction = Vector2(
		Input.get_action_strength("right") - Input.get_action_strength("left"),
		Input.get_action_strength("down") - Input.get_action_strength("up")
	).normalized()

	if not is_dashing:
		if velocity.length() > max_speed:
			velocity = velocity.move_toward(mov_direction * max_speed, decay_factor * delta)
		else:
			if mov_direction != Vector2.ZERO:
				velocity = velocity.move_toward(mov_direction * max_speed, acceleration * delta)
			else:
				velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	player.velocity = velocity
	player.move_and_slide()

func dash():
	if can_dash and mov_direction != Vector2.ZERO:
		can_dash = false
		is_dashing = true
		dash_direction = mov_direction

		velocity = dash_direction * dash_speed
		player.velocity = velocity
		player.move_and_slide()

		dash_sfx.play()
		await animation.play_dash_animation(dash_direction)

		is_dashing = false
		dash_cooldown_timer.start()

func _on_dash_cooldown_timeout() -> void:
	can_dash = true
