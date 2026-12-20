extends SceneTree

class Target:
	extends Node2D
	var bites := 0
	func take_damage(amount: int, _reason: String, _aim: Vector2, _force := 0.0) -> void:
		if amount > 0:
			bites += 1

class Vision:
	extends Node2D
	var conceal := false
	func is_visually_hidden(at: Vector2) -> bool:
		return conceal and at.length() > 278.0

class Fixture:
	extends Node2D
	var act_map: Node

const WAVES := preload("res://scripts/spawning/forest_waves.gd")
var errors: Array[String] = []
var steps := 0
var deaths := 0
var waves_cleared := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		errors.append(message)

func _run() -> void:
	var fixture := Fixture.new()
	root.add_child(fixture)
	fixture.act_map = Vision.new()
	fixture.add_child(fixture.act_map)
	var world := Node2D.new()
	fixture.add_child(world)
	var target := Target.new()
	world.add_child(target)
	var waves := WAVES.new()
	waves.target = target
	world.add_child(waves)
	waves.wave_cleared.connect(func(): waves_cleared += 1)
	await physics_frame
	check(WAVES.WAVES[0][0]=="wolf_black" and WAVES.WAVES[2][0]=="boar_forest","animals missing from main route")
	for id in ["wolf_black","wolf_white","boar_forest"]:
		var wolf := waves.spawn_unit(id,Vector2(-215,0),false)
		var prior_steps := steps
		var prior_hits := target.bites
		var frames := {}
		wolf.footstep.connect(func(_p: Vector2,_id: StringName):steps += 1)
		wolf.defeated.connect(func():deaths+=1)
		for tick in range(220):
			await physics_frame
			frames[wolf.gait_frame] = true
		for frame in [0,1,2,3,4]:
			check(frames.has(frame),id+": no state animation frame "+str(frame))
		check(steps>prior_steps,id+": no audible paw contact")
		check(target.bites>prior_hits,id+": no pounce damage")
		wolf.take_hit(999)
		wolf.take_hit(999)
		check(wolf.gait_frame==5,id+": no fall animation")
		check(wolf.voice.stream==wolf.WHIMPER,id+": death sound not triggered")
		for tick in range(33):
			await process_frame
		check(wolf.gait_frame==6 and not wolf.is_in_group("attack_targets"),id+": no non-attacking corpse")
		wolf.queue_free()
		await process_frame
	check(deaths==3,"wolf defeated did not fire exactly once per enemy")
	waves.begin_encounter(["wolf_black"],Vector2(80.0,0.0),0.9)
	var rustled := false
	var appeared := false
	for tick in range(130):
		await physics_frame
		if waves.pending_time > 0.0:
			rustled = true
			check(waves.get_child_count()==0,"visible enemy appeared before rustle finished")
		if waves.get_child_count()>0:
			appeared = true
			check(waves.last_entry==&"stirring","visible enemy lacked emergence mode")
			waves.get_child(0).take_hit(999)
			break
	check(rustled and appeared and waves_cleared==1,"visible emergence or counted defeat failed")
	waves.get_child(0).queue_free() if waves.get_child_count()>0 else null
	await process_frame
	fixture.act_map.conceal=true
	waves.begin_encounter(["wolf_white"],Vector2(0.0,0.0),0.9)
	for tick in range(65):
		await physics_frame
	check(waves.last_entry==&"hidden","concealed spawn did not prefer fog")
	check(waves.get_child_count()==1 and waves.get_child(0).global_position.length()>272.0,"concealed entry incorrectly appeared in sight")
	waves.reset_active()
	await process_frame
	target.global_position=Vector2(2305.0,99.0)
	waves.encounter_variation="bridge"
	var approved: Vector2 = waves._visible_entry(Vector2(2050.0,88.0))
	check(approved.x >= 2190.0 and waves.RIVER.surface(approved)!=&"water","bridge spawn must stay on the reachable same bank")
	fixture.queue_free()
	await process_frame
	if not errors.is_empty():
		for message in errors:
			push_error(message)
		quit(1)
		return
	print("WILDLIFE027 PASS: two wolves and boar using approved frames, charge/pounce, foley, counted spawning, and main-route rosters")
	quit(0)