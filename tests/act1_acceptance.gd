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

func _initialize() -> void:
	take_watch = "--watch" in OS.get_cmdline_user_args()
	is_render = DisplayServer.get_name() != "headless"
	call_deferred("_go")

func _go() -> void:
	run = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	run.act.path = "user://qa023_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	_press_button("Войти в лес")
	var ticks := 0
	var start := Time.get_ticks_usec()
	while ticks < 15000:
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
			var code := 0 if won and run.act.watch == take_watch else 1
			run.queue_free()
			await process_frame
			await process_frame
			quit(code)
			return
		if run.state == run.State.UPGRADE:
			_drive(Vector2.ZERO)
			_press_button("Широкий" if take_watch else "Сильный")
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

		if run.encounter == "" and run.get("loot") != null:
			var loot: Node2D = run.get("loot")
			var pickup: String = loot.nearest_drop()
			if pickup != "":
				_key(KEY_F)
		if run.encounter == "boss":
			var b = run.boss_node
			var from_boss: Vector2 = at - b.global_position
			var unit := from_boss.normalized() if from_boss.length() >= 1.0 else Vector2.LEFT
			var outward: Vector2 = (b.arena_center - b.global_position).normalized()
			var ideal := minf(float(run.attack.attack_range)-8.0,72.0)
			if b.mode == 1:
				var flank := unit.rotated(1.95) if not b.radial else unit
				if b.radial and b.global_position.distance_to(b.arena_center) > 98.0:
					flank = outward
				if (b.global_position + flank * 100).distance_to(b.arena_center) > 190:
					flank = outward
				goal = b.global_position + flank * (135.0 if b.radial else 103.0)
				if take_watch and run.dash_cd < 0.03 and b.radial and b.timer < 0.23 and run.player.dash_heading.dot(at.direction_to(goal)) > 0.8:
					_key(KEY_E)
					casts[1] += 1
			else:
				goal = b.global_position + unit * ideal
				if at.distance_to(b.global_position) < 149 and run.bell_cooldown < 0.03:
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
				var ideal := minf(float(run.attack.attack_range)-9.0,101.0)
				goal = nearest.global_position - along * ideal
				if best < 137.0*137.0 and run.act.chapel and run.bell_cooldown < 0.03:
					_key(KEY_Q)
			elif run.encounter in ["chapel","watch"]:
				goal = run.act_map.position_for(StringName(run.encounter))
		elif run.outpost_return != "":
			goal = run.act_map.position_for(StringName(run.outpost_return))
		elif run.act.wave < 3:
			goal = run._road_point(run.act.wave)
		elif not run.act.chapel:
			goal = run.chapel.global_position
		elif run.boss_won:
			goal = run.exit_point
			if at.distance_to(goal) < 78:
				_key(KEY_F)
		elif take_watch and not run.act.watch:
			goal = run.act_map.position_for(&"watch")
			if at.distance_to(goal) < 78:
				_key(KEY_F)
		else:
			goal = run._gate()
			if at.distance_to(goal) < 72:
				_key(KEY_F)
		if run.encounter in ["chapel","watch"]:
			var hold: Vector2 = run.act_map.position_for(StringName(run.encounter))
			goal = hold + (goal-hold).limit_length(213.0)
		var travel := goal - at
		if at.distance_squared_to(prev_pos) < 0.003 and travel.length() > 22:
			stuck_time += 1.0
		else:
			stuck_time = maxf(0.0,stuck_time-0.24)
		prev_pos = at
		if stuck_time > 32.0:
			travel = travel.rotated(1.38 if int(stuck_time)%180 < 90 else -1.38)
		_drive(travel.normalized() if travel.length() > 8 else Vector2.ZERO)
	push_error("QA timeout "+last)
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
