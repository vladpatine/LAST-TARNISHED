extends SceneTree
const J := preload("res://scenes/run/journey025.gd")
const RIVER := preload("res://scenes/run/river026.gd")
func _initialize() -> void:
	call_deferred("_go")

func _go() -> void:
	var out := OS.get_environment("TEMP").replace("\\","/")+"/LT026-Visual"
	DirAccess.make_dir_recursive_absolute(out)
	var viewport := SubViewport.new()
	var hd := not "--720" in OS.get_cmdline_user_args()
	var res := "1080" if hd else "720"
	viewport.size = Vector2i(1920,1080) if hd else Vector2i(1280,720)
	viewport.size_2d_override = Vector2i(960,540)
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var run := preload("res://scenes/run/Run.tscn").instantiate()
	viewport.add_child(run)
	run.act.path = "user://visual026_%d.json" % OS.get_process_id()
	run._start_wave()
	run.set_process(false)
	run.world.process_mode = Node.PROCESS_MODE_DISABLED
	var points := [Vector2(1200,-164),Vector2(2190,J.trail(2190)),J.site(&"chapel")+Vector2(25,88),J.site(&"watch")+Vector2(35,-27),J.site(&"chain"),J.site(&"pyre"),J.site(&"boss")+Vector2(-125,0)]
	var names := ["fog","bridge","sanctuary","watch","chain","pyre","boss"]
	for i in range(points.size()):
		var at: Vector2 = points[i]
		run.player.global_position = at
		var camera := run.player.get_node("Camera2D") as Camera2D
		camera.reset_smoothing()
		camera.force_update_scroll()
		run.act_map.reveal_near(at)
		if i == 6:
			run._start_boss()
		run._refresh_act_hud()
		for n in range(4):
			await process_frame
			await RenderingServer.frame_post_draw
		var img := viewport.get_texture().get_image()
		if img.is_empty() or img.save_png(out.path_join(res+"-"+names[i]+".png")) != OK:
			push_error("No native image: "+names[i])
			quit(2)
			return
		print("VISUAL ",res," ", names[i], " size=", img.get_size())
	print("RIVER wood=",RIVER.surface(Vector2(2190,J.trail(2190)))," off deck=",RIVER.surface(Vector2(2190,J.trail(2190)+90.0)))
	run.queue_free()
	await process_frame
	quit()
