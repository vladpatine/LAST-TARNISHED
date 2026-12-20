extends SceneTree

const FIGURE := preload("res://scenes/player/swordsman_visual.gd")
var sample: SubViewport

func _initialize() -> void:
	call_deferred("_go")

func _go() -> void:
	sample = SubViewport.new()
	sample.size = Vector2i(880,430)
	sample.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sample)
	var backdrop := ColorRect.new()
	backdrop.size = Vector2(sample.size)
	backdrop.color = Color("#2a2a27")
	sample.add_child(backdrop)
	hero(Vector2(123,136),"MERCENARY SWORD · IDLE","greatsword","","",0,Vector2(1.0,0.7))
	hero(Vector2(345,136),"MACE · WALK","mace_2_3","armor_2_2","cloak_1_1",1,Vector2(1.0,0.1))
	hero(Vector2(554,136),"MACE · SWING","mace_2_3","armor_2_2","cloak_1_1",2,Vector2(1.0,0.45))
	hero(Vector2(757,136),"BLADE · SWING","sword_4_1","armor_4_2","cloak_4_2",2,Vector2(1.0,0.45))
	hero(Vector2(123,322),"NO NEW GEAR · FRONT","woodcutter","","",0,Vector2(0.0,1.0))
	hero(Vector2(345,322),"BLUE ARMOR · FRONT","woodcutter","armor_2_1","cloak_2_2",0,Vector2(0.0,1.0))
	hero(Vector2(554,322),"BLUE CLOAK · BACK","woodcutter","armor_2_1","cloak_2_2",1,Vector2(0.0,-1.0))
	hero(Vector2(757,322),"ORANGE CLOAK · BACK","sword_4_1","armor_4_2","cloak_4_2",1,Vector2(0.0,-1.0))
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var out := OS.get_cmdline_user_args()
	var err := sample.get_texture().get_image().save_png(out[0] if not out.is_empty() else "user://gear026_fixture.png")
	print("GEAR026_FRAME out=",out," status=",err)
	quit(err)

func hero(at: Vector2, caption: String, blade: String, armor: String, cloak: String, state: int, direction: Vector2) -> void:
	var marker := FIGURE.new()
	marker.scale = Vector2.ONE*2.8
	marker.position = at
	marker.facing = direction.normalized()
	sample.add_child(marker)
	marker.set_equipment(blade,armor,cloak)
	if state == 1:
		for i in range(8):
			marker.update_motion(marker.facing*2.0,0.016)
	if state == 2:
		marker.show_strike(direction,3,52.)
		marker.update_motion(Vector2.ZERO,0.21)
	var l := Label.new()
	l.text = caption
	l.position = at + Vector2(-91,53)
	l.add_theme_font_size_override("font_size",12)
	sample.add_child(l)
