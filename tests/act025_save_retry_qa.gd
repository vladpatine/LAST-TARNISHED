extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func check(value: bool, name: String) -> void:
	print("PASS " if value else "FAIL ", name)
	if not value: failures += 1
func waiting() -> void:
	await create_timer(0.55).timeout
func _run() -> void:
	if not ProjectSettings.globalize_path("user://").contains("QA Act025 Atlas Review"):
		push_error("Refusing non-isolated project")
		quit(3)
		return
	change_scene_to_file("res://scenes/run/Run.tscn")
	await scene_changed
	var r: Node = current_scene
	r._start_wave()
	r.act.wave = 3
	r.act.capture("chapel")
	r.act.capture("watch")
	r.act.take_loot("ash",2)
	r.act.take_loot("sluice",2)
	r.journey.sync()
	r.player.global_position = r.journey.pos("approach")
	r.journey.reach_safe()
	check(r.act.checkpoint == "approach","approach saved via route")
	var legacy: Resource = load("res://scripts/progression/act_ledger.gd")
	var disk: RefCounted = legacy.new()
	check(disk.load_slot() and disk.checkpoint == "approach","disk reload approach")
	check(disk.atlas.get("shortcuts",{}).has("sluice") and disk.atlas.get("shortcuts",{}).has("watch_path"),"both shortcuts serialized")
	r.player.set_meta("last_damage_source","QA Страж")
	r._on_health_changed(0)
	await waiting()
	var ui: Node = r.get_node("ActPolishUI")
	ui._refresh_end_cards()
	var caption: String = r.menu.get_child(3).text
	check(caption.contains("QA Страж"),"death reason")
	check(not caption.contains("начало леса"),"death names approach")
	var b: Button = r.menu.get_child(4)
	b.pressed.emit()
	await scene_changed
	await process_frame
	await process_frame
	r = current_scene
	check(r.act.checkpoint == "approach" and r.state == r.State.COMBAT and r.player.global_position.distance_to(r.journey.pos("approach"))<20,"death retry reboots at approach")
	check(r.journey.atlas.paths.has("sluice") and r.journey.atlas.paths.has("watch_path"),"both shortcuts restore after retry")
	r._defeat_boss()
	await physics_frame
	r.player.global_position = r.loot.at.boss
	await physics_frame
	check(r.loot.try_pickup() and r.act.drops_taken.has("boss"),"boss trophy picked once")
	r.journey.save_at("approach")
	change_scene_to_file("res://scenes/run/Run.tscn")
	await scene_changed
	r = current_scene
	r._resume_act()
	r.player.global_position = r.loot.at.boss
	await physics_frame
	check(r.act.drops_taken.has("boss") and not r.loot._outstanding("boss"),"return cannot duplicate")
	var count := 0
	for id in r.act.items:
		if id == "grave_trophy": count += 1
	check(count == 1,"one trophy in persisted inventory")
	quit(1 if failures else 0)
