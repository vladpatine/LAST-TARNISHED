extends SceneTree
## Staged views only. The journey driver is a separate input-only test.
func _initialize() -> void: call_deferred("_go")
func _go() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://visual031_%d.json" % OS.get_process_id()
	run._start_wave()
	run.set_process(false)
	run.attack.set_physics_process(false)
	var j = run.J
	for x in [0,775,2190,3450,5790,9430]:
		run.player.global_position = Vector2(x,j.trail(x) if x!=3450 else -131.0)
		run.player.get_node("Camera2D").reset_smoothing()
		run._refresh_act_hud()
		for t in 18: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("../Build031/view%d.png"%x)
	run.get_node("ActPolishUI")._open_settings()
	for t in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("../Build031/settings.png")
	run.queue_free()
	await process_frame
	quit()
