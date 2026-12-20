extends SceneTree
const HERO := preload("res://scenes/player/swordsman_visual.gd")
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	RenderingServer.set_default_clear_color(Color("#292722"))
	for row in 3:
		var d: Vector2 = [Vector2.RIGHT,Vector2(1,1).normalized(),Vector2.DOWN][row]
		for i in 8:
			var rig := HERO.new()
			rig.scale = Vector2.ONE*2.3
			rig.position=Vector2(67+i*116,139+row*164)
			root.add_child(rig)
			rig.facing=d
			rig.movement_clock=1.0 if i>0 else 0.0
			rig.locomotion_phase=float(i-1)/7.99
			rig.locomotion_speed=160.0
			rig.step_span=42.0*lerpf(1.0,0.89,pow(absf(d.y),1.4))
			rig._update_figure()
			rig._update_figure()
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	var path := OS.get_environment("TEMP")+"/LT0302-gait.png"
	print("NATIVE ",im.save_png(path)," ",im.get_size())
	quit()
