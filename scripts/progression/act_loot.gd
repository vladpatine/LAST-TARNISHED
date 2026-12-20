extends Node2D

signal item_picked(source: String, item: String)

const ART := preload("res://scripts/ui/loot_art.gd")
const ITEMS := preload("res://scripts/progression/act_items.gd")
const UI := preload("res://scripts/ui/grimdark_theme.gd")
const DROPS := {"starter":"sword_1_2","risk":"warden_pike","supplies":"silver_relic","chapel":"wax_seal","watch":"watch_blade","boss":"grave_trophy","ford":"trail_blade","cellar":"watch_blade","crypt":"bell_metal","elite":"heavy_iron","starter_armor":"armor_0_0","ford_cloak":"cloak_1_2"}
const POTION_TEXTURE := preload("res://assets/art/interface/ember_potion.svg")
const CHAOS_RATE := 0.006
const GEAR_RATE := 0.062
var run: Node
var at := {}
var trade_open := false
var trade_panel: ColorRect
var trade_menu: VBoxContainer
var confirm_slot := -1
var weapon_rule := {}
var _nearest := ""
var _save_queued := false
var _placed := {}
var _elapsed := 0.0
var _born := {}
var _landed := {}
var _alt_held := false
var _alt_canvas: Node2D
var _clearance := CircleShape2D.new()
var _relic_until := -1.0
var _relic_sting: AudioStreamWAV
var _equip_sting: AudioStreamWAV
var _gear_voice: AudioStreamPlayer
var _bonus_rng := RandomNumberGenerator.new()

func setup(director: Node) -> void:
	run = director
	z_index = 8
	_clearance.radius = 8.0
	_alt_canvas = Node2D.new()
	_alt_canvas.z_as_relative = false
	_alt_canvas.z_index = 14
	_alt_canvas.draw.connect(_draw_alt)
	add_child(_alt_canvas)
	var forest: Node = run.get_node("Forest")
	at = {
		"starter": run._road_point(0) + Vector2(46,24),
		"starter_armor": run._road_point(1) + Vector2(143,-66),
		"ford_cloak": run.caches.get("ford",Vector2(527.0,forest._trail_y(527.0))) + Vector2(-36,27),
		"risk": run.caches.risk,
		"supplies": run.caches.supplies,
		"chapel": run.chapel.global_position + Vector2(40.0,0),
		"watch": run.act_map.position_for(&"watch") + Vector2(44.0,0),
		"boss": run.act_map.position_for(&"boss") + Vector2(95.0,0),
		"ford": run.caches.get("ford", Vector2(527.0, forest._trail_y(527.0))),
	}
	for site in ["cellar","crypt","elite"]:
		if run.caches.has(site):
			at[site] = run.caches[site]
	_relic_sting = _make_foley(295.0, 0.42, true)
	_equip_sting = _make_foley(102.0, 0.24, false)
	_gear_voice = AudioStreamPlayer.new()
	_gear_voice.process_mode = Node.PROCESS_MODE_ALWAYS
	_gear_voice.bus = &"ActEffects" if AudioServer.get_bus_index(&"ActEffects") >= 0 else &"Master"
	_gear_voice.volume_db = -13.0
	add_child(_gear_voice)
	run.attack.set_meta("act_loot", self)
	run.inventory.compare_attack = run.attack
	run.inventory.weapon_changed.connect(_equip_changed)
	run.inventory.gear_changed.connect(_sync_gear)
	run.inventory.contents_changed.connect(_inventory_changed)
	run.waves.foe_spawned.connect(_enroll_ordinary)
	_bonus_rng.randomize()
	_sync_gear()

func activate(id: String) -> void:
	if id == "ford":
		activate("ford_cloak")
	if DROPS.has(id) and at.has(id):
		if id in ["watch","cellar"] and (run.act.drops_seen.has("watch") or run.act.drops_seen.has("cellar")) and not run.act.drops_seen.has(id):
			return
		if id == "crypt" and run.act.shop_sold.has("bell_metal"):
			return
		if not run.act.drops_seen.has(id):
			_born[id] = _elapsed
			_placed.erase(id)
		run.act.drops_seen[id] = true
		queue_redraw()

func restore() -> void:
	# Rebuild earned rewards at their encounters, never in the starting camp.
	if run.act.wave >= 1:
		activate("starter")
	if run.act.wave >= 2:
		activate("starter_armor")
	for token: String in run.act.bonus_drops:
		var record: Dictionary = run.act.bonus_drops[token]
		if not record.taken:
			at[token] = Vector2(float(record.at[0]),float(record.at[1]))
	run.inventory.restore_catalogue(run.act.items,run.act.equipped,run.act.armor,run.act.cloak,run.act.chaos_points)
	queue_redraw()

func _sync_gear() -> void:
	var worn: Dictionary = run.inventory.clothes
	run.player.equipped_guard = int(worn.armor.get("guard",0))
	run.player.equipped_stride = float(worn.cloak.get("stride",0))
	run.player.get_node("Marker").set_equipment(str(run.inventory.weapon.get("id","")),str(worn.armor.get("id","")),str(worn.cloak.get("id","")))

func _enroll_ordinary(foe: Node2D) -> void:
	if run.encounter == "boss" or not foe.has_signal("defeated"):
		return
	var variant := str(foe.get("variant"))
	if variant == "boar_ember":
		foe.defeated.connect(func() -> void:
			if not is_instance_valid(foe) or run.act.claimed.has("boar_ember"):
				return
			if not _drop_bonus(ITEMS.HEALING,foe.global_position).is_empty():
				run.act.claimed["boar_ember"] = true
				run.journey.event("ember-boar-defeated")
		,CONNECT_ONE_SHOT)
		return
	if variant not in ["skeleton","bone_warrior","armored_knight","grave_champion"] and not variant.contains("wolf"):
		return
	foe.defeated.connect(func() -> void:
		if is_instance_valid(foe):
			_roll_bonus(foe.global_position,variant)
	,CONNECT_ONE_SHOT)

func _roll_bonus(point: Vector2, kind: String) -> void:
	var roll := _bonus_rng.randf()
	if roll < CHAOS_RATE:
		_drop_bonus(ITEMS.CHAOS,point)
	elif roll < GEAR_RATE:
		var r := _bonus_rng.randf()
		var rarity := 4 if r < .021 and point.x > 5700.0 else 3 if r < .074 and point.x > 3400.0 else 2 if r < .25 and point.x > 1800.0 else 1 if r < .63 else 0
		var item_kind: String = ITEMS.KINDS[_bonus_rng.randi_range(0,3)]
		if kind.contains("wolf") and _bonus_rng.randf() < .58:
			item_kind = "cloak"
		_drop_bonus("%s_%d_%d" % [item_kind,rarity,_bonus_rng.randi_range(0,4)],point)

func _drop_bonus(item: String, point: Vector2) -> String:
	if (ITEMS.item_slot(item).is_empty() and item not in [ITEMS.CHAOS,ITEMS.HEALING]) or run.act.bonus_drops.size() >= (72 if item == ITEMS.HEALING else 71):
		return ""
	var token := "bonus_%d" % run.act.bonus_drops.size()
	run.act.bonus_drops[token] = {"id":item,"at":[point.x,point.y],"taken":false}
	at[token] = point
	_born[token] = _elapsed
	queue_redraw()
	request_save()
	return token

func _item_at(token: String) -> String:
	if run.act.bonus_drops.has(token):
		return str(run.act.bonus_drops[token].id)
	return str(DROPS.get(token,""))

func _equip_changed(_equipped: bool) -> void:
	var now := ITEMS.materialize(str(run.inventory.weapon.get("id", "")))
	run.attack.damage += int(now.get("damage", 0)) - int(weapon_rule.get("damage", 0))
	run.attack.attack_range += float(now.get("reach", 0.0)) - float(weapon_rule.get("reach", 0.0))
	run.attack.attack_interval *= float(now.get("tempo", 1.0)) / float(weapon_rule.get("tempo", 1.0))
	var changed := str(now.get("id","")) != str(weapon_rule.get("id",""))
	if changed:
		run.attack.cancel_pending()
	run.attack.mace = now.get("kind","") == "mace"
	weapon_rule = now
	_sync_gear()
	_relic_until = -1.0
	if changed and run.state == run.State.COMBAT and not now.is_empty():
		_play_gear(_equip_sting)

func arm_relic(kind: StringName) -> bool:
	var id := str(weapon_rule.get("id",""))
	if (id == "bell_metal" and kind == &"bell") or (id == "grave_trophy" and kind == &"dash"):
		_relic_until = _elapsed + 4.0
		_play_gear(_relic_sting)
		queue_redraw()
		return true
	return false

func consume_relic_bonus() -> int:
	if _elapsed >= _relic_until:
		return 0
	_relic_until = -1.0
	queue_redraw()
	return 2

func relic_ready() -> bool:
	return _elapsed < _relic_until

func _make_foley(frequency: float, duration: float, chime: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var samples := PackedByteArray()
	var count := roundi(wav.mix_rate * duration)
	samples.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 27668 if chime else 938
	for index in range(count):
		var t := float(index) / wav.mix_rate
		var body := sin(t*TAU*frequency) * exp(-t*13.0)
		var metallic := sin(t*TAU*frequency*2.81) * exp(-t*22.0)
		var scrape := rng.randf_range(-1.0,1.0) * exp(-t*36.0)
		var v := body*0.37 + metallic*0.26 + scrape*(0.11 if chime else 0.30)
		samples.encode_s16(index*2, roundi(25000.0*v*minf(1.0,t*580.0)))
	wav.data = samples
	return wav

func _play_gear(wav: AudioStreamWAV) -> void:
	if is_instance_valid(_gear_voice):
		_gear_voice.stream = wav
		_gear_voice.play()

func _inventory_changed() -> void:
	snapshot()
	# Do not record an active encounter while equipping mid-fight. Keep inventory
	# independently persisted at the last stable snapshot instead.
	if run.encounter == "":
		request_save()

func snapshot() -> void:
	run.act.items.clear()
	for entry: Dictionary in run.inventory.slots:
		var id := str(entry.get("id", ""))
		if ITEMS.known(id):
			run.act.items.append(id)
	run.act.armor = str(run.inventory.clothes.armor.get("id",""))
	run.act.cloak = str(run.inventory.clothes.cloak.get("id",""))
	run.act.chaos_points = run.inventory.chaos_points
	run.act.equipped = str(run.inventory.weapon.get("id", ""))
	if not run.act.equipped.is_empty() and not ITEMS.is_weapon(run.act.equipped):
		run.act.equipped = "greatsword"

func request_save() -> void:
	if _save_queued:
		return
	_save_queued = true
	_save_if_safe.call_deferred()

func _save_if_safe() -> void:
	_save_queued = false
	if not is_instance_valid(run) or run.encounter != "" or run.state != run.State.COMBAT:
		return
	var checkpoint := str(run.act.checkpoint)
	if checkpoint.is_empty():
		checkpoint = "start"
	snapshot()
	if (run.journey.save_at(checkpoint) if is_instance_valid(run.get("journey")) else run.act.save_at(checkpoint)) != OK:
		run.enemy_label.text = "СЕЙВ НЕ ОБНОВЛЁН"

func visible_drop_positions() -> PackedVector2Array:
	var result := PackedVector2Array()
	if not is_instance_valid(run):
		return result
	var viewport := get_viewport_rect().grow(16.0)
	for id: String in at:
		if _outstanding(id) and viewport.has_point(get_canvas_transform() * Vector2(at[id])):
			result.append(at[id])
	return result

func _outstanding(id: String) -> bool:
	if run.act.bonus_drops.has(id):
		return at.has(id) and not run.act.bonus_drops[id].taken
	if (id == "starter" and run.act.wave < 1) or (id == "starter_armor" and run.act.wave < 2):
		return false
	return at.has(id) and run.act.drops_seen.has(id) and not run.act.drops_taken.has(id)

func _can_search() -> bool:
	return is_instance_valid(run) and run.state == run.State.COMBAT and not run.inventory.is_open and not trade_open

func _reachable(id: String, limit: float) -> bool:
	if not _outstanding(id):
		return false
	var from: Vector2 = run.player.global_position
	var point: Vector2 = at[id]
	var distance := from.distance_to(point)
	if distance > limit:
		return false
	if distance < 1.0:
		return true
	var ray := PhysicsRayQueryParameters2D.create(from, point, 2)
	ray.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func nearest_drop() -> String:
	if not _can_search() or run.encounter != "":
		_nearest = ""
		return ""
	var from: Vector2 = run.player.global_position
	var sticky := _reachable(_nearest, 58.0)
	var best := from.distance_to(at[_nearest]) - 8.0 if sticky else 58.0
	var result := _nearest if sticky else ""
	for id: String in at:
		if id == result or not _reachable(id, 58.0):
			continue
		var distance := from.distance_to(at[id])
		if distance < best or (is_equal_approx(distance,best) and result.is_empty()):
			best = distance
			result = id
	_nearest = result
	return result

func _space_clear(point: Vector2) -> bool:
	var probe := PhysicsShapeQueryParameters2D.new()
	probe.shape = _clearance
	probe.transform = Transform2D(0,point)
	probe.collision_mask = 2
	return get_world_2d().direct_space_state.intersect_shape(probe,1).is_empty()

func _settle_site(id: String) -> void:
	var base: Vector2 = at[id]
	if not _space_clear(base):
		for distance in [12.0,22.0,35.0,51.0,74.0,95.0]:
			for spoke in range(12):
				var candidate := base + Vector2.from_angle(spoke*TAU/12.0)*float(distance)
				if _space_clear(candidate):
					at[id] = candidate
					if run.act.bonus_drops.has(id):
						run.act.bonus_drops[id].at = [candidate.x,candidate.y]
					return

func _alt_entries() -> Array[String]:
	var result: Array[String] = []
	if not _can_search():
		return result
	var viewport := get_viewport_rect().grow(-12.0)
	for id: String in at:
		if viewport.has_point(get_canvas_transform() * Vector2(at[id])) and _reachable(id, 150.0):
			result.append(id)
	var origin: Vector2 = run.player.global_position
	result.sort_custom(func(a: String, b: String) -> bool:
		return origin.distance_squared_to(at[a]) < origin.distance_squared_to(at[b]))
	return result

func pickup_label(id: String) -> String:
	var item := ITEMS.materialize(_item_at(id))
	if item.is_empty():
		return ""
	if item.id == ITEMS.HEALING:
		return "Выпить зелье: +%d здоровья [F]" % ITEMS.POTION_HP if run.player.health < run.player.MAX_HEALTH else "Зелье лечения • здоровье полное"
	return "Поднять: %s %s [F]" % [ITEMS.MARKS[item.rarity],item.label]

func try_pickup() -> bool:
	var id := nearest_drop()
	if id.is_empty():
		return false
	var item := _item_at(id)
	var healed := 0
	if item == ITEMS.HEALING:
		healed = mini(ITEMS.POTION_HP,run.player.MAX_HEALTH-run.player.health)
		if healed <= 0:
			run.enemy_label.text = "ЗДОРОВЬЕ УЖЕ ПОЛНО"
			return true
		run.player.heal(healed)
		run.player.get_node("Marker").show_healing()
	elif item == ITEMS.CHAOS:
		run.inventory.chaos_points = mini(9999,run.inventory.chaos_points+1)
		run.inventory._refresh("Поднято очко хаоса.")
	elif run.inventory.put_catalogue(item) < 0:
		run.enemy_label.text = "СУМКА ПОЛНА"
		return true
	if run.act.bonus_drops.has(id):
		run.act.bonus_drops[id].taken = true
		at.erase(id)
	else:
		run.act.drops_taken[id] = true
	snapshot()
	request_save()
	queue_redraw()
	item_picked.emit(id, item)
	var sound_point: Vector2 = run.player.global_position if not at.has(id) else at[id]
	get_tree().call_group("act_acoustics","loot_picked","grave_trophy" if item == "bell_metal" else item,sound_point)
	_alt_canvas.queue_redraw()
	run.enemy_label.text = "ВОССТАНОВЛЕНО %d ЗДОРОВЬЯ" % healed if healed > 0 else ("ОЧКО ХАОСА +1" if item == ITEMS.CHAOS else ("СНАРЯЖЕНИЕ В СУМКЕ" if OS.has_feature("mobile") else "В СУМКЕ • [I] ЭКИПИРОВАТЬ") if ITEMS.item_slot(item) != "" else "ПРЕДМЕТ ПОДОБРАН")
	return true

func trophy_summary() -> String:
	return "Именной трофей: %s" % ("взят" if run.act.drops_taken.has("boss") else "оставлен на холме") if run.act.boss_defeated else "Именной трофей не добыт"

func _physics_process(_delta: float) -> void:
	if not _can_search():
		return
	var origin: Vector2 = run.player.global_position
	for id: String in at:
		if _outstanding(id) and not _placed.has(id) and origin.distance_to(at[id]) < 190.0:
			_settle_site(id)
			_placed[id] = true
			if not _born.has(id):
				_born[id] = _elapsed - 1.0

func _process(delta: float) -> void:
	var relic_was_ready := relic_ready()
	_elapsed += delta
	var old := _nearest
	nearest_drop()
	var pressed := Input.is_physical_key_pressed(KEY_ALT) and _can_search()
	if pressed != _alt_held or old != _nearest or pressed:
		_alt_held = pressed
		_alt_canvas.queue_redraw()
	# Redraw only when onscreen objects have a tier pulse or are settling.
	var visible_entries := visible_drop_positions()
	if not visible_entries.is_empty() or old != _nearest or relic_ready() or relic_was_ready:
		queue_redraw()

func _draw_ground_shadow(point: Vector2) -> void:
	draw_set_transform(point,0.0,Vector2(1.0,0.37))
	draw_circle(Vector2.ZERO,22.0,Color(0.025,0.024,0.027,0.85))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if run == null:
		return
	if relic_ready() and is_instance_valid(run.player):
		var p: Vector2 = run.player.global_position + Vector2(0,13)
		var duration := clampf((_relic_until-_elapsed)/4.0,0,1)
		draw_arc(p,16,-PI/2,-PI/2+duration*TAU,25,Color("#d8c894"),1.35,true)
	var visible_screen := get_viewport_rect().grow(52.0)
	for id: String in at:
		if not _outstanding(id):
			continue
		var point: Vector2 = at[id]
		if not visible_screen.has_point(get_canvas_transform() * point):
			continue
		var item := ITEMS.materialize(_item_at(id))
		var rarity: int = item.rarity
		var ink: Color = ITEMS.COLORS[rarity]
		var art: Texture2D = POTION_TEXTURE if item.id == ITEMS.HEALING else ART.ground_texture(_item_at(id))
		var age := _elapsed - float(_born.get(id,-1.0))
		var floating := 13.0 * pow(1.0-clampf(age/0.22,0.0,1.0),2.0)
		if age >= 0.22 and _born.has(id) and not _landed.has(id) and _placed.has(id):
			_landed[id] = true
			if age < 0.48:
				_land_sound.call_deferred(_item_at(id),point)
		_draw_ground_shadow(point)
		var half := 15.0 if item.id == ITEMS.HEALING else (30.0 if item.weapon else 23.0)
		var anchor := point - Vector2(0,floating+5)
		var extent := Vector2.ONE*half*2.0
		var bounds := Rect2(anchor-extent*0.5,extent)
		var intensity := 0.84 if id == _nearest else (0.50 if rarity == 0 else (0.49+0.17*sin(_elapsed*4.0) if rarity == 1 else 0.76))
		var selected := id == _nearest
		var ground_mark := point + Vector2(0,9)
		draw_set_transform(point,0.0,Vector2(1.0,0.39))
		draw_arc(Vector2.ZERO,21.0,0.0,TAU,24,Color("#0b0908"),4.0,true)
		draw_arc(Vector2.ZERO,21.0,0.08,TAU-0.08,24,Color(ink,0.86 if selected else 0.52),2.0,true)
		draw_set_transform(Vector2.ZERO)
		if art != null:
			for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				draw_texture_rect(art,Rect2(bounds.position+offset*2.0,bounds.size),false,Color(0.040,0.029,0.023,0.99))
			draw_texture_rect(art,bounds,false)
		# Shape coding remains visible without relying on rarity color or the Alt key.
		var tier := rarity + 1
		for i in range(tier):
			var k := ground_mark + Vector2((float(i)-float(tier-1)*.5)*5.0,0)
			draw_circle(k,2.7,Color("#110e0c"),true,-1.0,true)
			draw_line(k+Vector2(-1.0,1.0),k+Vector2(1.0,-1.0),Color(ink,0.90),1.4,true)
		if selected or rarity >= 2:
			var marker := point + Vector2(0,-(49.0 if item.weapon else 39.0))
			var diamond := PackedVector2Array([marker+Vector2(0,-6),marker+Vector2(5,0),marker+Vector2(0,5),marker+Vector2(-5,0)])
			draw_colored_polygon(diamond,Color("#151010"))
			draw_polyline(PackedVector2Array([diamond[0],diamond[1],diamond[2],diamond[3],diamond[0]]),Color(ink,maxf(intensity,0.79)),1.35,true)
			draw_circle(marker,1.55,ink,true,-1.0,true)

func _land_sound(item: String, point: Vector2) -> void:
	if is_inside_tree():
		get_tree().call_group("act_acoustics","loot_landed",item,point)

func _draw_alt() -> void:
	if not _alt_held:
		return
	var occupied: Array[Rect2] = []
	for id: String in _alt_entries():
		var item := ITEMS.materialize(_item_at(id))
		var mark: String = ["I","II","III","IV","V"][item.rarity]
		var label := mark + " " + str(item.label)
		var category := ITEMS.category(_item_at(id)) + "  •  " + str(ITEMS.TIERS[item.rarity]).to_upper()
		var ink: Color = ITEMS.COLORS[item.rarity]
		var width := maxf(UI.TEXT_FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x,UI.TEXT_FONT.get_string_size(category,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)+16.0
		var point: Vector2 = at[id]
		var bounds := Rect2(point+Vector2(-width/2.0,-58),Vector2(width,38))
		for attempt in range(8):
			var overlaps := false
			for earlier in occupied:
				if earlier.intersects(bounds):
					overlaps = true
					break
			if not overlaps:
				break
			bounds.position.y -= 38.0
		occupied.append(bounds)
		_alt_canvas.draw_line(point+Vector2(0,-19),bounds.get_center()+Vector2(0,19),Color(ink,.83),1.0,true)
		_alt_canvas.draw_rect(bounds,Color("#120e10ed"))
		_alt_canvas.draw_rect(bounds,Color(ink,0.82),false,1.0)
		_alt_canvas.draw_string(UI.TEXT_FONT,bounds.position+Vector2(8,15),label,HORIZONTAL_ALIGNMENT_LEFT,-1,15,ink)
		_alt_canvas.draw_string(UI.TEXT_FONT,bounds.position+Vector2(8,31),category,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(ink,0.80))

func open_trade() -> void:
	if trade_open or run.state != run.State.COMBAT or run.encounter != "" or run._near_camp() == "":
		return
	trade_open = true
	confirm_slot = -1
	run.inventory.set_available(false)
	run.player.cancel_joystick()
	run.world.process_mode = Node.PROCESS_MODE_DISABLED
	trade_panel = ColorRect.new()
	trade_panel.color = UI.VEIL
	trade_panel.z_index = 40
	trade_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	run.get_node("HUD").add_child(trade_panel)
	trade_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	trade_panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(630,0)
	panel.add_theme_stylebox_override("panel", UI.panel_style())
	center.add_child(panel)
	trade_menu = VBoxContainer.new()
	trade_menu.add_theme_constant_override("separation", 8)
	panel.add_child(trade_menu)
	_fill_trade()

func close_trade() -> void:
	if not trade_open:
		return
	trade_open = false
	confirm_slot = -1
	trade_panel.hide()
	trade_panel.queue_free()
	if run.state == run.State.COMBAT:
		run.world.process_mode = Node.PROCESS_MODE_INHERIT
		run.inventory.set_available(true)

func _trade_button(label: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size.y = 34
	UI.button_style(button, false)
	trade_menu.add_child(button)
	button.pressed.connect(callback)
	return button

func _fill_trade(notice: String = "") -> void:
	for child in trade_menu.get_children():
		trade_menu.remove_child(child)
		child.queue_free()
	trade_menu.add_child(run._label("Меняла у костра", 26, UI.GOLD, true))
	trade_menu.add_child(run._label("Золото: %d   ·   Лом: %d" % [run.act.gold, run.act.scrap], 16, UI.PAPER))
	if notice != "":
		trade_menu.add_child(run._label(notice, 14, UI.PAPER))
	var scrap_button := _trade_button("Продать лом   +%d золота" % (run.act.scrap * 3), _trade_scrap)
	scrap_button.disabled = run.act.scrap <= 0
	for id: String in ITEMS.SHOP:
		var item := ITEMS.materialize(id)
		var price: int = ITEMS.SHOP[id]
		var caption := "%s %s  ·  %d золота" % [ITEMS.MARKS[item.rarity], item.label, price]
		var button := _trade_button(caption if not run.act.shop_sold.has(id) else caption + "  (куплено)", _buy.bind(id))
		button.disabled = run.act.shop_sold.has(id) or (id == "bell_metal" and run.act.drops_taken.has("crypt")) or run.act.gold < price
		button.tooltip_text = ITEMS.info(id, str(run.inventory.weapon.get("id", "")), run.attack)
	for i in range(run.inventory.slots.size()):
		var item: Dictionary = run.inventory.slots[i]
		var id := str(item.get("id", ""))
		# The merchant buys salvage and valuables, not the player's weapons.
		if id not in ITEMS.VALUABLES:
			continue
		var label := ("Подтвердить продажу: " if i == confirm_slot else "Продать: ") + str(item.label) + "  +%d" % item.value
		_trade_button(label, _sell_valuable.bind(i))
	_trade_button("Закрыть" if OS.has_feature("mobile") else "Закрыть [Esc]", close_trade).grab_focus()

func _trade_scrap() -> void:
	if not trade_open:
		return
	confirm_slot = -1
	var got: int = run.act.sell()
	request_save()
	_fill_trade("Получено %d золота." % got)

func _buy(id: String) -> void:
	if not trade_open or not ITEMS.SHOP.has(id) or run.act.shop_sold.has(id) or (id == "bell_metal" and run.act.drops_taken.has("crypt")):
		return
	confirm_slot = -1
	var price: int = ITEMS.SHOP[id]
	if run.act.gold < price:
		return
	if run.inventory.put_catalogue(id) < 0:
		_fill_trade("В сумке нет свободной ячейки.")
		return
	run.act.shop_sold[id] = true
	run.act.gold -= price
	snapshot()
	request_save()
	var item := ITEMS.materialize(id)
	item_picked.emit("vendor", id)
	_fill_trade("Куплено: %s." % item.label)

func _sell_valuable(index: int) -> void:
	if not trade_open or index < 0 or index >= run.inventory.slots.size():
		return
	var item: Dictionary = run.inventory.slots[index]
	var id := str(item.get("id", ""))
	if id not in ITEMS.VALUABLES:
		return
	if int(item.rarity) > 0 and confirm_slot != index:
		confirm_slot = index
		_fill_trade("Редкая реликвия. Нажми повторно, чтобы подтвердить.")
		return
	confirm_slot = -1
	if run.inventory.remove_slot(index):
		run.act.gold += int(item.value)
		snapshot()
		request_save()
		_fill_trade("Получено %d золота." % item.value)
