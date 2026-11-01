extends EnemyHitbox
class_name EnemyContactHitbox

## Always-on contact surface (green slime). Damage routing stays with
## PlayerHurtbox; this script only owns cadence: area_entered is edge-
## only and the physics pair cache can read empty while overlap
## persists (i-frame layer toggles), so cooldown expiry re-drives
## contact_hit through a live space-state query — a grind ticks on
## cadence, not once per approach.

const RETRY_INTERVAL := 0.1
const HURTBOX_MASK := 1 << 6 # PlayerHurtbox

@export var rearm_cooldown := 0.9

var _rearm_clock := 0.0


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if _rearm_clock <= 0.0:
		return
	_rearm_clock -= delta
	if _rearm_clock <= 0.0 and not (owner as BaseEnemy).is_dead:
		_tick_still_overlapping()


func _on_area_entered(area: Area2D) -> void:
	if _rearm_clock > 0.0 or not area is PlayerHurtbox:
		return
	_rearm_clock = rearm_cooldown


func _tick_still_overlapping() -> void:
	var hurtbox := _hittable_hurtbox()
	if hurtbox == null:
		# Nothing damageable right now — surface off, no overlap, or
		# i-frames; retry shortly instead of stalling.
		_rearm_clock = RETRY_INTERVAL
		return
	hurtbox.contact_hit(self)
	_rearm_clock = rearm_cooldown


func _hittable_hurtbox() -> PlayerHurtbox:
	var shape_node := $CollisionShape2D as CollisionShape2D
	if shape_node.disabled:
		return null
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape_node.shape
	query.transform = shape_node.global_transform
	query.collision_mask = HURTBOX_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		var area := hit.collider as Area2D
		if area is PlayerHurtbox and not (area.get_owner().combat as PlayerCombat).is_hit:
			return area
	return null