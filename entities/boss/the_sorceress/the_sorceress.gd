extends BaseEnemy
class_name TheSorceress

## Boss body on the enemy framework: non-interruptible (hits flash + damage
## only), with the phase-2 gate here. Fight choreography lives in the state
## bundle (Engage/Cast pickers plus the attack states); she engages from spawn.

@export var phase_transition_hp := 75

var phase2 = false
var is_glide = false
var exposed = false
var _expose_id := 0

@onready var flash_player: AnimationPlayer = $FlashPlayer
@onready var slide_hitbox: EnemyHitbox = $"Slide Hitbox"
@onready var melee_hitbox: EnemyHitbox = $"Melee Hitbox"
@onready var beam_cast: RayCast2D = $BeamRaycast
@onready var beam_line: Line2D = $BeamRaycast/BeamLine
@onready var beam_particles: GPUParticles2D = $BeamRaycast/GPUParticles2D

## The non-interruptible invariant belongs to the class, not the scene.
func _init() -> void:
	interruptible = false

## Phase-2 gate shared by the Engage/Cast pickers.
func should_transition_phase() -> bool:
	return hp <= phase_transition_hp and not phase2

## A live attack surface must not survive into the death animation.
func kill():
	_expose_id += 1
	exposed = false
	_reset_flash()
	disable_attack_surfaces()
	# A corpse has no state ticks — no picker rolls, swings, or beams after death.
	state_control.set_physics_process(false)
	state_control.set_process(false)
	super()

## Parry response: a stagger — the current animation freezes on the yellow
## pulse and she cannot act for the duration (doubled damage while exposed).
func stun() -> void:
	if is_dead or stunned:
		return
	disable_attack_surfaces()
	_cancel_flows()
	state_control.transition_to(stun_state)

## Attack surfaces live outside animations (slides), inside their animation
## tracks (melee swing), or on the beam ray; none may survive an interrupt or death.
func disable_attack_surfaces() -> void:
	is_glide = false
	slide_hitbox.set_active(false)
	melee_hitbox.set_active(false)
	# set_enabled only flips flags and clears `collided` — flush-safe from the
	# Hurtbox signal, no space query.
	beam_cast.enabled = false
	beam_line.visible = false
	beam_particles.emitting = false

## Vulnerable window: yellow pulse + doubled damage. Used by the stagger state
## and the beam's recovery timeout. Nothing interrupts her attacks. The
## connection dies with the node, so a death inside the window cannot resume
## on a freed instance.
func begin_exposure(duration: float) -> void:
	_expose_id += 1
	exposed = true
	flash_player.play("Vulnerable")
	get_tree().create_timer(duration).timeout.connect(_end_exposure.bind(_expose_id))

func _end_exposure(id: int) -> void:
	if id != _expose_id:
		return
	exposed = false
	_reset_flash()

## Restores the flash material after a looping vulnerable animation.
func _reset_flash() -> void:
	flash_player.stop()
	var sprite_material := ($Sprite2D as Sprite2D).material as ShaderMaterial
	sprite_material.set_shader_parameter("flash_color", Color.WHITE)
	sprite_material.set_shader_parameter("flash_value", 0.0)

func take_damage(dmg: int, from_position: Vector2 = Vector2.INF) -> void:
	if exposed:
		dmg *= 2
	super(dmg, from_position)

## Parallel flash channel: action animations keep playing through hits. A hit
## during a vulnerable window interrupts the pulse and then resumes it.
func _play_hit_flash() -> void:
	flash_player.play("OnHit")
	await flash_player.animation_finished
	if exposed and not is_dead:
		flash_player.play("Vulnerable")

func handle_animations(_delta: float) -> void:
	# Her only locomotion animation is the glide loop; walking plays Idle.
	if is_glide:
		animation_player.play("Move")
	elif velocity.length() > 0:
		animation_player.play("Idle")

	if abs(velocity.x) > FLIP_THRESHOLD:
		if velocity.x < 0:
			$Sprite2D.scale.x = -1
		else:
			$Sprite2D.scale.x = 1