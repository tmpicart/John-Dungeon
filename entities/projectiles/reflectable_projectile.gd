extends Node2D
class_name ReflectableProjectile

## Shared contract of the parry-reflectable shots (magic missile, arcane
## arrow): the player reference and volley telemetry, the reflect core,
## and the hitbox consume handlers. Subclasses own flight.

var reflected := false
var player: CharacterBody2D
## Volley outcome telemetry, assigned by the spawner (see VolleyReport).
var volley_report: VolleyReport

@onready var _hitbox: Area2D = $Hitbox
@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	player = Global.player as CharacterBody2D


## Volley bookkeeping: leaving the flight (any free path) retires the shot
## from its volley's live count.
func _exit_tree() -> void:
	if volley_report != null:
		volley_report.retire()


## Arrival telemetry runs in every flight mode — a routed missile that
## rounds cover and reaches the player's area is the volley succeeding —
## but never after reflection, when the shot belongs to the player.
func _track_arrival(distance_to_player: float) -> void:
	if volley_report != null and not volley_report.arrived \
			and not reflected and distance_to_player < volley_report.arrival_radius:
		volley_report.settle_arrived()


## Player contact consumes on the tick, after the physics flush: a
## same-frame parry has already set reflected and keeps the shot, while
## a blocked back-hit — damage without a parry — still pairs with the
## consume the way a plain hit does.
func _consume_on_player_contact() -> void:
	if not reflected and _hitbox.get_overlapping_bodies().has(player):
		queue_free()


func reflect():
	reflected = true

	# The shot now belongs to the player: leave the shooter's volley so its
	# verdict settles on the pre-reflection flight only.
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

	rotation = (get_global_mouse_position() - global_position).normalized().angle()
	_on_reflected()


## Subclass tail after the cursor relaunch (the missile pins its launch
## heading and tints its flight light).
func _on_reflected() -> void:
	pass


## World-impact consume: walls and any non-player body end the flight.
## Player contact is owned by the tick sweep in _physics_process, which
## runs after the physics flush — see the sweep for why.
func _on_hitbox_body_entered(body: Node2D) -> void:
	if body != player:
		queue_free()


## Reflected consume: dying on the hurtbox that takes the damage keeps
## the consume surface identical to the damage surface. The pre-reflect
## mask carries no area bits, so this only fires after a reflect.
func _on_hitbox_area_entered(_area: Area2D) -> void:
	queue_free()
