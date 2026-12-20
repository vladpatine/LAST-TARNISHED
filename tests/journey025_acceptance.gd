extends SceneTree
## End-to-end driver. Plays via real touch emulation and skill/context keys.
## No teleport, invulnerability, stat buff, timer or enemy state writes.
var run: Node
var take_watch := false
var last := ""
var prev_health := 100
var hits := 0
var casts := [0,0]
var rooms := 0
var dragging := false
var last_drag := Vector2.ZERO
var frame_us: Array[float] = []
var fight_us: Array[float] = []
var phase_us: Array[float] = []
var prev_us := 0
var stuck_time := 0.0
var prev_pos := Vector2.INF
var is_render := false
var journey_points := 0
var held_names := {}
var journey_got := {}
var reached_route := false
var current_target := Vector2.ZERO
var prev_ticks_in_state := 0
var file_label := ""
var no_bell := false
var restart_checked := false
var gave_save_path := ""

func _initialize() -> void:
	take_watch = "--watch" in OS.get_cmdline_user_args()
	is_render = DisplayServer.get_name() != "headless"
	no_bell = "--no-bell" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): file_label = arg.trim_prefix("--capture=")
	call_deferred("_go")

func _go() -> void:
	run = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	run.act.path = "user://qa025_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	gave_save_path = run.act.path
	_press_button("Войти в лес")
	var ticks := 0
	var start := Time.get_ticks_usec()
	while ticks < 26000:
		await process_frame
		ticks += 1
		var now := Time.get_ticks_usec()
		var ms := float(now-prev_us)/1000.0
		prev_us = now
		if ticks > 90 and run.state == run.State.COMBAT:
			frame_us.append(ms)
			if run.encounter == "forest" and run.act.wave == 2:
				fight_us.append(ms)
			if run.encounter == "boss" and is_instance_valid(run.boss_node) and run.boss_node.health <= run.boss_node.max_health * 0.55:
				phase_us.append(ms)
		if run.state == run.State.VICTORY or run.state == run.State.DEFEAT:
			_drive(Vector2.ZERO)
			var won: bool = run.state == run.State.VICTORY
			print("RESULT version=",ProjectSettings.get_setting("application/config/version")," watch_requested=",take_watch," watch_actual=",run.act.watch," won=",won," ticks=",ticks," wall_sec=",float(now-start)/1000000.0," hit_events=",hits," casts_Q_E=",casts," acquired=",str(run.act.get("drops_taken"))," health=",run.player.health," max_health=",run.player.MAX_HEALTH," state=",last)
			if is_render:
				_timing("all",frame_us)
				_timing("wave3",fight_us)
				_timing("boss_phase2",phase_us)
			var saved = run.LEDGER.new()
			saved.path = gave_save_path
			var persisted: bool = saved.load_slot()
			var branch_ok: bool = not take_watch or (run.act.claimed.has("risk") and run.act.claimed.has("crypt") and run.act.claimed.has("cellar") and run.act.claimed.has("elite") and run.act.claimed.has("sluice"))
			print("JOURNEY ",run.journey.events," persisted=",persisted," safe=",saved.checkpoint," full_branch=",branch_ok)
			print("WARDEN ",run.boss_node.attack_log if is_instance_valid(run.boss_node) else [])
			var code := 0 if won and run.act.watch == take_watch and persisted and saved.checkpoint == "exit" and saved.drops_seen.has("boss") and saved.drops_taken.has("boss") and branch_ok else 1
			run.queue_free()
			await process_frame
			await process_frame
			quit(code)
			return
		if run.state == run.State.UPGRADE:
			_drive(Vector2.ZERO)
			_press_button("Широкий" if take_watch else "Передышка")
			continue
		if run.player.health < prev_health:
			hits += 1
		prev_health = run.player.health
		var at: Vector2 = run.player.global_position
		var label: String = "%s/%s/%s/%s" % [run.act.wave,run.encounter,run.outpost_return,run.act.watch]
		if label != last:
			last = label
			rooms += 1
			print("ROUTE ",ticks," ",last," hp=",prev_health," p=",at)
		var goal := at
		if is_render and not file_label.is_empty() and label not in held_names and run.encounter != "":
			held_names[label] = true
			_capture_later("%s-%s-%s" % [file_label, run.act.wave, run.encounter])

		if run.encounter == "" and run.get("loot") != null:
			var loot: Node2D = run.get("loot")
			var pickup: String = loot.nearest_drop()
			if pickup != "":
				_key(KEY_F)
		if run.encounter == "boss":
			var b = run.boss_node
			var from_boss: Vector2 = at - b.global_position
			var unit := from_boss.normalized() if from_boss.length() >= 1.0 else Vector2.LEFT
			var attack_direction: Vector2 = b.global_position.direction_to(at)
			var ideal := minf(float(run.attack.attack_range)-8.0,72.0)
			if b.mode == 1:
				var heading := Vector2.from_angle(float(b.angle))
				var escape := heading.orthogonal()
				if from_boss.dot(escape) < 0:
					escape = -escape
				if str(b.strike) in ["line","lunge"]:
					goal = at + escape*67.0
				else:
					var flank := unit.rotated(1.69 if unit.cross(heading) < 0 else -1.69)
					goal = b.global_position+flank*102.0
				if goal.distance_to(b.arena_center) > 213.0:
					goal = b.arena_center+(goal-b.arena_center).limit_length(202.0)
				if take_watch and run.dash_cd < 0.03 and str(b.strike) == "lunge" and b.timer < 0.23 and run.player.dash_heading.dot(at.direction_to(goal)) > 0.8:
					_key(KEY_E)
					casts[1] += 1
			else:
				goal = b.global_position + attack_direction * ideal
				if at.distance_to(b.global_position) < 149 and run.bell_cooldown < 0.03 and not no_bell:
					_key(KEY_Q)
		elif run.encounter != "":
			var nearest: Node2D = null
			var best := INF
			for target in get_nodes_in_group("attack_targets"):
				var dist: float = at.distance_squared_to(target.global_position)
				if dist < best:
					best = dist
					nearest = target
			if is_instance_valid(nearest):
				var along := at.direction_to(nearest.global_position)
				var ideal := minf(float(run.attack.attack_range)-11.0,99.0)
				goal = nearest.global_position - along * ideal
				if nearest.get("variant") == &"bone_warrior" and at.distance_to(nearest.global_position)<ideal+23.0:
					goal = nearest.global_position + (-along).rotated(0.82)*maxf(47.0,ideal-7.0)
				if best < 137.0*137.0 and run.act.chapel and run.bell_cooldown < 0.03:
					_key(KEY_Q)
			elif run.encounter in ["chapel","watch"]:
				goal = run.act_map.position_for(StringName(run.encounter))
		elif run.outpost_return != "":
			goal = run.chapel.capture_point() if run.outpost_return == "chapel" else run.act_map.position_for(StringName(run.outpost_return))
			if run.outpost_return == "watch":
				if at.x >= 4960.0 and at.y < 365.0:
					goal = Vector2(maxf(at.x,5010.0),380.0)
				elif at.x<4800.0 and at.y<362.0:
					goal = Vector2(4726.0,at.y) if at.x>4740.0 and at.y<308.0 else Vector2(at.x,376.0)
				elif at.y>=355.0:
					goal = Vector2(4880.0,376.0)
		elif run.act.wave < 3:
			goal = run._road_point(run.act.wave)
			if take_watch and run.act.wave >= 1 and not run.act.claimed.has("risk"):
				goal = run.caches.risk
			if take_watch and run.act.wave >= 1 and not run.act.claimed.has("risk") and at.x < 1939:
				goal = Vector2(1950,-246)
		elif not run.act.chapel:
			goal = run.chapel.global_position + Vector2(-25,26)
			if at.y > 378.0 and at.x < 3668.0:
				goal = Vector2(3690.0,382.0)
		elif run.boss_won:
			if not run.act.drops_taken.has("boss"):
				goal = run.loot.at.boss
			else:
				goal = run.exit_point+Vector2(51,0)
		elif run.act.chapel and absf(at.x-run.chapel.global_position.x)<153 and at.y<run.chapel.global_position.y+91 and not reached_route:
			goal = run.chapel.global_position+Vector2(-18,122)
		elif take_watch and not run.act.claimed.has("crypt"):
			goal = run.caches.crypt
			if at.distance_to(goal)<70:
				_key(KEY_F)
		elif take_watch and not run.act.drops_taken.has("crypt"):
			goal = run.loot.at.crypt
		elif take_watch and not run.act.claimed.has("sluice"):
			goal = Vector2(3220,-42)
			if at.distance_to(goal)<85:
				_key(KEY_F)
		elif take_watch and not run.act.watch:
			goal = run.act_map.position_for(&"watch")
			if at.distance_to(goal) < 78:
				_key(KEY_F)
		elif take_watch and not run.act.claimed.has("cellar"):
			goal = run.caches.cellar
			if at.x>4870.0:
				goal = Vector2(at.x,369.0) if at.y<350.0 else Vector2(4820.0,369.0)
			if at.distance_to(run.caches.cellar)<70:
				_key(KEY_F)
		elif take_watch and not run.act.drops_taken.has("cellar"):
			goal = run.loot.at.cellar
		elif not run.act.claimed.has("ash"):
			goal = run.act_map.position_for(&"ash")+Vector2(196,0)
		elif take_watch and not run.act.claimed.has("elite"):
			goal = Vector2(5850,242) if at.x < 5815.0 else run.caches.elite
		elif not run.act.claimed.has("chain"):
			goal = run.J.site(&"chain")
			if at.distance_to(goal)<84:
				_key(KEY_F)
		elif not run.act.claimed.has("lighting"):
			goal = run.J.site(&"pyre")
			if at.distance_to(goal)<84:
				_key(KEY_F)
		elif at.x < run.J.site(&"approach").x-200.0:
			var next_x := minf(at.x+85.0,run.J.site(&"approach").x)
			goal = Vector2(next_x,run.J.trail(next_x))
		else:
			goal = run._gate()
			if at.distance_to(goal) < 73:
				_key(KEY_F)
		if take_watch and not journey_got.has("equip") and run.act.drops_taken.has("cellar") and run.encounter == "":
			for i in range(run.inventory.slots.size()):
				if str(run.inventory.slots[i].get("id", "")) == "watch_blade":
					run.inventory.equip_slot(i)
					journey_got.equip = true
					break
		if run.encounter in ["chapel","watch"]:
			var hold: Vector2 = run.act_map.position_for(StringName(run.encounter))
			goal = hold + (goal-hold).limit_length(213.0)
		if run.act.chapel and at.y>run.chapel.global_position.y+90:
			reached_route = true
		if run.encounter == "" and absf(at.y)>433.0:
			goal = Vector2(at.x-12.0,at.y*.67)
		if run.act.watch and run.encounter == "" and at.x>4750.0 and at.x<5015.0 and goal.x>5035.0:
			goal = Vector2(at.x,372.0) if at.y<350.0 else Vector2(5050,372.0)
		var river_steer := false
		if (at.x < 2302.0 and goal.x >= 2270.0 and run.encounter == "" and run.act.wave <= 1) or (at.x > 2075.0 and goal.x <= 2060.0 and run.encounter == ""):
			var r := preload("res://scenes/run/river026.gd")
			var east := goal.x >= 2270.0
			var approach := 2070.0 if east else 2310.0
			var end := 2340.0 if east else 2045.0
			var entrance := Vector2(approach,r.deck_y(approach))
			var is_before := at.x<2057.0 if east else at.x>2323.0
			if is_before:
				goal = entrance
			elif absf(at.y-r.deck_y(at.x))>18.0:
				goal = Vector2(at.x,r.deck_y(at.x))
			else:
				goal = Vector2(end,r.deck_y(end))
			river_steer = true
		var travel := goal - at
		current_target = goal
		if ticks % 700 == 0:
			print("TRACE ",ticks," at=",at," target=",goal," state=",label," hp=",run.player.health," n=",get_nodes_in_group("attack_targets").size())
		if travel.length()>14 and run.encounter != "boss" and not river_steer and run.outpost_return != "watch":
			travel = _steer(travel,at, floori(ticks/260.0))
		if at.distance_squared_to(prev_pos) < 0.003 and travel.length() > 22:
			stuck_time += 1.0
		else:
			stuck_time = maxf(0.0,stuck_time-0.24)
		prev_pos = at
		if stuck_time > 32.0:
			travel = travel.rotated(1.38 if int(stuck_time)%180 < 90 else -1.38)
		_drive(travel.normalized() if travel.length() > 8 else Vector2.ZERO)
	push_error("QA timeout "+last+" p="+str(run.player.position)+" target="+str(current_target))
	quit(2)

func _press_button(caption_start: String) -> void:
	for child in run.menu.get_children():
		if child is Button and child.text.begins_with(caption_start):
			child.pressed.emit()
			return
	push_error("UI button not found: "+caption_start)
	quit(3)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event)
	if code == KEY_Q:
		casts[0] += 1
	event = event.duplicate()
	event.pressed = false
	root.push_input(event)

func _drive(direction: Vector2) -> void:
	var home := Vector2(480,293)
	if not dragging and not direction.is_zero_approx():
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = home
		touch.pressed = true
		root.push_input(touch,true)
		dragging = true
		last_drag = home
	if dragging and direction.is_zero_approx():
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = last_drag
		touch.pressed = false
		root.push_input(touch,true)
		dragging = false
	elif dragging:
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = home + direction*58.0
		drag.relative = drag.position - last_drag
		last_drag = drag.position
		root.push_input(drag,true)

func _timing(label: String, data: Array[float]) -> void:
	if data.is_empty():
		print("PERF ", label, " no samples")
		return
	data.sort()
	print("PERF ",label," frames=",data.size()," p50_ms=",data[floori((data.size()-1)*0.5)]," p95_ms=",data[floori((data.size()-1)*0.95)]," p99_ms=",data[floori((data.size()-1)*0.99)]," max_ms=",data[-1])


func _steer(travel: Vector2, at: Vector2, epoch: int) -> Vector2:
	var space = run.get_world_2d().direct_space_state
	var ideal := travel.normalized()
	var sample := minf(43.0,travel.length())
	var side := 1.0 if epoch % 3 != 2 else -1.0
	for a: float in [0.0,.48*side,-.48*side,.94*side,-.94*side,1.42*side,-1.42*side,2.0*side,-2.0*side]:
		var direction := ideal.rotated(a)
		var clear := true
		for offset: float in [-8,0,8]:
			var shift := direction.orthogonal() * offset
			var ray := PhysicsRayQueryParameters2D.create(at+shift,at+shift+direction*sample,2)
			if not space.intersect_ray(ray).is_empty():
				clear = false
				break
		if clear:
			return direction*travel.length()
	return travel

func _capture_later(label: String) -> void:
	await create_timer(1.1).timeout
	if not is_instance_valid(run): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(label+".png")
