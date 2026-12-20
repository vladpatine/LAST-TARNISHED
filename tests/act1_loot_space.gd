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
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	for id: String in run.loot.at:
		run.loot.activate(id)
		var point: Vector2 = run.loot.at[id]
		var player_position: Vector2 = point + Vector2(-26.0,0.0)
		run.player.global_position = player_position
		run.get_node("Forest")._process(0.0)
		await physics_frame
		await physics_frame
		var space: PhysicsDirectSpaceState2D = run.player.get_world_2d().direct_space_state
		var shape_query := PhysicsShapeQueryParameters2D.new()
		shape_query.shape = circle
		shape_query.collision_mask = 2
		shape_query.transform = Transform2D(0, point)
		var blocked := not space.intersect_shape(shape_query, 1).is_empty()
		var pickup_is_available: bool = run.loot.nearest_drop() == id
		if blocked or not pickup_is_available:
			push_error("Location invalid " + id + " blocked=" + str(blocked) + " interactable=" + str(pickup_is_available))
			count += 1
		else:
			print("PASS loot floor " + id)
	run.queue_free()
	await process_frame
	quit(count)

