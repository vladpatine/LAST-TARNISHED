extends SceneTree
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://compat_test_%d.json" % OS.get_process_id()
	var ui: Node = run.get_node("ActPolishUI")
	var report: Node = run.get_node("MobileReport")
	run._start_wave()
	for t in 760:
		await physics_frame
	var audio: Node = run.get_node("DungeonAudio")
	var active := 0
	for stem in audio._layers.values():
		if stem.playing: active += 1
	print("Layers ",active," / ",audio._layers.size()," record ",report.current)
	var forest := run.get_node("Forest")
	var sprites := forest.find_children("*","Sprite2D",true,false).size()
	print("Forest sprites ",sprites," nodes ",get_node_count())
	ui._open_settings()
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("../Build0311/options.png")
	report.show_report()
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("../Build0311/report.png")
	var success: bool = active in [2,3,4] and sprites<4 and report.report.visible and not report.current.is_empty()
	print("COMPAT ",success)
	run.queue_free()
	await process_frame
	quit(0 if success else 1)
