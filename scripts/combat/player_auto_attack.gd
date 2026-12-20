extends Node2D

signal swung(direction: Vector2)
signal styled_swing(direction: Vector2, style: int, reach: float)
signal impact(target: Node, blocked: bool)
signal edge_connected(point: Vector2, heading: Vector2, blocked: bool, weight: float)
signal cancelled

const TIMINGS := [0.12, 0.10, 0.16, 0.22]
const MACE_TIMINGS := [0.18, 0.16, 0.21, 0.28]
var mace := false
const HALF_ARCS := [0.84, 0.75, 0.63, 0.51]
const EDGE_REACH_CAP := 86.0

func reach_now() -> float:
	return minf(attack_range, EDGE_REACH_CAP)
var weapon_equipped := true
var swing_style := 0
var attack_range := 77.0
var attack_interval := 0.73
var damage := 1
var cooldown := 0.0
var windup := 0.0
var locked: Node2D
var preferred_target: Node2D
var aim := Vector2.RIGHT
var active_style := 0

func _physics_process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if not weapon_equipped or get_parent().health <= 0:
		cancel_pending()
		return
	if windup > 0.0:
		windup = maxf(0.0, windup - delta)
		if windup == 0.0:
			_resolve()
		return
	if cooldown > 0.0:
		return
	var allowed := reach_now()
	var nearest := allowed * allowed
	var current := preferred_target
	locked = null
	for candidate in get_tree().get_nodes_in_group("attack_targets"):
		var enemy := candidate as Node2D
		if not is_instance_valid(enemy) or not _is_target(enemy):
			continue
		var distance := global_position.distance_squared_to(enemy.global_position)
		if distance > allowed * allowed:
			continue
		# Steady aim between swings: retain a sound target until a new threat is substantially closer.
		var score := distance * (0.64 if enemy == current else 1.0)
		if (score < nearest or (score == nearest and locked == null)) and not _obstructed(enemy.global_position):
			nearest = score
			locked = enemy
	if is_instance_valid(locked):
		preferred_target = locked
		aim = global_position.direction_to(locked.global_position)
		if aim.is_zero_approx():
			aim = get_parent().dash_heading
		active_style = swing_style
		swing_style = (swing_style + 1) % 4
		windup = MACE_TIMINGS[active_style] if mace else TIMINGS[active_style]
		cooldown = maxf(attack_interval, windup + 0.15)
		styled_swing.emit(aim, active_style, allowed)

func cancel_pending() -> void:
	if windup > 0.0:
		windup = 0.0
		locked = null
		cancelled.emit()

func _resolve() -> void:
	var enemy := locked
	locked = null
	swung.emit(aim)
	if not is_instance_valid(enemy) or not _is_target(enemy):
		return
	var relative := enemy.global_position - global_position
	var reach := reach_now()
	if relative.length_squared() > reach * reach or _obstructed(enemy.global_position):
		return
	if not relative.is_zero_approx() and absf(aim.angle_to(relative)) > HALF_ARCS[active_style]:
		return
	var heading := relative.normalized() if relative.length_squared() > 0.01 else aim
	var subject := get_parent()
	var weight: float = [0.45,0.57,0.65,0.94][active_style]
	if mace:
		weight = minf(1.0, weight + 0.24)
	if subject.has_method("step_into_strike") and relative.length() > 35.0:
		subject.call("step_into_strike",heading,minf(relative.length()-32.0,11.5))
	var blocked := enemy.has_method("blocks_basic_strike") and bool(enemy.call("blocks_basic_strike", global_position, active_style))
	var target_kind: String = str(enemy.get("variant")) if "variant" in enemy else ""
	var height := 14.0 if target_kind.begins_with("wolf") or target_kind.begins_with("boar") else (25.0 if enemy.has_signal("summon_requested") else 19.0)
	var point := enemy.global_position - heading*7.0 - Vector2(0,height)
	edge_connected.emit(point,heading,blocked,weight)
	if subject.has_method("brace_strike"):
		subject.call("brace_strike",blocked,weight)
	if not blocked:
		if enemy.has_method("set_hit_direction"):
			enemy.set_hit_direction(heading)
		if enemy.has_method("react_blade_029"):
			enemy.call("react_blade_029",heading,weight)
		if enemy is CharacterBody2D and not enemy.has_method("react_blade_029"):
			var mass := 0.27 if target_kind in ["armored_knight","grave_champion","boar_ember"] else (0.56 if target_kind.begins_with("boar") else 1.0)
			enemy.move_and_collide(heading * mass * (3.5+weight*5.5))
		var gear: Node = get_meta("act_loot") if has_meta("act_loot") else null
		var bonus := int(gear.call("consume_relic_bonus")) if is_instance_valid(gear) and gear.has_method("consume_relic_bonus") else 0
		if enemy.has_meta(&"act_bell_fracture"):
			if float(enemy.get_meta(&"act_bell_fracture")) > 0.0:
				bonus += 1
			enemy.remove_meta(&"act_bell_fracture")
		enemy.take_hit(damage + bonus)
		if active_style == 3:
			_cleave(enemy,heading,reach)
	impact.emit(enemy, blocked)

func _cleave(primary: Node2D, heading: Vector2, reach: float) -> void:
	# A heavy cross-cut has a small follow-through beyond its primary hit.
	# It never transfers relic bonuses, clips through walls, or generates multiple full-volume impacts.
	var options: Array[Node2D] = []
	for unit in get_tree().get_nodes_in_group("attack_targets"):
		var foe := unit as Node2D
		if foe == primary or not is_instance_valid(foe) or not _is_target(foe):
			continue
		var to_foe := foe.global_position-global_position
		if to_foe.length_squared() > pow(reach*0.90,2) or absf(heading.angle_to(to_foe)) > 0.64 or _obstructed(foe.global_position):
			continue
		options.append(foe)
	if options.is_empty():
		return
	options.sort_custom(func(a: Node2D,b: Node2D) -> bool: return global_position.distance_squared_to(a.global_position)<global_position.distance_squared_to(b.global_position))
	for i in mini(options.size(),2):
		var foe := options[i]
		if foe.has_method("blocks_basic_strike") and bool(foe.call("blocks_basic_strike",global_position,1)):
			continue
		if foe.has_method("set_hit_direction"):
			foe.set_hit_direction(global_position.direction_to(foe.global_position))
		foe.take_hit(maxi(1,floori(float(damage)*0.45)))

func _is_target(enemy: Node2D) -> bool:
	return is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.is_in_group("attack_targets") and (not "health" in enemy or enemy.health > 0)

func _obstructed(point: Vector2) -> bool:
	if point.distance_squared_to(global_position) < 1.0:
		return false
	var ray := PhysicsRayQueryParameters2D.create(global_position, point, 2)
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
