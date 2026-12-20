extends SceneTree

var failures := 0
func _initialize() -> void:
	call_deferred("_go")

func check(value: bool, text: String) -> void:
	if not value:
		failures += 1
		push_error(text)

func _go() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://loot024_probe_%d.json" % Time.get_ticks_usec()
	run._start_wave()
	run.set_process(false)
	var loot: Node = run.loot
	var center := Vector2(57,112)
	run.player.global_position = center
	loot.at.starter = center+Vector2(-34,0)
	loot.at.chapel = center+Vector2(34,0)
	loot.activate("chapel")
	await physics_frame
	await physics_frame
	check(loot.nearest_drop()=="starter","deterministic initial target")
	run.player.global_position.x += 2
	check(loot.nearest_drop()=="starter","2px does not steal current target")
	run.player.global_position.x += 6
	check(loot.nearest_drop()=="chapel","substantially closer target is selected")
	run.player.global_position = center
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	wall.position = center+Vector2(19,0)
	var hit := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(8,70)
	hit.shape = box
	wall.add_child(hit)
	run.world.add_child(wall)
	await physics_frame
	await physics_frame
	check(loot.nearest_drop()=="starter","wall blocks F")
	var visible: Array[String] = loot._alt_entries()
	check(visible.has("starter") and not visible.has("chapel"),"Alt hides blocked loot")
	loot.at.ford = center + Vector2(180,0)
	loot.activate("ford")
	check(not loot._alt_entries().has("ford"),"Alt hides far loot")
	loot.at.risk = wall.position
	loot.activate("risk")
	loot._settle_site("risk")
	check(loot._space_clear(loot.at.risk),"settling relocates blocked origin")
	check(loot.at.risk != wall.position,"corrected drop does not intersect wall")
	var art: Script = preload("res://scripts/ui/loot_art.gd")
	var signatures := {}
	for id in loot.ITEMS.CATALOGUE:
		var texture: Texture2D = art.texture(id)
		check(texture!=null and texture.get_size()==Vector2(64,64),"inventory source texture " + id)
		if texture:
			signatures[texture.get_image().get_data().hex_encode().sha256_text()] = true
	check(signatures.size()==loot.ITEMS.CATALOGUE.size(),"distinct pixel data for every catalogue item")
	check(run.inventory.put_catalogue("silver_relic")>=0 and run.inventory._cells[0].icon==art.texture("silver_relic"),"inventory and ground share exact relic art")
	check(loot.try_pickup(),"pickup of reachable selected item")
	check(run.act.drops_taken.has("starter"),"drop saved")
	loot.snapshot()
	check(run.act.save_at("start")==OK,"save produced")
	var restored: RefCounted = preload("res://scripts/progression/act_ledger.gd").new()
	restored.path = run.act.path
	check(restored.load_slot() and restored.drops_taken.has("starter") and restored.items.count("woodcutter")==1,"reloaded collectible exists once")
	run.queue_free()
	await process_frame
	if failures==0:
		print("PASS loot 0.24: stable nearest, blocked/far Alt, safe settle, 10 unique shared icons, persistent one-time pickup")
	quit(failures)
