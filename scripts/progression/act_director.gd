extends "res://scripts/progression/forest_run.gd"

const MAP := preload("res://scenes/run/act_map.gd")
const J := preload("res://scenes/run/journey025.gd")
const ROUTE := preload("res://scripts/progression/journey_route025.gd")
const WARDEN := preload("res://scripts/combat/barrow_warden.gd")
const ACT_LOOT := preload("res://scripts/progression/act_loot.gd")
const SPELL_FX := preload("res://scripts/combat/act_spell_028.gd")
const SPELL_DIAL := preload("res://scripts/ui/spell_dial_028.gd")
const LEDGER := preload("res://scripts/progression/act_ledger.gd")

var loot: Node2D
var act_map: Node2D
var act := LEDGER.new()
var encounter := ""
var outpost_return := ""
var boss_node: Node2D
var boss_won := false
var dash_cd := 0.0
var cue_seen := false
var objective: Label
var stock: Label
var action_panel: VBoxContainer
var action: Button
var vendor: Button
var spell_dial: Control
var spell_fx: Node2D
var spell_pointer := -1
var spell_slot := 0
var spell_start := Vector2.ZERO
var step_drag := Vector2.ZERO
const CANCEL_DISTANCE := 134.0
var pending_aim := Vector2.ZERO
var exit_point: Vector2
var caches := {}
var cue: AudioStreamPlayer
var guide := true
var gate_mark: Line2D
var watch_mark: Line2D
var risk_cue_seen := false
var zone_index := -1
var zone_clock := 0.0
var journey: Node
var pending_skill := 0
var pending_duration := 0.0
var offered_action := ""
var touch_buttons: Dictionary = {}

func _ready() -> void:
	super._ready()
	chapel.bell.bus = &"ActEffects"
	act_map = MAP.new()
	act_map.player = player
	act_map.forest = $Forest
	add_child(act_map)
	move_child(act_map, world.get_index())
	$Forest.configure_act_paths(act_map.loops+J.side_paths())
	chapel.position = act_map.position_for(&"chapel")
	chapel.show()
	player.terrain_surface = surface_at
	player.terrain_pace = surface_speed_at
	$DungeonAudio.set_acoustics(Callable(self,"surface_at"),Callable(chapel,"interior_amount"))
	player.get_node("Marker").footstep.connect(func(at: Vector2) -> void: chapel.foot_contact(at, 1.0))
	waves.foe_spawned.connect(_connect_foam)
	player.global_position = act_map.position_for(&"start")
	exit_point = Vector2(J.EXIT_X,J.trail(J.EXIT_X))
	caches = {"risk":Vector2(2280,-224), "supplies":Vector2(4140,J.trail(4140)+34), "ford":_road_point(1)+Vector2(20,15),
		"cellar":Vector2(4817,J.site(&"watch").y-46), "crypt":Vector2(3485,310), "elite":Vector2(6030,351)}
	loot = ACT_LOOT.new()
	world.add_child(loot)
	loot.setup(self)
	loot.item_picked.connect(_on_act_item_picked)
	spell_fx = SPELL_FX.new()
	spell_fx.runs = self
	world.add_child(spell_fx)
	_build_act_hud()
	_prepare_cue()
	watch_mark = _mark_site(act_map.position_for(&"watch")+Vector2(-65,45),Color(0.52,0.48,0.38,0.38),9.0)
	watch_mark.hide()
	gate_mark = _mark_site(exit_point, Color(0.78,0.69,0.43,0.42), 15.0)
	gate_mark.hide()
	journey = ROUTE.new()
	add_child(journey)
	journey.bind(self)
	var life := preload("res://scenes/run/living_world031.gd").new()
	life.name = "LivingWorld"
	life.run = self
	world.add_child(life)
	_place_architecture()
	_show_menu("АКТ I  /  ЛЕС ПОД МОРОКОМ", "Лесная тропа", "С тех пор как умолк колокол, мёртвые стерегут дорогу.\nВерни голос часовне. Иди на восток, меч ударит сам.")
	_add_button("Войти в лес", _start_wave)
	var previous := LEDGER.new()
	if previous.load_slot():
		_add_button("Акт I завершён · Вернуться к кургану" if previous.checkpoint == "exit" else "Продолжить от костра", _resume_act)
	_add_button("Играть без указателей", _no_guide)
	var ui := preload("res://scripts/ui/act_polish_ui.gd").new()
	ui.name = "ActPolishUI"
	add_child(ui)
	ui.bind(self)
	if preload("res://scripts/mobile0311.gd").enabled():
		var monitor := preload("res://scripts/mobile0311.gd").new()
		monitor.name = "MobileReport"
		add_child(monitor)
		monitor.bind(self,ui)
	loot.item_picked.connect(func(_id: String, _item: String) -> void: ui.notify_loot())

func _place_architecture() -> void:
	var design := preload("res://scenes/run/architecture025.gd")
	for id in [&"watch",&"gate"]:
		var prop := design.new()
		prop.kind = id
		prop.hero = player
		prop.loot = loot
		prop.position = J.site(&"watch") if id == &"watch" else _gate()
		prop.name = "LandmarkWatch" if id == &"watch" else "LandmarkGate"
		world.add_child(prop)

func _connect_foam(foe: Node2D) -> void:
	if foe.has_signal("footstep"):
		foe.footstep.connect(func(at: Vector2, _kind: StringName) -> void: chapel.foot_contact(at, 0.63))

func surface_at(at: Vector2) -> StringName:
	var river_surface := preload("res://scenes/run/river026.gd").surface(at)
	if river_surface != &"":
		return river_surface
	if is_instance_valid(chapel) and chapel.has_method("surface_at"):
		var building: StringName = chapel.call("surface_at",at)
		if building != &"":
			return building
	var boss_center: Vector2 = act_map.position_for(&"boss")
	if boss_center.distance_squared_to(at) < 245.0 * 245.0 or (at.x > J.DIVIDES[3] - 90.0 and absf(at.y-J.trail(at.x)) < 50.0):
		return &"stone"
	var trail_height: float = $Forest._trail_y(at.x)
	var from_road := absf(at.y-trail_height)
	return &"mud" if from_road < 26.0 or (from_road < 63.0 and sin(at.x*0.009+at.y*0.015)>0.5) else &"leaves"

func surface_speed_at(at: Vector2) -> float:
	match surface_at(at):
		&"water": return 0.78
		&"mud": return 0.96
		_: return 1.0

func _no_guide() -> void:
	guide = false
	_start_wave()

func _start_wave() -> void:
	if act.checkpoint == "" and not FileAccess.file_exists(act.path):
		journey.save_at("start")
	state = State.COMBAT
	overlay.hide()
	player.cancel_joystick()
	world.process_mode = Node.PROCESS_MODE_INHERIT
	inventory.set_available(true)
	wave_index = mini(act.wave, 2)
	wave_label.text = "ЛЕС ПОД МОРОКОМ"
	enemy_label.text = "ЛЕС ТИХ"
	encounter = ""

func _resume_act() -> void:
	if not act.load_slot():
		return
	loot.restore()
	boss_won = act.boss_defeated
	gate_mark.visible = boss_won
	if act.watch:
		watch_mark.default_color = GOLD
		watch_mark.show()
	for perk in act.upgrades:
		_apply_perk(perk)
	chapel.held = act.chapel
	chapel.queue_redraw()
	journey.resume()
	player.global_position = journey.pos(act.checkpoint)
	player.get_node("Camera2D").reset_smoothing()
	act_map.reveal_near(player.global_position, 3)
	_start_wave()

func _apply_perk(upgrade: String) -> void:
	match upgrade:
		"damage": attack.damage += 1
		"range":
			attack.attack_range += 10.0
			attack.attack_interval *= 0.85
		"recovery":
			player.heal(40)
			attack.attack_interval *= 0.85

func _choose_upgrade(upgrade: String) -> void:
	if state != State.UPGRADE:
		return
	act.upgrades.append(upgrade)
	_apply_perk(upgrade)
	_start_wave()
	loot.request_save()

func _road_point(i: int) -> Vector2:
	if i == 1:
		var r := preload("res://scenes/run/river026.gd")
		return Vector2(2295.0,r.deck_y(2295.0))
	var x: float = J.BEATS[clampi(i,0,2)]
	return Vector2(x, $Forest._trail_y(x))

func _process(delta: float) -> void:
	fps_tick += delta
	if fps_tick >= 0.7:
		fps_tick = 0
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	if not is_instance_valid(objective):
		return
	if state != State.COMBAT or inventory.is_open or loot.trade_open or (is_instance_valid(journey) and journey.atlas.window.visible):
		pending_skill = 0
		offered_action = ""
		touch_buttons.clear()
		action_panel.hide()
		_cancel_spell_pointer()
		spell_dial.hide()
		objective.hide()
		stock.hide()
		return
	action_panel.show()
	objective.show()
	stock.show()
	if spell_slot == 2:
		_preview_step()
	act.tick(delta)
	bell_cooldown = maxf(0, bell_cooldown - delta)
	dash_cd = maxf(0, dash_cd - delta)
	_flush_skill(delta)
	_tick_route()
	_refresh_act_hud()
	var zone := J.zone(player.global_position.x)
	journey.tick(delta)
	$DungeonAudio.set_scene(player.global_position, encounter, _near_camp(), boss_won)
	if zone_clock > 0.0 and encounter == "" and outpost_return == "":
		zone_clock -= delta
		wave_label.text = str(J.ZONE_TITLES[zone]).to_upper()
	if encounter == "boss" and not boss_won:
		var middle: Vector2 = act_map.position_for(&"boss")
		var v: Vector2 = player.global_position - middle
		if v.length() > 225.0:
			player.global_position = middle + v.limit_length(225.0)

func _tick_route() -> void:
	journey.route()
	if encounter == "" and act.chapel and player.global_position.distance_to(caches.supplies) < 51.0 and act.take_loot("supplies",5):
		loot.activate("supplies")
		loot.request_save()

func _on_wave_cleared() -> void:
	if state != State.COMBAT:
		return
	var completed := encounter
	encounter = ""
	match completed:
		"forest":
			journey.event("forest-cleared-%d" % act.wave)
			act.take_loot("forest_" + str(act.wave), 2)
			act.wave += 1
			if act.wave == 1:
				loot.activate("starter")
			if act.wave == 2:
				loot.activate("starter_armor")
				loot.activate("ford")
			if act.wave == 3:
				loot.request_save()
				wave_label.text = "ЗАТОПЛЕННАЯ ЧАСОВНЯ"
				enemy_label.text = "ДОЗОР ВПЕРЕДИ"
			else:
				state = State.UPGRADE
				_show_menu("ВОЛНА %d ОТБИТА" % act.wave, "Выбери усиление", "Теперь можно идти дальше по тропе.")
				_add_button("Сильный удар  ·  +1 к урону", _choose_upgrade.bind("damage"))
				_add_button("Широкий замах  ·  дальность +%d, пауза −15%%" % int(minf(10,attack.EDGE_REACH_CAP-attack.reach_now())), _choose_upgrade.bind("range"))
				_add_button("Передышка  ·  +40 здоровья, пауза −15%", _choose_upgrade.bind("recovery"))
		"chapel","watch":
			if journey.advance_capture(completed):
				return
			outpost_return = completed
			enemy_label.text = "ДОЗОР РАЗБИТ"
		"ash":
			act.take_loot("ash", 9)
			journey.sync()
			loot.request_save()
			wave_label.text = "ПРОХОД НА ТРАКТЕ ОТКРЫТ"
		"den","ridge":
			act.take_loot(completed, 9)
			act.gold += 9
			journey.event(completed+"-cleared")
			loot.request_save()
			enemy_label.text = "СТАЯ РАЗОГНАНА  •  +9 ЗОЛОТА"
		"elite":
			act.take_loot("elite", 7)
			journey.register(&"elite","Склеп без имени",caches.elite)
			act.atlas = journey.atlas.export_atlas()
			loot.activate("elite")
			loot.request_save()
		"risk":
			act.take_loot("risk", 6)
			loot.activate("risk")
			journey.register(&"risk","Тайник в руинах",caches.risk)
			act.atlas = journey.atlas.export_atlas()
			loot.request_save()
			enemy_label.text = "НАЙДЕН ЛОМ"

func _capture(id: String) -> void:
	if not act.capture(id):
		return
	outpost_return = ""
	if act.take_loot(id, 6 if id == "chapel" else 8):
		act.gold += 8 if id == "chapel" else 12
	if id != "watch":
		loot.activate(id)
	loot.snapshot()
	act_map.reveal_near(act_map.position_for(StringName(id)), 3)
	if id == "chapel":
		chapel.held = true
		chapel.enter_capture()
	else:
		watch_mark.default_color = GOLD
		watch_mark.show()
		$ActPolishUI.teach(&"dash","Удерживай шаг и тяни для прицела. Дальше кнопок — отмена." if OS.has_feature("mobile") else "E · Шаг по ходу движения. Удерживай значок для прицела.",5.5)
		cue.play()
	act.rest(id)
	player.heal(player.MAX_HEALTH)
	journey.event("capture-"+id)
	journey.sync()
	var saved: bool = journey.save_at(id) == OK
	wave_label.text = "ФОРПОСТ ВЗЯТ"
	enemy_label.text = "ТЕРРИТОРИЯ УДЕРЖАНА" if saved else "ОШИБКА СОХРАНЕНИЯ"

func _near_camp() -> String:
	for id in ["chapel","watch"]:
		if act.held(id) and player.global_position.distance_to(act_map.position_for(StringName(id))) <= 100.0:
			return id
	return ""

func _gate() -> Vector2:
	return Vector2(J.GATE_X,J.trail(J.GATE_X))

func _interact() -> void:
	if state != State.COMBAT or inventory.is_open or loot.trade_open:
		return
	if loot.try_pickup():
		return
	if encounter != "" or journey.try_interact():
		return
	var camp := _near_camp()
	var at: Vector2 = player.global_position
	if boss_won and at.distance_to(exit_point) <= 105.0:
		_finish_act()
	elif journey.can_enter_graves() and not boss_won and at.distance_to(_gate()) <= 88.0 and outpost_return == "":
		_start_boss()
	elif act.chapel and not act.watch and outpost_return == "" and at.distance_to(act_map.position_for(&"watch")) <= 105.0:
		journey.begin_capture("watch")
	elif camp != "":
		if act.rest(camp):
			player.heal(player.MAX_HEALTH)
		loot.snapshot()
		enemy_label.text = "СОХРАНЕНО" if journey.save_at(camp) == OK else "ОШИБКА СОХРАНЕНИЯ"

func _sell_scrap() -> void:
	if state != State.COMBAT or inventory.is_open or encounter != "":
		return
	var camp := _near_camp()
	if camp.is_empty() or act.scrap == 0:
		return
	var got: int = act.sell()
	enemy_label.text = "+%d ЗОЛОТА" % got
	act.save_at(camp)

func _start_boss() -> void:
	if encounter != "" or boss_won:
		return
	journey.reach_safe()
	journey.event("boss")
	encounter = "boss"
	wave_label.text = "СТОРОЖ КУРГАНА"
	var center: Vector2 = act_map.position_for(&"boss")
	boss_node = WARDEN.new()
	boss_node.target = player
	boss_node.arena_center = center
	boss_node.arena_radius = 211.0
	boss_node.position = center + Vector2(54,0)
	boss_node.defeated.connect(_defeat_boss)
	boss_node.combat_cue.connect($DungeonAudio.play_cue)
	boss_node.summon_requested.connect(_summon_from_boss)
	waves.add_child(boss_node)
	boss_node.modulate.a = 0.12
	boss_node.create_tween().tween_property(boss_node,"modulate:a",1.0,0.64)
	boss_node._scatter(boss_node.global_position,Vector2.UP,24,Color("#bea378"))
	if player.global_position.distance_to(center) > 223.0:
		player.global_position = center+(player.global_position-center).limit_length(223.0)
	cue.play()

func _summon_from_boss(points: Array[Vector2]) -> void:
	for point in points:
		var foe: Node2D = waves.spawn_unit("skeleton", point, false)
		var art := foe.get_node("Sprite") as Sprite2D
		var normal := art.scale.y
		art.scale.y = normal*.13
		foe.modulate.a = .07
		foe.remove_from_group("attack_targets")
		foe.set_physics_process(false)
		var rise := foe.create_tween().set_parallel(true)
		rise.tween_property(art,"scale:y",normal,.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		rise.tween_property(foe,"modulate:a",1.0,.33)
		rise.chain().tween_callback(func() -> void:
			if is_instance_valid(foe) and not foe.is_queued_for_deletion():
				if boss_won:
					foe.queue_free()
					return
				foe.add_to_group("attack_targets")
				foe.set_physics_process(true)
		)

func _defeat_boss() -> void:
	boss_won = true
	act.boss_defeated = true
	journey.event("boss-defeated")
	journey.sync()
	loot.activate("boss")
	encounter = ""
	loot.request_save()
	for enemy in get_tree().get_nodes_in_group("attack_targets"):
		enemy.take_hit(999)
	wave_label.text = "КУРГАН ПАЛ"
	enemy_label.text = "ПУТЬ ОТКРЫТ"
	gate_mark.show()
	cue.play()

func _finish_act() -> void:
	if state != State.COMBAT or not boss_won:
		return
	journey.event("act-complete")
	loot.snapshot()
	journey.save_at("exit")
	state = State.VICTORY
	_show_menu("АКТ I ЗАВЕРШЁН", "Туман отступил", "Часовня: взята.\nСторожка: %s.\nТерритория: %d / 2. Золото: %d.\nВосточный выход ведёт к следующему биому." % ["взята" if act.watch else "пропущена", act.territory, act.gold])
	_add_button("Новый забег", _restart)

func _can_cast() -> bool:
	if not is_instance_valid(spell_dial) or not is_instance_valid(loot) or not is_instance_valid(journey):
		return false
	if state != State.COMBAT or inventory.is_open or loot.trade_open or journey.atlas.window.visible:
		return false
	var polish := get_node_or_null("ActPolishUI")
	return not (polish and is_instance_valid(polish.settings) and polish.settings.visible)

func _cast_bell() -> void:
	if not _can_cast() or not act.chapel:
		return
	if bell_cooldown > 0.0:
		_queue_small(1,bell_cooldown)
		return
	bell_cooldown = 8.0
	loot.arm_relic(&"bell")
	$ActPolishUI.notify_skill()
	chapel.bell.play()
	spell_dial.show_cast(1)
	spell_fx.toll(player.global_position)

func _cast_dash(aim := Vector2.ZERO) -> void:
	if not _can_cast() or not act.watch:
		return
	if dash_cd > 0.0:
		_queue_small(2,dash_cd,aim)
		return
	dash_cd = 6.0
	var before: Vector2 = player.global_position
	if not aim.is_zero_approx():
		player.dash_heading = aim.normalized()
	player.act_dash()
	$ActPolishUI.notify_skill()
	spell_dial.show_cast(2)
	if player.last_dash_distance > 3.0:
		loot.arm_relic(&"dash")
		spell_fx.sever(before,player.global_position)

func _queue_small(id: int, duration: float, aim := Vector2.ZERO) -> void:
	if duration <= 0.18:
		pending_skill = id
		pending_aim = aim
		pending_duration = 0.22

func _flush_skill(delta: float) -> void:
	if pending_skill == 0:
		return
	pending_duration -= delta
	if pending_duration < 0.0:
		pending_skill = 0
		return
	var id := pending_skill
	if (id == 1 and bell_cooldown <= 0.0) or (id == 2 and dash_cd <= 0.0):
		pending_skill = 0
		if id == 1: _cast_bell()
		else: _cast_dash(pending_aim)

func _on_health_changed(current: int) -> void:
	health_bar.value = current
	health_label.text = "ЗДОРОВЬЕ   %d / %d" % [current,player.MAX_HEALTH]
	if current != 0 or state != State.COMBAT:
		return
	state = State.DEFEAT
	pending_skill = 0
	player.cancel_joystick()
	inventory.set_available(false)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var near_boss := encounter == "boss"
	var style := next_death_pose
	next_death_pose = (next_death_pose + 1)%4
	await player.get_node("Marker").play_death(style)
	_show_menu("ЛЕС ЗАПОМНИЛ ТЕБЯ","Ты пал","Дозорный огонь остался у ворот. Страж вернётся с полной силой." if near_boss else "Можно продолжить от последнего безопасного места.")
	_add_button("Вернуться к последнему огню",_restart)

func _input(event: InputEvent) -> void:
	if not _can_cast():
		_cancel_spell_pointer()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1 and not OS.has_feature("mobile"):
		if _spell_press(-2,event.position) if event.pressed else _spell_release(-2,event.position,false):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and event.device != -1:
		if spell_pointer == -2: step_drag = event.position-spell_start
		spell_dial.hover = spell_dial.slot_at(event.position)
		spell_dial.queue_redraw()
		if spell_pointer == -2: get_viewport().set_input_as_handled()
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag) or event.device == -1:
		return
	if event is InputEventScreenDrag:
		if spell_pointer == event.index: step_drag = event.position-spell_start
		if touch_buttons.has(event.index) or spell_pointer == event.index:
			get_viewport().set_input_as_handled()
		return
	if event.pressed and not event.canceled:
		if _spell_press(event.index,event.position):
			get_viewport().set_input_as_handled()
			return
		for button: Button in [action,vendor]:
			if _inside_button(button,event.position):
				touch_buttons[event.index] = button
				get_viewport().set_input_as_handled()
				return
	elif _spell_release(event.index,event.position,event.canceled):
		get_viewport().set_input_as_handled()
	elif touch_buttons.has(event.index):
		var button: Button = touch_buttons[event.index]
		touch_buttons.erase(event.index)
		get_viewport().set_input_as_handled()
		if not event.canceled and _inside_button(button,event.position):
			button.pressed.emit()

func _spell_press(pointer: int, position_: Vector2) -> bool:
	var slot: int = spell_dial.slot_at(position_)
	if slot == 0: return false
	if spell_pointer == -1:
		spell_pointer = pointer
		spell_start = position_
		spell_slot = slot
		spell_dial.held = slot
		spell_dial.queue_redraw()
	return true

func _spell_release(pointer: int, position_: Vector2, canceled: bool) -> bool:
	if spell_pointer != pointer: return false
	var slot := spell_slot
	var at: int = spell_dial.slot_at(position_)
	var drag := position_-spell_start
	_cancel_spell_pointer()
	if not canceled:
		if slot == 1 and at == 1: _cast_bell()
		if slot == 2 and drag.length() < CANCEL_DISTANCE and at != 1 and (at == 2 or drag.length_squared() >= 24.0*24.0):
			_cast_dash(drag.normalized() if drag.length_squared() >= 19.0*19.0 else Vector2.ZERO)
	return true

func _preview_step() -> void:
	if dash_cd > 0.0 or step_drag.length() >= CANCEL_DISTANCE or spell_dial.slot_at(spell_start+step_drag) == 1:
		spell_fx.clear_step()
		return
	spell_fx.aim_step(player,step_drag.normalized() if step_drag.length() >= 19.0 else player.dash_heading)

func _cancel_spell_pointer() -> void:
	step_drag = Vector2.ZERO
	if spell_slot == 2 and is_instance_valid(spell_fx): spell_fx.clear_step()
	spell_pointer = -1
	spell_slot = 0
	if is_instance_valid(spell_dial) and spell_dial.held != 0:
		spell_dial.held = 0
		spell_dial.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_spell_pointer()
		touch_buttons.clear()

func _inside_button(button: Button, screen: Vector2) -> bool:
	if not button.is_visible_in_tree() or button.disabled:
		return false
	var local := button.get_global_transform_with_canvas().affine_inverse()*screen
	return Rect2(Vector2.ZERO,button.size).has_point(local)

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if loot.trade_open:
		if event.keycode == KEY_ESCAPE:
			loot.close_trade()
		get_viewport().set_input_as_handled()
		return
	match event.physical_keycode:
		KEY_Q: _cast_bell()
		KEY_E: _cast_dash()
		KEY_F: _interact()

func _direction_to(point: Vector2) -> String:
	return "   " + _bearing(point - player.global_position) if guide else ""


func _refresh_act_hud() -> void:
	wave_label.add_theme_font_size_override("font_size",19 if wave_label.text.length()>19 else 25)
	var at: Vector2 = player.global_position
	spell_dial.update_slots(act.chapel,act.watch,bell_cooldown,dash_cd)
	var camp := _near_camp()
	stock.text = "Владения %d/2  ·  Лом %d  ·  Золото %d" % [act.territory, act.scrap, act.gold]
	offered_action = ""
	vendor.visible = camp != "" and encounter == ""
	if encounter == "boss":
		objective.text = "Следи за замахом. Атакуй после удара."
		if is_instance_valid(boss_node):
			if boss_node.has_method("tell"):
				objective.text = boss_node.tell()
			elif boss_node.mode == 1:
				objective.text = "Следи за движением Сторожа."
		enemy_label.text = ""
	elif encounter in ["chapel","watch"]:
		wave_label.text = journey.capture_title(encounter)
		objective.text = journey.capture_status(encounter)
	elif encounter != "":
		objective.text = "Отбей нападение"
	elif boss_won:
		objective.text = "Выход с Могильного холма" + _direction_to(exit_point)
		if at.distance_to(exit_point) <= 105:
			_offer("Завершить акт [F]")
	elif outpost_return != "":
		if outpost_return == "chapel":
			objective.text = "Вернись к алтарю и закрепи захват" + _direction_to(chapel.capture_point())
		else:
			objective.text = "Вернись к сторожке и закрепи захват" + _direction_to(act_map.position_for(StringName(outpost_return)))
	elif act.wave < 3:
		var target := _road_point(act.wave)
		var stage := ["По сухой тропе","Дозор за мостом","К часовне через дозор"][act.wave] as String
		if act.wave == 1 and at.x < 2266.0:
			var r := preload("res://scenes/run/river026.gd")
			target = Vector2(2080,r.deck_y(2080)) if at.x<2070 or absf(at.y-r.deck_y(at.x))>45.0 else Vector2(2270,r.deck_y(2270))
			stage = "Перейди реку по мосту"
		objective.text = stage + _direction_to(target)
	elif not act.chapel:
		objective.text = "К воротам затопленного святилища" + _direction_to(J.chapel_entry())
	else:
		if not act.claimed.has("ash"):
			objective.text = "Вдоль Пепельного тракта" + _direction_to(J.site(&"ash")+Vector2(170.0,0.0))
		elif not act.claimed.has("chain"):
			objective.text = "Возьми цепь у северной арки" + _direction_to(J.site(&"chain"))
		elif not act.claimed.has("lighting"):
			objective.text = "Открой затвор у южного огня" + _direction_to(J.site(&"pyre"))
		else:
			objective.text = "Могильный двор" + _direction_to(_gate())
		if not act.watch:
			objective.text += "   ·   Сторожку можно пропустить"
		if act.claimed.has("ash") and at.distance_to(_gate()) <= 88 and journey.can_enter_graves():
			_offer("Войти в курган [F]")
		elif not act.watch and at.distance_to(act_map.position_for(&"watch")) <= 105:
			_offer("Начать захват [F]")
	if encounter == "":
		journey.offer_local(at)
	var local_loot: String = loot.nearest_drop()
	if local_loot != "":
		_offer(loot.pickup_label(local_loot))
	if camp != "" and encounter == "" and offered_action.is_empty():
		var seconds: int = ceili(act.cooldowns[camp])
		_offer("Сохранить [F]  ·  Отдых %d с" % seconds if seconds else "Костёр: отдых и сохранение [F]")
	if action.text != offered_action:
		action.text = offered_action
	action.visible = not offered_action.is_empty()

func _offer(caption: String) -> void:
	offered_action = caption.replace(" [F]","") if OS.has_feature("mobile") else caption


func _build_act_hud() -> void:
	objective = _label("", 17, GOLD)
	objective.position = Vector2(0, 76)
	objective.size.x = 960
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUD.add_child(objective)
	stock = _label("", 13, CREAM)
	stock.position = Vector2(24, 486)
	stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUD.add_child(stock)
	bell_button.hide()
	spell_dial = SPELL_DIAL.new()
	spell_dial.hide()
	$HUD.add_child(spell_dial)
	action_panel = VBoxContainer.new()
	action_panel.position = Vector2(588, 298)
	action_panel.custom_minimum_size.x = 324
	$HUD.add_child(action_panel)
	action = _skill_button("", _interact)
	vendor = _skill_button("Торговать у костра", loot.open_trade)
	action_panel.add_child(action)
	action_panel.add_child(vendor)

func _skill_button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(190, 39)
	button.focus_mode = Control.FOCUS_NONE
	GrimUI.button_style(button, false)
	button.pressed.connect(callback)
	return button

func _mark_site(at: Vector2, ink: Color, size: float) -> Line2D:
	var marker := Line2D.new()
	marker.position = at
	marker.points = PackedVector2Array([Vector2(-size,0), Vector2(-size*0.53,1), Vector2(0,0), Vector2(size*0.52,-1), Vector2(size,0)])
	marker.width = 2.0
	marker.default_color = Color(ink, minf(ink.a,0.27))
	world.add_child(marker)
	return marker

func _prepare_cue() -> void:
	cue = AudioStreamPlayer.new()
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 16000
	var data := PackedByteArray()
	data.resize(24000)
	for i in range(12000):
		var t := float(i) / 16000.0
		var amp := minf(1.0,t*120) * exp(-5*t) * (1.0-t/0.75)
		data.encode_s16(i*2,roundi((sin(t*TAU*58)+0.36*sin(t*TAU*119))*amp*15000))
	tone.data = data
	cue.stream = tone
	cue.volume_db = -17
	cue.bus = &"ActEffects"
	add_child(cue)



func _on_act_item_picked(_source: String, item_id: String) -> void:
	if _source != "vendor":
		return
	var audio: Node = $DungeonAudio
	if not audio.has_method("play_cue"):
		return
	var gear: Dictionary = loot.ITEMS.materialize(item_id)
	var key: StringName = &"loot" if int(gear.get("rarity", 0)) == 0 else &"loot_rare"
	audio.call("play_cue", key, player.global_position)
