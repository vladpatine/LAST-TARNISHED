extends SceneTree
func _initialize() -> void:
	call_deferred("_render_map")

func _render_map() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280,720)
	viewport.size_2d_override = Vector2i(960,540)
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var run: Node = preload("res://scenes/run/Run.tscn").instantiate()
	viewport.add_child(run)
	run.act.path = "user://atlas027_render_%s.json" % OS.get_process_id()
	run._start_wave()
	run.act.wave = 2
	run.player.global_position = Vector2(2470,130)
	var atlas: CanvasLayer = run.journey.atlas
	atlas.reveal(&"junction","Развилка",run.J.site(&"junction"))
	atlas.reveal(&"bridge","Деревянный мост",Vector2(2190.0,run.J.trail(2190.0)))
	await process_frame
	await process_frame
	atlas._toggle()
	for i in range(3):
		await process_frame
		await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	print("ATLAS 0.27 visible=",atlas.window.visible," size=",image.get_size())
	var err := image.save_png(args[0])
	quit(err if atlas.window.visible else 3)
