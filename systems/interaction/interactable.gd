extends Area2D
class_name Interactable

## Proximity interaction surface. Registers with the InteractionManager while
## the player overlaps it and `enabled` is true; the manager prompts for and
## triggers the nearest one. With `auto_pickup` the `interacted` signal fires
## on contact itself (no prompt, no keypress).

signal interacted

## Seconds a flashed prompt message shows (see flash_prompt).
const MESSAGE_TIME := 1.0

## Cache of measured opaque-frame bounds, keyed per texture and
## scanned window.
static var _used_rect_cache := {}

@export var prompt: String = ""
## Screen-space nudge applied after the prompt anchor (negative y = up).
## Anchoring itself is automatic — the prompt floats above the owner's
## visible sprites; without any, it anchors to the area origin. The
## InteractionManager adds its own gap above the anchor.
@export var prompt_offset: Vector2 = Vector2(0, 0)
@export var enabled: bool = true:
	set(value):
		enabled = value
		_refresh_registration()
@export var one_shot: bool = false
@export var auto_pickup: bool = false

var _in_range := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func try_interact() -> bool:
	if not enabled:
		return false
	if one_shot:
		enabled = false
	interacted.emit()
	return true


func _refresh_registration() -> void:
	if not enabled or not _in_range:
		InteractionManager.unregister_area(self)
	elif auto_pickup:
		# Re-check on enable: an item may settle on a standing player after
		# body_entered already fired while collection was gated.
		try_interact()
	else:
		InteractionManager.register_area(self)


## Flash a temporary message over the prompt (the locked-prompt feedback
## shared by the door and chest owners).
func flash_prompt(message: String, seconds: float = MESSAGE_TIME) -> void:
	var previous := prompt
	prompt = message
	InteractionManager.refresh_prompt()
	get_tree().create_timer(seconds).timeout.connect(_restore_prompt.bind(previous, prompt))


func _restore_prompt(previous: String, flashed: String) -> void:
	# A second flash inside the window already re-flashed; only clear
	# while the message is still showing.
	if prompt == flashed:
		prompt = previous
		InteractionManager.refresh_prompt()


func _on_body_entered(body: Node2D) -> void:
	if not _is_player(body):
		return
	_in_range = true
	if auto_pickup:
		try_interact()
	else:
		_refresh_registration()


func _on_body_exited(body: Node2D) -> void:
	if not _is_player(body):
		return
	_in_range = false
	_refresh_registration()


## Contact identity is collision layer 1; groups stay broadcast-only (D-9).
func _is_player(body: Node2D) -> bool:
	var collider := body as CollisionObject2D
	return collider != null and collider.get_collision_layer_value(1)


func _exit_tree() -> void:
	InteractionManager.unregister_area(self)


## World anchor for the prompt: top-center of the owner's visible
## sprites (rotation/scale proof), or the area origin when there is no art
## to measure. The manager applies its own gap and the screen-space nudge.
func prompt_anchor_position() -> Vector2:
	var bounds := _owner_visual_bounds()
	if bounds.size == Vector2.ZERO:
		return global_position
	return Vector2(bounds.position.x + bounds.size.x / 2.0, bounds.position.y)


func _owner_visual_bounds() -> Rect2:
	var owner_root := get_parent() as Node2D
	if owner_root == null:
		return Rect2()
	var sprites: Array[Sprite2D] = []
	_collect_sprites(owner_root, sprites)
	var bounds := Rect2()
	for sprite in sprites:
		var rect := _global_sprite_rect(sprite)
		if rect.size == Vector2.ZERO:
			continue
		bounds = rect if bounds.size == Vector2.ZERO else bounds.merge(rect)
	return bounds


func _collect_sprites(root: Node, into: Array[Sprite2D]) -> void:
	for child in root.get_children():
		if child == self:
			continue
		if child is CanvasLayer or child is Control:
			# UI subtrees (dialogue boxes, shops) never contribute to
			# the world anchor, however they are parented.
			continue
		if child is Sprite2D and child.texture != null and child.is_visible_in_tree():
			into.append(child)
		_collect_sprites(child, into)


## Opaque-pixel bounds of the sprite's current frame, in global space.
## Sheets carry transparent headroom (character frames especially), so the
## prompt hugs the drawn art instead of the frame rectangle.
func _global_sprite_rect(sprite: Sprite2D) -> Rect2:
	var used := _frame_used_rect(sprite)
	if used.size == Vector2i.ZERO:
		return Rect2()
	var frame_size := _frame_pixel_size(sprite)
	if sprite.flip_h:
		used.position.x = frame_size.x - used.end.x
	if sprite.flip_v:
		used.position.y = frame_size.y - used.end.y
	var base := sprite.get_rect()
	var ratio := base.size / Vector2(frame_size)
	var local := Rect2(
		base.position + Vector2(used.position) * ratio,
		Vector2(used.size) * ratio,
	)
	var lo := sprite.to_global(local.position)
	var hi := lo
	for extent in [Vector2(local.size.x, 0), Vector2(0, local.size.y), local.size]:
		var point := sprite.to_global(local.position + extent)
		lo = lo.min(point)
		hi = hi.max(point)
	return Rect2(lo, hi - lo)


## Sheet-grid cell size in pixels. Truncation is intended: shipped sheets
## divide exactly into their hframes/vframes grids.
func _frame_pixel_size(sprite: Sprite2D) -> Vector2i:
	if sprite.region_enabled:
		return Vector2i(sprite.region_rect.size)
	var size := sprite.texture.get_size()
	var grid := Vector2(maxi(sprite.hframes, 1), maxi(sprite.vframes, 1))
	# floori truncates in-function, avoiding NARROWING_CONVERSION.
	return Vector2i(floori(size.x / grid.x), floori(size.y / grid.y))


## Opaque bounds of the current frame, in frame-local sheet pixels,
## cached per texture and scanned window. Zero-size when the frame has no
## opaque pixels.
func _frame_used_rect(sprite: Sprite2D) -> Rect2i:
	var texture := sprite.texture
	var frame_size := _frame_pixel_size(sprite)
	var origin := frame_size * sprite.frame_coords
	if sprite.region_enabled:
		# Region sprites draw region_rect directly — frames do not apply.
		origin = Vector2i(sprite.region_rect.position)
	# Key on the scanned window, not the frame alone: shared sheets can be
	# cut into different grids (or region-sliced) per consumer, so the same
	# texture + frame_coords pair can describe different pixel windows.
	var cache_key := "%s|%d|%s|%dx%d" % [texture.resource_path,
			texture.get_instance_id(), origin, frame_size.x, frame_size.y]
	if _used_rect_cache.has(cache_key):
		return _used_rect_cache[cache_key]
	var image := texture.get_image()
	var lo := Vector2i(frame_size)
	var hi := Vector2i(-1, -1)
	if image != null:
		for y in frame_size.y:
			for x in frame_size.x:
				if image.get_pixel(origin.x + x, origin.y + y).a > 0.01:
					lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
					hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	var used := Rect2i()
	if hi.x >= 0:
		used = Rect2i(lo, hi - lo + Vector2i.ONE)
	_used_rect_cache[cache_key] = used
	return used
