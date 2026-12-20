extends SceneTree
func _initialize() -> void:
	call_deferred("_go")

func _go() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	run.act.path = "user://qa_024_chase.json"
	run._start_wave()
	run.set_process(false) # Keep the navigation probe independent of route transitions.
	run.encounter = "navigation_probe"
	var chapel: Node2D = run.chapel
	var center: Vector2 = run.J.chapel_entry()
	run.attack.set_physics_process(false)
	var player: CharacterBody2D = run.player
	var failures := 0
	for side in [-1.0,1.0]:
		player.global_position = center+Vector2(0,14)
		var at := center+Vector2(124*side,45)
		var unit: Node2D = run.waves.spawn_unit("armored_knight",at,false)
		var start: Vector2 = unit.global_position
		var best := INF
		for i in range(390):
			player.invulnerability = 0.3
			await physics_frame
			best = minf(best,unit.global_position.distance_to(player.global_position))
			if best < 55.0:
				break
		var travelled: float = unit.global_position.distance_to(start)
		print("CHAPEL CHASE side=",side," min_distance=",best," travelled=",travelled)
		if best >= 67.0:
			failures += 1
		unit.queue_free()
		await physics_frame
	run.queue_free()
	await process_frame
	quit(failures)
