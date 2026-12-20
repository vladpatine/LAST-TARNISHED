extends SceneTree
const J := preload("res://scenes/run/journey025.gd")
const RIVER := preload("res://scenes/run/river026.gd")
var errors := 0
func _initialize() -> void: call_deferred("_go")
func _assert(ok: bool, reason: String) -> void:
	if not ok:
		errors+=1
		push_error(reason)

func _go() -> void:
	var logical := Vector2i(960,540)
	var sub := SubViewport.new()
	sub.size = Vector2i(1280,720)
	sub.size_2d_override = logical
	sub.size_2d_override_stretch = true
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sub)
	var run := preload("res://scenes/run/Run.tscn").instantiate()
	sub.add_child(run)
	run.act.path = "user://qa_environment026_%d.json" % OS.get_process_id()
	run._start_wave()
	run.act.wave = 3
	run.act.capture("chapel")
	run.set_process(false)
	run.world.process_mode = Node.PROCESS_MODE_DISABLED
	var bridge := RIVER.crossing_point()
	_assert(RIVER.surface(bridge)==&"wood","bridge center is wood")
	_assert(RIVER.surface(Vector2(bridge.x+RIVER.bend_y(bridge.y+109.0),bridge.y+109.0))==&"water","river channel is water")
	_assert(RIVER.surface(bridge+Vector2(230,0))==&"","surrounding path is not water")
	var river := run.find_child("Blackwater",true,false)
	_assert(river != null,"river scene installed")
	_assert(is_instance_valid(run.get_node_or_null("World/LandmarkWatch")),"new outpost")
	_assert(is_instance_valid(run.get_node_or_null("World/LandmarkGate")),"new grave entrance")
	var dir := OS.get_environment("LT026_ART_PROBE")
	if not dir.is_empty() and DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(dir)
		var locations := {
			"start":J.site(&"start"),"bridge":bridge+Vector2(-15,0),
			"ruins":Vector2(3165,-82),"chapel":J.site(&"chapel")+Vector2(-10,-38),
			"watch":J.site(&"watch")+Vector2(10,-68),
			"crypt":Vector2(5980,280),"approach":J.site(&"approach")+Vector2(-24,-30),
			"gate":Vector2(J.GATE_X,J.trail(J.GATE_X)),
			"boss":J.site(&"boss")+Vector2(0,-20),
			"exit":Vector2(J.EXIT_X-64.0,J.trail(J.EXIT_X)),
		}
		for id: String in locations.keys():
			run.player.global_position = locations[id]
			var camera := run.player.get_node("Camera2D") as Camera2D
			camera.reset_smoothing()
			camera.force_update_scroll()
			run.act_map.reveal_near(locations[id])
			for i in range(4): await process_frame
			await RenderingServer.frame_post_draw
			var img := sub.get_texture().get_image()
			_assert(img!=null and img.save_png(dir+"/"+id+".png")==OK,"saved native "+id)
			if id=="bridge":
				await create_timer(0.30).timeout
				await RenderingServer.frame_post_draw
				var second := sub.get_texture().get_image()
				var altered := 0
				for x in range(605,676,10):
					for y in range(145,245,10):
						if img.get_pixel(x,y).is_equal_approx(second.get_pixel(x,y))==false: altered+=1
				_assert(altered>7,"river currents visibly animate")
	print("ENV026 ",errors," failures")
	run.queue_free()
	await process_frame
	quit(0 if errors==0 else 1)
