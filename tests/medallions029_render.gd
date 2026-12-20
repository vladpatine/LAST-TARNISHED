extends SceneTree

func _initialize() -> void: call_deferred("_render")

func _frame() -> void:
	for i in range(4):
		await process_frame
		await RenderingServer.frame_post_draw

func _snap(vp: SubViewport, dir: String, state: String) -> bool:
	return vp.get_texture().get_image().save_png(dir.path_join("hud029-"+state+".png"))==OK

func _render() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280,720)
	vp.size_2d_override = Vector2i(960,540)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	vp.add_child(run)
	run.act.path = "user://medallions029_render_%s.json" % OS.get_process_id()
	run._start_wave()
	run.guide = false
	var dir: String = OS.get_cmdline_user_args()[0]
	await _frame()
	var ok: bool = _snap(vp,dir,"new-game") and not run.spell_dial.visible
	run.act.capture("chapel")
	await _frame()
	ok = _snap(vp,dir,"bell") and ok
	run.act.capture("watch")
	await _frame()
	ok = _snap(vp,dir,"both") and ok
	quit(0 if ok else 1)
