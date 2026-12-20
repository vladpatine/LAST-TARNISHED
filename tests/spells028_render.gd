extends SceneTree

func _initialize() -> void: call_deferred("_render")

func _render() -> void:
	var args := OS.get_cmdline_user_args()
	var wide := args.size() > 1
	var suffix := "-wide" if wide else ""
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1560,720) if wide else Vector2i(1280,720)
	viewport.size_2d_override = Vector2i(960,540)
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var run: Node = preload("res://scenes/run/Run.tscn").instantiate()
	viewport.add_child(run)
	run.act.path = "user://spell028_render_%s.json" % OS.get_process_id()
	run._start_wave()
	run.act.capture("chapel")
	run.act.capture("watch")
	run.guide = false
	run.dash_cd = 3.7
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var dir: String = args[0]
	var err := viewport.get_texture().get_image().save_png(dir.path_join("spell-dial-028%s.png" % suffix))
	run._cast_bell()
	run.spell_fx.effects[0].age = 0.125
	run.spell_fx.set_physics_process(false)
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	err = maxi(err,viewport.get_texture().get_image().save_png(dir.path_join("spell-bell-028%s.png" % suffix)))
	quit(err)
