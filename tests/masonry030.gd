extends SceneTree
const J := preload("res://scenes/run/journey025.gd")
const DETAILS := preload("res://scenes/run/journey_details025.gd")
var bad := 0

func _initialize() -> void:
	call_deferred("_go")

func check(ok: bool, text: String) -> void:
	if ok:
		print("PASS masonry030 ",text)
	else:
		bad += 1
		push_error("FAIL masonry030 "+text)

func _contains(run: Node, at: Vector2, name_prefix: String) -> bool:
	var ray := PhysicsPointQueryParameters2D.new()
	ray.position = at
	ray.collision_mask = 2
	for hit in run.chapel.get_world_2d().direct_space_state.intersect_point(ray,24):
		if str(hit.collider.name).begins_with(name_prefix):
			return true
	return false

func _go() -> void:
	var run: Node = preload("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run._start_wave()
	run.set_process(false)
	await physics_frame
	await physics_frame
	var s := J.site(&"chapel")
	var w := J.site(&"watch")
	var a := J.site(&"approach")
	var b := J.site(&"boss")
	var start := J.site(&"start")
	for q in [
		[s+Vector2(96,36),"CryptStonePlinth"], [s+Vector2(-112,14),"NaveButtressToe"],
		[s+Vector2(-171,5),"WestLooseButtress"], [w+Vector2(-105,-40),"WatchWestBedrock"],
		[w+Vector2(-36,-10),"CellarStairCheek"], [w+Vector2(105,-31),"WatchRightStockade"],
		[Vector2(3075,-162),"FloodedRetainingToe"], [Vector2(3176,-156),"FloodedRuinEastStones"],
		[Vector2(3473,312),"BellCryptLeftStairRail"], [Vector2(6084,297),"GraveCryptRightStairRail"],
		[a+Vector2(-162,-119),"OverlookWesternWall"], [a+Vector2(-48,-68),"WatchfireRingApproach"],
		[start+Vector2(-66,-66),"WatchfireRingCamp"], [b+Vector2(-206,-62),"BarrowOuterGravepostWest"],
		[b+Vector2(209,-52),"BarrowOuterGravepostEast"]
	]:
		check(_contains(run,q[0],q[1]),q[1])
	var details: Node2D
	for node in run.get_children():
		if node.get_script()==DETAILS:
			details = node
			break
	check(is_instance_valid(details),"world supplies secondary facade sprites from the real Run scene")
	if is_instance_valid(details):
		for i in range(details.architecture.size()):
			var sprite: Sprite2D = details.architecture[i]
			var spot := sprite.position + Vector2(0,-7)
			run.player.global_position = spot
			details._process(.20)
			check(sprite.z_index==6 and sprite.modulate.a<.60,"painted facade fades in front of actor when he's behind "+str(i))
			run.player.global_position = Vector2(spot.x,details.foot_lines[i]+26.0)
			details._process(.25)
			check(sprite.z_index==0 and sprite.modulate.a>.97,"facade restores material in the open foreground "+str(i))
	var folder := OS.get_environment("MASONRY030_CAPTURE")
	if not folder.is_empty() and DisplayServer.get_name()!="headless":
		for sample in [[s+Vector2(55,-197),"sanctuary-back"],[s+Vector2(15,113),"sanctuary-court"],[w+Vector2(62,77),"watch-court"],[Vector2(3485,351),"crypt-stairs"],[a,"watchfire"]]:
			run.player.global_position=sample[0]
			run.player.get_node("Camera2D").reset_smoothing()
			for f in range(18):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder+"/"+sample[1]+".png")
	run.queue_free()
	await process_frame
	print("MASONRY030 failures=",bad)
	quit(0 if bad==0 else 1)

