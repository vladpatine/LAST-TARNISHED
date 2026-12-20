extends SceneTree
const RUN := preload("res://scenes/run/Run.tscn")
const J := preload("res://scenes/run/journey025.gd")

func _initialize() -> void:
	call_deferred("_go")

func _go() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280,720)
	vp.size_2d_override = Vector2i(960,540)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var run := RUN.instantiate()
	vp.add_child(run)
	run.act.path = "user://visual_enemies028_%d.json" %OS.get_process_id()
	run._start_wave()
	run.set_process(false)
	var pos := J.site(&"boss")+Vector2(-105,12)
	run.player.global_position = pos
	run.player.set_physics_process(false)
	var cam: Camera2D = run.player.get_node("Camera2D")
	cam.reset_smoothing()
	cam.force_update_scroll()
	run.act_map.reveal_near(pos)
	run._start_boss()
	run._refresh_act_hud()
	var b: Node
	for foe in get_nodes_in_group("attack_targets"):
		if foe.has_method("_draw_shards"):
			b=foe
			break
	if not is_instance_valid(b):
		push_error("No Warden in native preview")
		quit(1)
		return
	b.set_physics_process(false)
	b.take_hit(17)
	b.cycle=4
	b.facing=Vector2.LEFT
	b._begin_attack()
	for i in range(168):
		b._physics_process(.00833333)
	var output := OS.get_environment("TEMP").replace("\\","/")+"/LT028-enemies-native.png"
	for i in range(10):
		await process_frame
		await RenderingServer.frame_post_draw
	var png := vp.get_texture().get_image()
	if png.is_empty() or png.save_png(output) != OK:
		push_error("No native image")
		quit(2)
		return
	print("ENEMIES NATIVE render ",png.get_size()," with ",b.shards.size()," spells and screen-space HUD")
	run.queue_free()
	await process_frame
	quit(0)
