extends State

## Glide along the captured direction for a fixed duration, then hand off to
## `handoff_state` (the melee approach after SlideInto, the ranged picker after SlideAway).

@export var handoff_state: State
## Body-length attack surface, live only while gliding.
@export var slide_hitbox: EnemyHitbox
## Damped glide: velocity = captured direction * approach_damping.
@export var approach_damping := 1.75
@export var duration := 1.5

var boss: TheSorceress
var _direction := Vector2.ZERO

func _ready() -> void:
	boss = actor

func enter() -> void:
	var player := Global.player as CharacterBody2D
	if player == null:
		transition_to(handoff_state)
		return
	boss.is_glide = true
	slide_hitbox.set_active(true)
	_direction = player.global_position - boss.global_position
	get_tree().create_timer(duration).timeout.connect(_end_glide)

func _end_glide() -> void:
	transition_to(handoff_state)

func exit() -> void:
	# A stagger mid-glide must not leave the slide surface live or the flag set.
	boss.is_glide = false
	slide_hitbox.set_active(false)

func physics_update(_delta: float) -> void:
	boss.velocity = _direction * approach_damping