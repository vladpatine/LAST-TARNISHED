extends SceneTree
var failures := 0
var contacts := 0
func _initialize() -> void: call_deferred("_go")
func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		push_error(label)
func _go() -> void:
	var rig := load("res://scenes/player/swordsman_visual.gd").new() as Node2D
	root.add_child(rig)
	rig.footstep.connect(func(_at: Vector2) -> void: contacts+=1)
	var dt := 1.0/60.0
	var step := Vector2(148.0*dt,0.0)
	for i in 35:
		rig.position += step
		rig.update_motion(step,dt)
	var anchor := Vector2.INF
	var drift := 0.0
	var count := contacts
	var floors := 0
	for i in 240:
		rig.position += step
		rig.update_motion(step,dt)
		var data: Dictionary = rig._foot_at(1.0)
		var boot: Vector2 = rig.position + Vector2(data.tip)
		if data.planted:
			if anchor != Vector2.INF:
				drift = maxf(drift,anchor.distance_to(boot))
			floors+=1
			anchor = boot
		else:
			anchor = Vector2.INF
	check(drift < 0.14 and floors > 90,"stance boot remains planted in world space; max drift "+str(drift))
	check(contacts-count >= 14 and contacts-count <= 17,"stable actual foot contact frequency at world speed")
	var stop := contacts
	for i in 45:
		rig.update_motion(Vector2.ZERO,dt)
	check(rig.draw_frame==0 and contacts==stop,"no slide/steps while blocked")
	rig.queue_free()
	await process_frame
	var field := load("res://scenes/run/Run.tscn").instantiate() as Node2D
	root.add_child(field)
	field.act.path = "user://qa029_footfall_%d.json" % OS.get_process_id()
	field._start_wave()
	await physics_frame
	await physics_frame
	check(field.inventory.weapon.get("id")=="greatsword" and field.loot.visible_drop_positions().is_empty(),"clean start: weapon equipped and no drops")
	field.loot.restore()
	check(field.act.drops_seen.is_empty() and field.loot.nearest_drop().is_empty(),"nothing fabricated during restore at camp")
	var actor: CharacterBody2D = field.player
	var attack: Node2D = field.attack
	attack.set_physics_process(false)
	var foe := HitDummy.new()
	root.add_child(foe)
	foe.global_position = actor.global_position+Vector2(52.0,0)
	foe.add_to_group("attack_targets")
	actor.get_node("Marker").show_strike(Vector2.RIGHT,0,attack.attack_range)
	attack.locked = foe
	attack.aim = Vector2.RIGHT
	attack._resolve()
	var visual := actor.get_node("Marker")
	var expected: int = attack.damage
	print("STRIKE debug taken=",foe.taken," base=",expected," recoil=",foe.recoil," brace=",actor.strike_plant," effect=",visual._hit_time)
	check(foe.taken==expected and foe.recoil>0 and actor.strike_plant>0 and visual._hit_time>0,"same-tick real damage, stop, physical reaction and precise impact")
	check(visual._weapon.position.distance_to(visual.to_local(visual._hit_point))>9 and absf(visual._weapon.rotation-(visual.to_local(visual._hit_point)-visual._weapon.position).angle())<.10,"blade pivots to the actual contact")
	foe.global_position = actor.global_position+Vector2(0,120)
	attack.locked = foe
	attack._resolve()
	check(foe.taken==expected,"out-of-reach target takes no damage")
	foe.block = true
	foe.global_position = actor.global_position + Vector2(43,0)
	attack.locked = foe
	attack._resolve()
	check(foe.taken==expected and visual._hit_blocked,"blocks leave directional metallic contact, no damage")
	var drop: String = field.loot._drop_bonus("ember_potion",actor.global_position+Vector2(3,0))
	check(not drop.is_empty(),"unique potion renders and persists")
	check(field.loot.try_pickup() and not field.act.bonus_drops[drop].taken,"full health doesn't waste potion")
	actor.health = 33
	check(field.loot.try_pickup() and actor.health==68 and field.act.bonus_drops[drop].taken,"potion applies 35 HP only once and leaves no inventory requirement")
	var save_err: Error = field.act.save_at("start")
	var replay = field.LEDGER.new()
	replay.path = field.act.path
	check(save_err==OK and replay.load_slot() and replay.bonus_drops[drop].taken,"potion state reloads")
	field.encounter = "forest"
	field._on_wave_cleared()
	check(field.act.wave==1 and field.act.drops_seen.has("starter") and field.loot.at.starter.x>900,"first drop earned at first encounter")
	print("COMBAT/LOOT029: ", "PASS" if failures == 0 else "FAILED", " drift=",drift," contacts=",count,"→",contacts)
	field.queue_free()
	foe.queue_free()
	await process_frame
	await process_frame
	quit(failures)
class HitDummy extends Node2D:
	var taken := 0
	var recoil := 0.0
	var block := false
	func take_hit(n: int) -> void: taken+=n
	func react_blade_029(_dir: Vector2, weight: float) -> void: recoil=weight
	func blocks_basic_strike(_at: Vector2,_style: int) -> bool: return block

