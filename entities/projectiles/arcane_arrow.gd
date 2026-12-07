extends Node2D

@export var speed := 350
@export var damage: int = 1
## Missed shots self-clean even if they never leave the screen
## (e.g. spawned off-screen flying away).
@export var max_lifetime := 10.0

var player: CharacterBody2D
## Volley outcome telemetry, assigned by the spawner (see VolleyReport).
var volley_report: VolleyReport
var reflected := false
var _lifetime := 0.0
@onready var _hitbox: Area2D = $Hitbox
@onready var _sprite: Sprite2D = $Sprite2D

func _ready():
	player = Global.player as CharacterBody2D

func _physics_process(delta):
	var direction = Vector2.RIGHT.rotated(rotation)
	global_position += speed * direction * delta

	# Volley arrival telemetry (see magic_missile): never after reflection,
	# when the arrow belongs to the player.
	if volley_report != null and not volley_report.arrived and not reflected \
			and global_position.distance_to(player.global_position) \
					< volley_report.arrival_radius:
		volley_report.settle_arrived()

	# Player contact consumes on the tick, after the physics flush: a
	# same-frame parry has already set reflected and keeps the shot, while
	# a blocked back-hit — damage without a parry — still pairs with the
	# consume the way a plain hit does.
	if not reflected and _hitbox.get_overlapping_bodies().has(player):
		queue_free()

	_lifetime += delta
	if _lifetime >= max_lifetime:
		queue_free()

## Volley bookkeeping: leaving the flight retires the arrow from its
## volley's live count.
func _exit_tree() -> void:
	if volley_report != null:
		volley_report.retire()


## World-impact consume: walls and any non-player body end the flight.
## Player contact is owned by the tick sweep in _physics_process, which
## runs after the physics flush — see the sweep for why.
func _on_hitbox_body_entered(body: Node2D) -> void:
	if body != player:
		queue_free()

func _on_screen_exited() -> void:
	queue_free()

func reflect():
	reflected = true
	# The shot now belongs to the player: leave the shooter's volley.
	if volley_report != null:
		volley_report.retire()
		volley_report = null

	# The shot hurts through enemy hurtboxes and self-frees on them and on
	# walls: the consume surface equals the damage surface, so a torso pass
	# cannot pierce after dealing damage and a shin graze cannot vanish
	# without dealing any.
	_hitbox.collision_layer = 1 << 5             # Layer 6 (PlayerHitbox)
	_hitbox.collision_mask = (1 << 2) | (1 << 8) # Walls + enemy hurtboxes

	# Reflected shots read as player-owned: blue flash.
	var shader_material := _sprite.material as ShaderMaterial
	shader_material.set_shader_parameter("flash_color", Color8(0, 118, 227))
	shader_material.set_shader_parameter("flash_value", 0.60)

	var mouse_direction: Vector2 = (get_global_mouse_position() - global_position).normalized()
	rotation = mouse_direction.angle()


## Reflected consume: dying on the hurtbox that takes the damage keeps
## the consume surface identical to the damage surface. The pre-reflect
## mask carries no area bits, so this only fires after a reflect.
func _on_hitbox_area_entered(_area: Area2D) -> void:
	queue_free()
