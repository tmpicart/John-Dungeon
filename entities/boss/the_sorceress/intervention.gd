extends State

## Phase transition cutscene: warning glyph, falling light, then a rotating
## wave barrage before phase 2 arms.

@export var cast_state: State
@export var intervention_light: PackedScene
@export var glyph: PackedScene
@export var force_wave: PackedScene
@export var warning_duration := 1.5
@export var light_linger := 0.5
@export var barrage_rounds := 15
@export var delay_between_rounds := 0.3

var boss: TheSorceress
var _waves_left := 0
var _rotation_offset := 0.0

func _ready() -> void:
	boss = actor

func enter() -> void:
	boss.velocity = Vector2.ZERO
	boss.is_glide = true

	if glyph:
		var warning = glyph.instantiate()
		warning.scale = Vector2(4, 4)
		get_tree().current_scene.add_child(warning)
		warning.global_position = boss.global_position + Vector2(-5, -5)

	get_tree().create_timer(warning_duration).timeout.connect(_drop_light)

func _drop_light() -> void:
	if boss.is_dead:
		return
	if intervention_light:
		var light = intervention_light.instantiate()
		get_tree().current_scene.add_child(light)
		light.global_position = boss.global_position + Vector2(0, -40)

	boss.is_glide = false
	get_tree().create_timer(light_linger).timeout.connect(_start_barrage)

func _start_barrage() -> void:
	if boss.is_dead:
		return
	_waves_left = barrage_rounds
	_rotation_offset = 0.0
	_fire_wave_round()

func _fire_wave_round() -> void:
	if _waves_left <= 0 or force_wave == null:
		_finish()
		return
	for wave_index in 3:
		var proj = force_wave.instantiate()
		get_tree().current_scene.add_child(proj)
		proj.scale = Vector2(2, 2)
		proj.global_position = boss.global_position
		proj.global_rotation = deg_to_rad(_rotation_offset + wave_index * 120.0)
	_waves_left -= 1
	get_tree().create_timer(delay_between_rounds).timeout.connect(_next_wave_round)

func _next_wave_round() -> void:
	if boss.is_dead:
		return
	_fire_wave_round()

func _finish() -> void:
	boss.phase2 = true
	transition_to(cast_state)