extends SceneTree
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
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	vp.add_child(run)
	run.act.path="user://qa_ember_native029_%d.json"%OS.get_process_id()
	run._start_wave()
	run.set_process(false)
	run.act.wave=1
	var lair := J.site(&"boar_ember")
	var a: CharacterBody2D = run.player
	a.global_position=lair+Vector2(122,-68)
	a.invulnerability=22.0
	var cam: Camera2D=a.get_node("Camera2D")
	cam.reset_smoothing()
	cam.force_update_scroll()
	run.act_map.reveal_near(a.global_position)
	await physics_frame
	run.journey.tick(0.05)
	var boar: Node2D=run.journey.ember_boar
	if not is_instance_valid(boar):
		push_error("No red guardian from actual route")
		quit(2)
		return
	boar.set_physics_process(false)
	a.set_physics_process(false)
	run.world.process_mode=Node.PROCESS_MODE_DISABLED
	boar.engage_count=1
	boar.modulate.a=1.0
	run._refresh_act_hud()
	var dest := OS.get_environment("TEMP").replace("\\","/")+"/LT029-Boar-"
	for key in ["tell","stomp","charge"]:
		boar.global_position=lair
		boar.wave_age=1.0
		boar.embers.clear()
		boar._begin_cast(key!="charge",boar.global_position.direction_to(a.global_position))
		var loops := 83 if key=="tell" else (121 if key=="stomp" else 119)
		for i in range(loops):
			boar._physics_process(1.0/120.0)
		var visible := false
		for j in range(4):
			await process_frame
			await RenderingServer.frame_post_draw
		var png := vp.get_texture().get_image()
		if not png.is_empty() and png.save_png(dest+key+".png")==OK:
			visible=true
		if not visible:
			push_error("Empty render "+key)
			quit(3)
			return
		print("EMBER NATIVE ",key," size=",png.get_size()," state=",boar.state)
	run.queue_free()
	await process_frame
	quit(0)
