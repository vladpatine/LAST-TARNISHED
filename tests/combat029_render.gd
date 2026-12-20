extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func shot(stem: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var base := OS.get_environment("LOCALAPPDATA") + "/Temp/LT029-PC/"
	root.get_texture().get_image().save_png(base + "native-"+stem+".png")
func _run() -> void:
	var field := load("res://scenes/run/Run.tscn").instantiate() as Node2D
	root.add_child(field)
	field.act.path = "user://qa029_native_contacts.json"
	field._start_wave()
	var actor: CharacterBody2D = field.player
	actor.set_physics_process(false)
	var attack: Node2D = field.attack
	attack.set_physics_process(false)
	var rig: Node2D = actor.get_node("Marker")
	var view: Camera2D = actor.get_node("Camera2D")
	view.zoom = Vector2.ONE*2.6
	view.reset_smoothing()
	await physics_frame
	for i in 22:
		rig.update_motion(Vector2(2.55,0),1.0/60.0)
	await shot("gait")
	var foe: Node2D = load("res://scenes/enemies/TestEnemy.tscn").instantiate()
	foe.target = actor
	foe.health = 80
	field.add_child(foe)
	foe.set_physics_process(false)
	foe.global_position = actor.global_position + Vector2(58,0)
	if not foe.is_in_group("attack_targets"): foe.add_to_group("attack_targets")
	rig.show_strike(Vector2.RIGHT,0,77.0)
	attack.locked = foe
	attack.aim = Vector2.RIGHT
	attack._resolve()
	await shot("contact")
	print("NATIVE 029 renders; HP after strike ", foe.health)
	field.queue_free()
	await process_frame
	quit()

