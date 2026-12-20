extends RefCounted
## Each enemy owns its physics timer: pausing the game won't eat the stun.
const KEY := &"bell_stagger_030"
const DURATION := 1.5

static func apply(enemy: Node2D) -> void:
	enemy.set_meta(KEY,DURATION)

static func tick(enemy: Node2D, dt: float) -> bool:
	if not enemy.has_meta(KEY): return false
	var left := float(enemy.get_meta(KEY))-dt
	if left <= 0.00001:
		enemy.remove_meta(KEY)
	else:
		enemy.set_meta(KEY,left)
	return true
