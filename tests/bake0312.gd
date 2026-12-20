extends SceneTree
## Developer tool. Render the existing desktop water materials once for the mobile path.
func _initialize() -> void: call_deferred("_go")

func _go() -> void:
	var river := preload("res://scenes/run/river026.gd").new()
	var chapel := preload("res://scenes/run/flooded_chapel.gd").new()
	root.add_child(river)
	root.add_child(chapel)
	var ok := true
	for item in [river.get_child(1),chapel.water]:
		var stream: bool = item != chapel.water
		var vp := SubViewport.new()
		vp.size = Vector2i(256,1184) if stream else Vector2i(288,176)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var patch: Polygon2D = item.duplicate()
		vp.add_child(patch)
		patch.position = Vector2(vp.size)*0.5
		await process_frame
		await RenderingServer.frame_post_draw
		var dest := "res://assets/art/world026/" + ("river_mobile" if stream else "pool_mobile") + ".png"
		var im := vp.get_texture().get_image()
		ok = ok and im.get_pixelv(vp.size/2).a>0.0 and im.save_png(dest) == OK
		print(dest,im.get_size()," ",im.get_pixelv(vp.size/2))
		vp.queue_free()
	quit(0 if ok else 1)

