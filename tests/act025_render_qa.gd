extends SceneTree
func _initialize() -> void: call_deferred("_go")
func _go() -> void:
	var render := SubViewport.new()
	var hd := not "--720" in OS.get_cmdline_user_args()
	render.size = Vector2i(1920,1080) if hd else Vector2i(1280,720)
	render.size_2d_override = Vector2i(960,540)
	render.size_2d_override_stretch = true
	render.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(render)
	var r := preload("res://scenes/run/Run.tscn").instantiate()
	render.add_child(r)
	r.act.path = "user://qa_native_%d.json" % OS.get_process_id()
	r._start_wave()
	r.act.wave = 3
	r.act.capture("chapel")
	r.act.take_loot("ash",2)
	r.journey.sync()
	r.set_process(false)
	r.world.process_mode = Node.PROCESS_MODE_DISABLED
	for id: String in ["start","chapel","watch","ash","approach","boss"]:
		r.player.global_position = r.act_map.position_for(StringName(id))
		if id == "boss":
			r._start_boss()
			r.boss_node.mode = 1
			r.boss_node.strike = "line"
			r.boss_node.danger_radius = 171.0
			r.boss_node.angle = PI
			r.boss_node.queue_redraw()
		var c := r.player.get_node("Camera2D") as Camera2D
		c.global_position = r.player.global_position
		c.reset_smoothing()
		c.force_update_scroll()
		r.act_map.reveal_near(r.player.global_position)
		r._refresh_act_hud()
		await process_frame
		await RenderingServer.frame_post_draw
		var img := render.get_texture().get_image()
		print(id," ",img.save_png(OS.get_environment("LOCALAPPDATA")+"/Temp/LT-025-QA/qa"+("1080" if hd else "720")+"-"+id+".png"))
	quit()
