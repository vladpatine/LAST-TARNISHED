extends SceneTree
const J := preload("res://scenes/run/journey025.gd")
var fails := 0
func _initialize() -> void:
	call_deferred("_probe")
func verify(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ",what)
	if not ok: fails += 1
func _pose(run: Node, at: Vector2) -> void:
	run.player.global_position = at
	run.get_node("Forest")._process(0.0)
	var camera: Camera2D = run.player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()
	await physics_frame
	await process_frame
func _shot(name: String) -> int:
	if DisplayServer.get_name() == "headless": return OK
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(OS.get_environment("LT_QA_OUTPUT") + "/" + name + ".png")
func _probe() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://qa0314_polish_%d.json" % OS.get_process_id()
	run._start_wave()
	run.set_process(false)
	run.attack.set_physics_process(false)
	run.waves.reset_active()
	var paths := J.barrow_approaches()
	verify(paths.size()==2 and J.side_paths().size()>=11,"both approaches feed world terrain paths")
	verify(paths[0][0].is_equal_approx(paths[1][0]) and paths[0][-1].is_equal_approx(paths[1][-1]),"fork and rejoin at real barrow gate")
	verify(paths[0][2].distance_to(paths[1][2])>285.0,"approaches are visibly separated")
	var shape := CircleShape2D.new()
	shape.radius = 11.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 2
	for branch in range(paths.size()):
		var path: PackedVector2Array = paths[branch]
		var block_count := 0
		for leg in range(path.size()-1):
			for segment in range(5):
				var pos := path[leg].lerp(path[leg+1],float(segment)/4.0)
				await _pose(run,pos)
				query.transform = Transform2D(0.0,pos)
				var contacts: Array = run.player.get_world_2d().direct_space_state.intersect_shape(query,1)
				if not contacts.is_empty():
					print("BLOCK ",pos," ",contacts[0].collider.name," parent=",contacts[0].collider.get_parent().name," collider_at=",contacts[0].collider.global_position)
					block_count += 1
		verify(block_count == 0,"approach %d clear of collision at %d samples (%d blocked)" % [branch+1,5*(path.size()-1),block_count])
		await _pose(run,path[2])
		verify(await _shot("approach-%d" % (branch+1))==OK,"approach %d capture" % (branch+1))
	var yard := J.site(&"boss")
	await _pose(run,yard+Vector2(-85,0))
	var weapon: Node2D = run.attack
	var actor: Node2D = run.player.get_node("Marker")
	var foe: Node2D = run.waves.spawn_unit("skeleton",run.player.global_position+Vector2(48,0),false)
	foe.set_physics_process(false)
	foe.health=20
	weapon.damage=4
	weapon.active_style=3
	weapon.aim=Vector2.RIGHT
	actor.show_strike(Vector2.RIGHT,3,77.0)
	weapon.locked=foe
	weapon._resolve()
	verify(foe.health==16 and actor.hit_hold > .08 and actor._hit_time > .28,"heavy confirmed contact holds at point of impact and damages exactly once")
	verify(await _shot("blade-contact")==OK,"contact capture")
	run.waves.reset_active()
	var point: Vector2 = run.player.global_position + Vector2(30,32)
	var token: String = run.loot._drop_bonus("sword_2_2",point)
	await physics_frame
	await process_frame
	verify(not token.is_empty() and run.loot.visible_drop_positions().size() > 0,"rare sword remains visible on the ground")
	verify(run.loot.try_pickup(),"readable ground marker does not change pick-up")
	run.loot._drop_bonus("sword_2_2",point)
	run.loot._drop_bonus("cloak_0_0",point+Vector2(70,3))
	verify(await _shot("loot-ground")==OK,"ground loot capture")
	run.queue_free()
	await process_frame
	quit(fails)
