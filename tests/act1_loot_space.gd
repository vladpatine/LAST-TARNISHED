extends SceneTree

func _initialize() -> void:
	call_deferred("_probe")

func _probe() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://qa_act1_loot_reach_" + str(Time.get_ticks_usec()) + ".json"
	run._start_wave()
	run.set_process(false)
	var count := 0
	run.act.wave = 3
	run.attack.set_physics_process(false)
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	for id: String in run.loot.at:
		# Isolate mutually exclusive rewards, then let physics settle each drop.
		run.act.drops_seen.clear()
		run.loot._placed.clear()
		run.loot.activate(id)
		run.player.global_position = run.loot.at[id]
		run.get_node("Forest")._process(0.0)
		await physics_frame
		await physics_frame
		var point: Vector2 = run.loot.at[id]
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = circle
		query.collision_mask = 2
		var space: PhysicsDirectSpaceState2D = run.player.get_world_2d().direct_space_state
		var reachable := false
		for step in 24:
			var approach := point+Vector2.from_angle(step*TAU/24)*27.0
			query.transform = Transform2D(0,approach)
			if not space.intersect_shape(query,1).is_empty(): continue
			run.player.global_position = approach
			if run.loot.nearest_drop()==id:
				reachable = true
				break
		if not reachable or not run.loot._space_clear(point):
			push_error("Unreachable floor pickup "+id+" "+str(point))
			count += 1
		else:
			print("PASS loot floor ",id," at ",point)
	run.queue_free()
	await process_frame
	quit(count)
