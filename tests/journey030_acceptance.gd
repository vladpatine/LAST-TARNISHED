extends SceneTree
## End-to-end driver. Plays via real touch emulation and skill/context keys.
## No teleport, invulnerability, stat buff, timer or enemy state writes.
var run: Node
var take_watch := false
var last := ""
var prev_health := 100
var hits := 0
var damage_types := {}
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
var chapel_exit_i := 0
var chapel_entry_i := 0
var watch_entry_i := 0
var crypt_entry_i := 0
var watch_exit_i := 0
var risk_bridge_i := 0
var path_points := PackedVector2Array()
var path_dest := Vector2.INF
var replan_tick := -1000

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
	run.act.path = "user://qa030_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	gave_save_path = run.act.path
	_press_button("Войти в лес")
	var ticks := 0
	var start := Time.get_ticks_usec()
	while ticks < 35000:
		await process_frame
		ticks += 1
		var now := Time.get_ticks_usec()
		var ms := float(now-prev_us)/1000.0
		prev_us = now
		if ticks > 90 and run.state == run.State.COMBAT:
			frame_us.append(ms)
			if run.encounter in ["chapel","watch"] and run.journey.capture_phase == 2:
				fight_us.append(ms)
			if run.encounter == "boss" and is_instance_valid(run.boss_node) and run.boss_node.health <= run.boss_node.max_health * 0.55:
				phase_us.append(ms)
		if run.state == run.State.VICTORY or run.state == run.State.DEFEAT:
			_drive(Vector2.ZERO)
			var won: bool = run.state == run.State.VICTORY
			print("RESULT version=",ProjectSettings.get_setting("application/config/version")," watch_requested=",take_watch," watch_actual=",run.act.watch," won=",won," ticks=",ticks," wall_sec=",float(now-start)/1000000.0," hit_events=",hits," casts_Q_E=",casts," acquired=",str(run.act.get("drops_taken"))," health=",run.player.health," max_health=",run.player.MAX_HEALTH," state=",last)
			if is_render:
				_timing("all",frame_us)
				_timing("capture_final",fight_us)
				_timing("boss_phase2",phase_us)
			var saved = run.LEDGER.new()
			saved.path = gave_save_path
			var persisted: bool = saved.load_slot()
			var phases_ok: bool = run.journey.events.has("chapel-defense-won") and (not take_watch or run.journey.events.has("watch-defense-won"))
			var branch_ok: bool = not take_watch or (run.act.claimed.has("risk") and run.act.claimed.has("crypt") and run.act.claimed.has("cellar") and run.act.claimed.has("elite") and run.act.claimed.has("sluice"))
			print("JOURNEY ",run.journey.events," persisted=",persisted," safe=",saved.checkpoint," full_branch=",branch_ok)
			print("DAMAGE ",damage_types," boss_left=",run.boss_node.health if is_instance_valid(run.boss_node) else -1)
			print("WARDEN ",run.boss_node.attack_log if is_instance_valid(run.boss_node) else [])
			var code := 0 if won and run.act.watch == take_watch and persisted and saved.checkpoint == "exit" and saved.drops_seen.has("boss") and saved.drops_taken.has("boss") and branch_ok and phases_ok else 1
			run.queue_free()
			await process_frame
			await process_frame
			quit(code)
			return
		if run.state == run.State.UPGRADE:
			_drive(Vector2.ZERO)
			_press_button("Сильный" if take_watch and run.act.wave == 1 else "Передышка")
			continue
		if run.player.health < prev_health:
			hits += 1
			var source := String(run.player.get_meta("last_damage_source","?"))
			damage_types[source] = int(damage_types.get(source,0))+1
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
		if run.encounter == "" and not journey_got.has("earned_sword") and run.act.drops_taken.has("starter"):
			for i in range(run.inventory.slots.size()):
				if str(run.inventory.slots[i].get("id","")) == "sword_1_2":
					run.inventory.equip_slot(i)
					journey_got.earned_sword = true
					break
		if run.encounter == "" and not journey_got.has("outfit") and run.act.drops_taken.has("starter_armor"):
			for i in range(run.inventory.slots.size()):
				if str(run.inventory.slots[i].get("slot","")) == "armor":
					run.inventory.equip_slot(i)
					journey_got.outfit = true
					break
		if run.encounter == "boss":
			var b = run.boss_node
			var from_boss: Vector2 = at - b.global_position
			var unit := from_boss.normalized() if from_boss.length() >= 1.0 else Vector2.LEFT
			var attack_direction: Vector2 = b.global_position.direction_to(at)
			var ideal := minf(float(run.attack.reach_now())-8.0,72.0)
			if b.mode == 1:
				var heading := Vector2.from_angle(float(b.angle))
				var escape := heading.orthogonal()
				if from_boss.dot(escape) < 0:
					escape = -escape
				if str(b.strike) in ["line","lunge","shards","fire"]:
					if str(b.strike) in ["fire","shards"]:
						var origin: Vector2 = b.stroke_origin
						goal = origin - heading*48.0 + escape*58.0
						if at.distance_to(goal) < 20.0:
							goal = at
					else:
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
				if b.mode == 5 and str(b.strike) == "lunge":
					goal = at + Vector2.from_angle(float(b.angle)).orthogonal() * signf(from_boss.dot(Vector2.from_angle(float(b.angle)).orthogonal())) * 66.0
				var threat := _magic_dodge(b, at)
				if threat != Vector2.ZERO:
					goal = at + threat * 66.0
				elif b.next_flame >= 0.0 or b.shard_count > 0:
					var fire_axis := Vector2.from_angle(float(b.angle))
					var fire_side := fire_axis.orthogonal()
					var hazard_from: Vector2 = b.stroke_origin
					if (at-hazard_from).dot(fire_axis) > -13.0:
						goal = hazard_from - fire_axis * 46.0 + fire_side * clampf((at-hazard_from).dot(fire_side),-55.0,55.0)
				if threat == Vector2.ZERO and b.shard_count == 0 and b.next_flame < 0.0:
					for minion in get_nodes_in_group("attack_targets"):
						if minion == b or not minion is Node2D:
							continue
						var gap: float = at.distance_to(minion.global_position)
						if gap > 89.0 or gap > at.distance_to(b.global_position)-7.0:
							continue
						var outward: Vector2 = minion.global_position.direction_to(at)
						var wind: float = float(minion.get("swing_wind")) if "swing_wind" in minion else 0.0
						goal = minion.global_position + outward * (89.0 if wind > 0.0 else ideal)
						break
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
				var ideal := minf(float(run.attack.reach_now())-11.0,99.0)
				goal = nearest.global_position - along * ideal
				if nearest.get("variant") == &"bone_warrior" and at.distance_to(nearest.global_position)<ideal+23.0:
					goal = nearest.global_position + (-along).rotated(0.82)*maxf(47.0,ideal-7.0)
				if "swing_wind" in nearest and float(nearest.swing_wind) > 0.0 and best < 94.0*94.0:
					var outward := -along
					var locked: Vector2 = nearest.swing_aim
					var flank := outward.rotated(0.36 if outward.cross(locked) >= 0.0 else -0.36)
					goal = nearest.global_position + flank * 94.0
					if run.act.watch and run.dash_cd < 0.03 and float(nearest.swing_wind) < 0.23 and run.player.dash_heading.dot(at.direction_to(goal)) > 0.92:
						_key(KEY_E)
						casts[1] += 1
				if best < 137.0*137.0 and run.act.chapel and run.bell_cooldown < 0.03:
					_key(KEY_Q)
			elif run.encounter in ["chapel","watch"]:
				goal = run.J.chapel_entry() if run.encounter == "chapel" else run.act_map.position_for(StringName(run.encounter))
		elif run.outpost_return != "":
			goal = run.chapel.capture_point() if run.outpost_return == "chapel" else run.journey.pos(run.outpost_return)
		elif run.act.wave < 3:
			goal = run._road_point(run.act.wave)
			# Earn the armor from its second encounter before testing later balance.
			if run.act.wave == 1 and not run.act.drops_taken.has("starter"):
				goal = run.loot.at.starter
				if at.distance_to(goal) < 55.0:
					_key(KEY_F)
			if run.act.wave >= 2 and not run.act.drops_taken.has("starter_armor"):
				goal = run.loot.at.starter_armor
				if at.distance_to(goal) < 55.0:
					_key(KEY_F)
			if take_watch and run.act.wave >= 1 and run.act.drops_taken.has("starter") and not run.act.claimed.has("risk"):
				var r := preload("res://scenes/run/river026.gd")
				var turns := [Vector2(1950,-246),Vector2(2354,r.deck_y(2354)),Vector2(2354,-185),run.caches.risk]
				if risk_bridge_i < turns.size()-1 and at.distance_to(turns[risk_bridge_i]) < 22.0:
					risk_bridge_i += 1
				if risk_bridge_i < 2 and at.x>2345.0:
					risk_bridge_i = 2
				goal = turns[risk_bridge_i]
		elif not run.act.chapel:
			var arrival: Array[Vector2] = [Vector2(3210,run.J.trail(3210)),Vector2(3295,-38),Vector2(3370,-109),Vector2(3450,-127),run.J.chapel_entry()]
			if chapel_entry_i < arrival.size()-1 and at.distance_to(arrival[chapel_entry_i]) < 34:
				chapel_entry_i += 1
			goal = arrival[chapel_entry_i]
		elif run.boss_won:
			if not run.act.drops_taken.has("boss"):
				goal = run.loot.at.boss
			else:
				goal = run.exit_point+Vector2(51,0)
		elif run.act.chapel and not reached_route:
			var departure: Array[Vector2] = [Vector2(3540,-130),Vector2(3630,-121),Vector2(3740,-62),Vector2(3810,run.J.trail(3810))]
			if take_watch:
				departure = [Vector2(3540,-135),Vector2(3470,-113),Vector2(3375,-102),Vector2(3295,-38)]
			if chapel_exit_i < departure.size()-1 and at.distance_to(departure[chapel_exit_i]) < 28:
				chapel_exit_i += 1
			goal = departure[chapel_exit_i]
			if chapel_exit_i == departure.size()-1 and at.distance_to(goal) < 30:
				reached_route = true
		elif take_watch and not run.act.claimed.has("crypt"):
			# Approach the south stair along the open western edge of the crypt.
			var approach: Array[Vector2] = [Vector2(3370,215),Vector2(3380,365),Vector2(3485,351)]
			if crypt_entry_i < 2 and at.distance_to(approach[crypt_entry_i]) < 28:
				crypt_entry_i += 1
			goal = approach[crypt_entry_i]
			if at.distance_to(run.caches.crypt)<70:
				_key(KEY_F)
		elif take_watch and not run.act.drops_taken.has("crypt"):
			goal = run.loot.at.crypt
		elif take_watch and not run.act.claimed.has("sluice"):
			goal = Vector2(3220,-42)
			if at.distance_to(goal)<85:
				_key(KEY_F)
		elif take_watch and not run.act.watch:
			var watch_route: Array[Vector2] = [Vector2(4565,215), Vector2(4670,393), Vector2(4820,432), Vector2(4914,366), run.act_map.position_for(&"watch")]
			if watch_entry_i < watch_route.size()-1 and at.distance_to(watch_route[watch_entry_i]) < 32:
				watch_entry_i += 1
			goal = watch_route[watch_entry_i]
			if watch_entry_i == watch_route.size()-1 and at.distance_to(goal) < 78:
				_key(KEY_F)
		elif take_watch and not run.act.claimed.has("cellar"):
			goal = Vector2(4817,320)
			if at.x > 4860.0:
				goal = Vector2(at.x,384.0) if at.y<360.0 else Vector2(4817,381.0)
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
			var hold: Vector2 = run.J.chapel_entry() if run.encounter == "chapel" else run.act_map.position_for(StringName(run.encounter))
			goal = hold + (goal-hold).limit_length(213.0)
		if run.encounter == "" and absf(at.y)>433.0:
			goal = Vector2(at.x-12.0,at.y*.67)
		if run.act.watch and run.encounter == "" and at.x>4750.0 and at.x<5160.0 and goal.x>5035.0:
			var exit_turns := [Vector2(4930,391), Vector2(5000,405), Vector2(5170,286)]
			if watch_exit_i < exit_turns.size()-1 and at.distance_to(exit_turns[watch_exit_i]) < 34:
				watch_exit_i += 1
			goal = exit_turns[watch_exit_i]
		if run.encounter == "" and at.x < 3910.0 and goal.x > 3910.0 and at.x > 3740.0:
			goal = Vector2(3950.0,run.J.trail(3900.0))
		if run.encounter == "" and run.act.claimed.has("lighting") and at.x > 6110.0 and at.x < 6390.0 and goal.x > 6386.0:
			var throat: float = run.J.trail(6350.0)
			goal = Vector2(6260.0,throat) if absf(at.y-throat)>26.0 and at.x<6300.0 else Vector2(6420.0,throat)
		var river_steer := false
		if (at.x < 2302.0 and goal.x >= 2270.0 and run.encounter == "") or (at.x > 2075.0 and goal.x <= 2060.0 and run.encounter == ""):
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
		if (run.encounter == "" or run.encounter in ["watch","chapel"]) and not river_steer and (run.outpost_return != "" or stuck_time > 19.0 or not path_points.is_empty() or (run.encounter in ["watch","chapel"] and not run.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at,goal,2)).is_empty())):
			if ticks - replan_tick >= 30 and (path_dest.distance_to(goal) > 30.0 or path_points.is_empty() or (stuck_time > 52.0 and ticks-replan_tick > 90)):
				path_points = _path_around(at,goal)
				path_dest = goal
				replan_tick = ticks
				if not path_points.is_empty():
					stuck_time = 0.0
			if path_dest.distance_to(goal) <= 30.0:
				while not path_points.is_empty() and at.distance_to(path_points[0]) < 13.0:
					path_points.remove_at(0)
				if not path_points.is_empty():
					travel = path_points[0] - at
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

func _magic_dodge(b: Node2D, at: Vector2) -> Vector2:
	var shots: Array = b.shards.duplicate()
	for fire: Dictionary in b.flames:
		shots.append({"p":fire.pos,"v":fire.v})
	if not shots.is_empty():
		for shot: Dictionary in shots:
			var where: Vector2 = shot.get("p",Vector2.INF)
			var velocity: Vector2 = shot.get("v",Vector2.ZERO)
			if velocity.length_squared() < 0.1:
				continue
			var v := velocity.normalized()
			var delta := at - where
			var along := delta.dot(v)
			var across := delta.dot(v.orthogonal())
			if along >= -8.0 and along <= 80.0 and absf(across) <= 23.0:
				return v.orthogonal() * (1.0 if across >= 0.0 else -1.0)
	return Vector2.ZERO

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


func _path_around(at: Vector2, target: Vector2) -> PackedVector2Array:
	var cell := 22.0
	var goal := at + (target-at).limit_length(445.0)
	var low := at.min(goal) - Vector2(206,207)
	var high := at.max(goal) + Vector2(206,207)
	var dimensions := Vector2i(ceili((high.x-low.x)/cell),ceili((high.y-low.y)/cell))
	var nav := AStarGrid2D.new()
	nav.region = Rect2i(Vector2i.ZERO,dimensions)
	nav.cell_size = Vector2.ONE*cell
	nav.offset = low
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	var disk := CircleShape2D.new()
	disk.radius = 13.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = disk
	q.collision_mask = 2
	var space: PhysicsDirectSpaceState2D = run.get_world_2d().direct_space_state
	var first := Vector2i.ZERO
	var last_ := Vector2i.ZERO
	var near1 := INF
	var near2 := INF
	for y in range(dimensions.y):
		for x in range(dimensions.x):
			var ix := Vector2i(x,y)
			var world := nav.get_point_position(ix)
			q.transform = Transform2D(0.0,world)
			q.motion = Vector2.ZERO
			if not space.intersect_shape(q,1).is_empty():
				nav.set_point_solid(ix)
				continue
			var from := at.distance_squared_to(world)
			var to_ := goal.distance_squared_to(world)
			if from < near1:
				first = ix
				near1 = from
			if to_ < near2:
				last_ = ix
				near2 = to_
	if near1 == INF or near2 == INF:
		return PackedVector2Array()
	return nav.get_point_path(first,last_,true)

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
