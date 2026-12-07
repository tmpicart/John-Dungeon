extends Node2D
class_name PlayerCombat

signal hp_changed(current_hp: int)
signal max_hp_changed(max_hp: int)

@export var max_hp: int = 3:
	set(value):
		max_hp = value
		max_hp_changed.emit(value)

var hp: int = 3
var blocking: bool = false
var is_hit: bool = false
var is_dead: bool = false
var disabled: bool = false

@onready var weapon: Node = $Weapon
@onready var shield: Shield = $Shield
@onready var ouch_sfx: AudioStreamPlayer = $"../ouch_sfx"
@onready var animation = $"../PlayerAnimation"
@onready var hurtbox: PlayerHurtbox = $"../Hurtbox"
@onready var player = get_parent()
@onready var camera: Camera2D = $"../Camera2D"


func _ready():
	hp = max_hp
	max_hp_changed.emit(max_hp)
	hp_changed.emit(hp)

## Unit vector from the player toward the mouse cursor; feeds the parry cone.
func aim_direction() -> Vector2:
	return (get_global_mouse_position() - player.global_position).normalized()

func attack():
	if is_dead or disabled:
		return
	weapon.enable_hitbox()
	await animation.play_attack()
	weapon.disable_hitbox()

func block():
	if blocking or is_dead or disabled:
		return
	blocking = true
	# 1.5× hurtbox scale widens the parry catch while the guard is up.
	hurtbox.scale = Vector2(1.5, 1.5)
	await animation.play_block()
	hurtbox.scale = Vector2(1, 1)
	blocking = false

func take_damage(dmg: int):
	if is_hit or is_dead or disabled:
		return

	is_hit = true
	ouch_sfx.play()

	player.set_collision_layer_value(1, false)
	player.set_collision_mask_value(2, false)

	hp -= dmg
	hp_changed.emit(hp)

	if hp > 0:
		camera.frame_freeze(dmg)
		await animation.play_hit()
	else:
		camera.frame_freeze(dmg*2)
		kill()

	player.set_collision_layer_value(1, true)
	player.set_collision_mask_value(2, true)

	is_hit = false

func heal(amount: int):
	if is_dead or disabled:
		return
	hp = clamp(hp + amount, 0, max_hp)
	hp_changed.emit(hp)

## Raises the weapon one level.
func upgrade_weapon() -> void:
	weapon.upgrade()

func kill():
	is_dead = true
	weapon.disable_hitbox()
	animation.play_death()
	player.on_player_death()

func set_disabled(value: bool):
	disabled = value
