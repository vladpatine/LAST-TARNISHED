extends SceneTree
var errors := 0
func _initialize() -> void:
	call_deferred("_go")
func _assert(s: bool, reason: String) -> void:
	if not s:
		errors+=1
		push_error(reason)
func _blocked(run: Node, p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 2
	return not run.chapel.get_world_2d().direct_space_state.intersect_point(q).is_empty()
func _go() -> void:
	var configured_size := OS.get_environment("ARCH025_SIZE").split("x")
	if DisplayServer.get_name() != "headless" and configured_size.size() == 2:
		root.borderless = true
		root.size = Vector2i(configured_size[0].to_int(),configured_size[1].to_int())
	var run = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	run._start_wave()
	run.act.wave = 3
	var post: Vector2 = run.act_map.position_for(&"watch")
	var gate: Vector2 = run._gate()
	var chapel: Vector2 = run.chapel.global_position
	await process_frame
	await physics_frame
	await physics_frame
	_assert(_blocked(run,post+Vector2(-11,-89)) and _blocked(run,post+Vector2(39,-97)),"watch support footprints")
	_assert(not _blocked(run,post+Vector2(14,-75)),"watch approach open")
	_assert(_blocked(run,gate+Vector2(0,66)) and _blocked(run,gate+Vector2(0,-66)),"gate supports")
	for x in range(-40,45,5):
		_assert(not _blocked(run,gate+Vector2(x,0)),"gate center approach physically open")
	var arch = run.get_node("World/LandmarkGate")
	run.player.global_position=gate
	arch._process(.25)
	_assert(arch.overhead[0].modulate.a < .33,"gate fades with player under silhouette")
	run.player.global_position=gate+Vector2(-115,0)
	arch._process(.3)
	_assert(arch.overhead[0].modulate.a>.9,"gate restores opaque when clear")
	var watch = run.get_node("World/LandmarkWatch")
	run.player.global_position=post+Vector2(14,-145)
	watch._process(.25)
	_assert(watch.overhead[0].modulate.a<.40,"roof fades with player under silhouette")
	var images:=OS.get_environment("ARCH025_PROBE")
	if not images.is_empty() and DisplayServer.get_name()!="headless":
		for stage in [[&"chapel",chapel+Vector2(-175,55)],[&"watch",post+Vector2(-121,12)],[&"gate",gate+Vector2(-132,18)]]:
			run.encounter = "visual_probe_only"
			run.player.global_position = stage[1]
			run.player.get_node("Camera2D").reset_smoothing()
			for i in range(23):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(images+"/"+str(stage[0])+".png")
	print("ARCH025 window=",root.size," assertions_failed=",errors)
	run.queue_free()
	await process_frame
	quit(0 if errors==0 else 1)
