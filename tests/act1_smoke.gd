extends SceneTree
var serial := 0
var failures := 0
func _initialize() -> void:
	call_deferred("_check")
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL " + label)
func build() -> Node:
	serial += 1
	var run = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://act1_qa_%s_%s.json" % [Time.get_ticks_usec(), serial]
	run._start_wave()
	return run
func finish_wave(run: Node) -> void:
	var waves = run.waves
	for i in range(40):
		if waves.next_enemy >= waves.wave.size():
			break
		waves._physics_process(8.0)
	for enemy in get_nodes_in_group("attack_targets"):
		enemy.take_hit(500)
func close_run(run: Node) -> void:
	run.queue_free()
	await process_frame
func approach(run: Node, pos: Vector2) -> void:
	run.player.global_position = pos
	run._tick_route()
func _check() -> void:
	var run = build()
	var apt = run.act_map
	check(apt.loops.size() == 3 and run.find_child("Blackwater",true,false) != null,"loops and banks")
	check(apt.known_sites.has(&"start") and not apt.known_sites.has(&"boss"),"fog initially limited")
	approach(run, apt.position_for(&"start"))
	check(run.encounter == "" and run.waves.remaining == 0,"safe start")
	for i in range(3):
		approach(run, run._road_point(i))
		check(run.encounter == "forest" and run.waves.remaining == [4,6,8][i],"geographic wave " + str(i))
		var viewport := root.get_visible_rect().size
		var cam := root.get_camera_2d()
		var outside: Vector2 = run.waves._spawn_position()
		check(absf(outside.x - cam.get_screen_center_position().x) > viewport.x / (2.0 * cam.zoom.x),"spawn outside camera")
		finish_wave(run)
		if i < 2:
			run._choose_upgrade("damage")
			check(run.encounter == "","quiet gap")
	var chapel: Vector2 = run.J.chapel_entry()
	approach(run, chapel)
	check(run.encounter == "chapel" and run.waves.remaining == 5,"chapel defence")
	approach(run, chapel + Vector2(600,0))
	check(run.encounter == "" and run.waves.remaining == 0 and not run.act.chapel,"retreat resets")
	approach(run, chapel)
	for phase in 3: finish_wave(run)
	approach(run, chapel + Vector2(105,0))
	check(not run.act.chapel and run.outpost_return == "chapel","must return to claim")
	run.player.health = 23
	approach(run, run.chapel.capture_point())
	check(run.act.chapel and run.player.health == 100 and run.act.territory == 1,"chapel capture and healing")
	check(not run.act.rest("chapel") and apt.known_sites.has(&"chapel"),"camp cooldown and fog")
	var earned: int = run.act.gold + run.act.scrap * 3
	run._sell_scrap()
	check(run.act.gold == earned and run.act.scrap == 0,"sell just once")
	run._sell_scrap()
	check(run.act.gold == earned,"repeat sale does not credit")
	var other = preload("res://scripts/progression/act_ledger.gd").new()
	other.path = run.act.path
	check(other.load_slot() and other.chapel and other.wave == 3 and other.gold == earned,"checkpoint reload")
	var watch: Vector2 = apt.position_for(&"watch")
	approach(run, watch)
	check(run.encounter == "" and not run.act.watch,"optional watch")
	run._interact()
	check(run.encounter == "watch" and run.waves.remaining == 6,"two-sided watch encounter")
	for phase in 3: finish_wave(run)
	approach(run, run.journey.pos("watch"))
	check(run.act.watch and run.act.territory == 2,"second capture")
	run._cast_dash()
	check(run.dash_cd == 6.0 and run.player.invulnerability > 0.0,"dash")
	run._cast_bell()
	check(run.bell_cooldown == 8.0 and run.chapel.bell.playing,"bell")
	await close_run(run)
	# Run the boss for all four skill loadouts, including sword alone.
	for loadout in range(4):
		run = build()
		run.act.wave = 3
		# Chapel route opened; ability can be withheld for this isolated balance regression.
		run.act.chapel = true
		run.act.watch = bool(loadout & 2)
		run.act.claimed["ash"] = true
		run.act.claimed["lighting"] = true
		run.player.global_position = run._gate()
		run._interact()
		var boss = run.boss_node
		check(is_instance_valid(boss) and run.encounter == "boss","explicit arena entry")
		run.player.global_position = boss.global_position + Vector2(70,0)
		if bool(loadout & 1):
			run._cast_bell()
		if bool(loadout & 2):
			run._cast_dash()
		# Dodge/reposition outside the telegraph, then use real auto-attack damage.
		for i in range(180):
			if run.boss_won:
				break
			run.player.global_position = boss.global_position + Vector2(60,0)
			for minion in get_nodes_in_group("attack_targets"):
				if minion != boss:
					minion.global_position = boss.global_position + Vector2(0,-150)
			run.attack.global_position = run.player.global_position
			run.attack._physics_process(2.0)
		check(run.boss_won and run.gate_mark.visible,"boss beat loadout " + str(loadout))
		run.player.global_position = run.exit_point
		if loadout%2 == 0: run.journey.tick(1.0/60)
		else: run._interact()
		check(run.state == run.State.VICTORY,"finish screen " + str(loadout))
		await close_run(run)
	if failures == 0:
		print("PASS ACT I: route, fog, offscreen spawn, retreats, camps, save, sale, both skills and four boss loadouts")
	quit(mini(failures, 100))

