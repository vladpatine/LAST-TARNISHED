extends SceneTree
## Fixture starts by the bridge with the patrol already cleared. Separate route test covers the fight.
const R := preload("res://scenes/run/river026.gd")
func _initialize() -> void: call_deferred("_go")
func _go() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://bridge_0312_%s.json" % OS.get_process_id()
	run._start_wave()
	run.act.wave = 3
	var hero: Node2D = run.player
	hero.global_position = Vector2(2020,R.deck_y(2020))
	hero.get_node("Camera2D").reset_smoothing()
	var sound := run.get_node("DungeonAudio")
	var crossings := 0
	var wood := 0
	var samples := 0
	var east := true
	var captured := false
	var river := run.find_child("Blackwater",true,false)
	if not river.has_node("BakedCurrent") or run.chapel.water.material != null:
		push_error("Mobile water path not active")
		quit(1)
		return
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = Vector2(320,320)
	root.push_input(touch,true)
	var goal := 20 if DisplayServer.get_name()=="headless" else 6
	for frame in 4000:
		await physics_frame
		var p := hero.global_position
		if absf(p.x-2190.0)<105.0:
			if sound.last_surface == &"wood": wood+=1
			if sound._layers[&"water"].playing: samples+=1
			if not captured and absf(p.x-2190)<4 and DisplayServer.get_name()!="headless":
				captured = true
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("../Build0312/bridge.png")
		if (east and p.x>=2355) or (not east and p.x<=2025):
			crossings += 1
			east = not east
			if crossings == goal: break
		var target_x := 2370.0 if east else 2010.0
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = touch.position+p.direction_to(Vector2(target_x,R.deck_y(target_x)))*61.0
		root.push_input(drag,true)
	touch.pressed = false
	root.push_input(touch,true)
	var passed: bool = crossings==goal and wood>0 and samples>0 and run.journey.atlas.sites.has("bridge")
	print("BRIDGE ",passed," crossings=",crossings," wood_ticks=",wood," water_ticks=",samples," at=",hero.global_position)
	run.queue_free()
	await process_frame
	quit(0 if passed else 1)

