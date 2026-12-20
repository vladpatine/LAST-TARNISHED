extends SceneTree
func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size = Vector2i(960,540)
	var run := preload("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run._start_wave()
	var atlas := preload("res://scripts/ui/act_atlas.gd").new()
	run.add_child(atlas)
	atlas.bind(run)
	atlas.reveal(&"start", "Лесная тропа", Vector2.ZERO)
	atlas.set_safe(&"chapel", "Затопленная часовня", Vector2(3550,0))
	atlas.open_shortcut(&"path", "Лесной обход", PackedVector2Array([Vector2.ZERO,Vector2(3000,200)]))
	var data: Variant = JSON.parse_string(JSON.stringify(atlas.export_atlas()))
	atlas.import_atlas(data)
	assert(atlas.sites.size() == 2 and atlas.paths.size() == 1 and atlas.safe == "chapel")
	assert(not atlas.notes.text.contains("сторожка"))
	atlas._process(0)
	atlas._toggle()
	assert(atlas.window.visible and not run.is_processing())
	for size in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size = size
		await process_frame
		await process_frame
		var viewport := Rect2(Vector2.ZERO,root.get_visible_rect().size)
		assert(viewport.encloses(atlas.plane.get_global_rect()))
		assert(viewport.encloses(atlas.close.get_global_rect()))
	atlas._toggle()
	assert(run.is_processing() and not atlas.window.visible)
	print("ACT025 ATLAS PASS")
	quit()
