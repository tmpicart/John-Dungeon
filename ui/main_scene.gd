extends Node2D

@onready var health_bar = $CanvasLayer/HeartBar
@onready var item_bar = $CanvasLayer/ItemBar
@onready var player: CharacterBody2D = $Character

func _ready() -> void:
	Global.player = player

	health_bar.set_max_health(player.combat.max_hp)
	health_bar.update(player.combat.hp)

	player.combat.max_hp_changed.connect(health_bar.set_max_health)
	player.combat.hp_changed.connect(health_bar.update)

	item_bar.update_bombs(player.inventory.bombs)
	item_bar.update_keys(player.inventory.keys)
	item_bar.update_boss_key(player.inventory.has_boss_key)
	item_bar.update_potions(player.inventory.potions)
	item_bar.update_coins(player.inventory.coins)

	player.inventory.bombs_changed.connect(item_bar.update_bombs)
	player.inventory.keys_changed.connect(item_bar.update_keys)
	player.inventory.boss_key_changed.connect(item_bar.update_boss_key)
	player.inventory.potions_changed.connect(item_bar.update_potions)
	player.inventory.coins_changed.connect(item_bar.update_coins)

	_bake_nav()


## Two physics frames guarantee the level's bodies are flushed into the space
## before NavBaker's prop-exclusion probes query it.
func _bake_nav() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	NavBaker.bake(self)
