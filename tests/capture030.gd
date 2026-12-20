extends SceneTree

var problems: Array[String] = []
var units: Array[Node2D] = []
var checkpoints := 0
var shown := 0
var faded := 0

func _initialize() -> void:
	call_deferred("_verify")

func check(ok: bool, reason: String) -> void:
	checkpoints += 1
	if not ok:
		problems.append(reason)

func _fixture() -> Node:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.set_process(false)
	run.act.path = "user://qa_capture030_%d.json" % OS.get_process_id()
	run._start_wave()
	run.act.wave = 3
	run.player.set_physics_process(false)
	run.attack.set_physics_process(false)
	run.waves.set_physics_process(false)
	run.waves.foe_spawned.connect(_spawn)
	return run

func _spawn(foe: Node2D) -> void:
	units.append(foe)
	foe.set_physics_process(false)

func _drive_wave(run: Node) -> void:
	for frame in range(850):
		if run.waves.next_enemy >= run.waves.wave.size():
			break
		run.waves._physics_process(1.0/60.0)
		if run.waves.pending_time > 0.0:
			shown += 1
		if units.size() > faded and run.waves.last_entry == &"stirring":
			faded = units.size()

func _clear(run: Node, id: String, roster: Array) -> void:
	for p in range(roster.size()):
		units.clear()
		faded = 0
		shown = 0
		check(run.journey.capture_phase == p,"%s phase %d starts in order" % [id,p+1])
		check(run.waves.remaining == roster[p] and run.encounter == id,"%s phase %d count" % [id,p+1])
		run._refresh_act_hud()
		check(run.objective.text.contains("%d/3" % (p+1)) and run.objective.text.contains("Подкрепление"),"phase and incoming count visible")
		_drive_wave(run)
		check(units.size() == roster[p] and faded == roster[p] and shown > 0,"all enemies enter with visible anticipation")
		check(units.size() >= 5,"real concurrent groups")
		var types: Array[StringName] = []
		var space: PhysicsDirectSpaceState2D = run.get_world_2d().direct_space_state
		for foe in units:
			if not types.has(foe.variant):
				types.append(foe.variant)
			check(run.waves.spawn_clearance.open(space,foe.global_position),"spawn outside solid terrain")
			check(space.intersect_ray(PhysicsRayQueryParameters2D.create(foe.global_position,run.player.global_position,2)).is_empty(),"reachable entry to defended yard")
			check(foe.global_position.distance_to(run.player.global_position) >= 60.0,"no enemy spawns on hero")
		check(types.size() >= 2 and (p < 2 or &"grave_champion" in types),"mixed formation with elite finale")
		run._refresh_act_hud()
		check(run.objective.text.contains("%d в бою" % roster[p]),"living count is visible")
		for foe in units:
			foe.take_hit(999)
		check(run.outpost_return == (id if p == 2 else ""),"capture not awarded before the last phase")
		await process_frame
	check(run.encounter == "" and run.journey.capture_phase == -1,"completion stops the scheduler")
	check(not run.act.held(id),"binding the site needs player return")
	run.player.global_position = run.chapel.capture_point() if id == "chapel" else run.journey.pos(id)
	run.journey.route()
	check(run.act.held(id) and run.outpost_return == "" and run.act.checkpoint == id,"capture completes at site and checkpoints")
	var gold: int = run.act.gold
	run._capture(id)
	check(run.act.gold == gold,"no duplicate capture reward")

func _verify() -> void:
	var run := _fixture()
	await physics_frame
	var entry: Vector2 = run.J.chapel_entry()
	run.player.global_position = entry
	run.journey.route()
	check(run.encounter == "chapel","chapel trigger from route")
	run.waves._physics_process(3.0)
	check(run.waves.pending_time > 0.0,"entry tell before retreat cancellation")
	run.player.global_position = entry+Vector2(-600,0)
	run.journey.route()
	check(run.encounter == "" and run.waves.pending_time == 0.0 and run.waves.remaining == 0,"retreat cancels pending reinforcements")
	run.player.global_position = entry
	run.journey.route()
	check(run.journey.capture_phase == 0,"retake restarts from phase one")
	await _clear(run,"chapel",[5,6,7])
	run.player.global_position = run.journey.pos("watch")
	run._interact()
	check(run.encounter == "watch","watch triggers through actual interact")
	await _clear(run,"watch",[6,7,8])
	check(run.act.territory == 2 and run.act.gold == 20,"both helps and permanent rewards")
	run.queue_free()
	await process_frame
	print("CAPTURE030 ", "PASS %d assertions" % checkpoints if problems.is_empty() else problems)
	quit(0 if problems.is_empty() else 1)
