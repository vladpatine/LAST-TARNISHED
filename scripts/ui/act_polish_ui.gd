extends Node
const MEDALLION := preload("res://scripts/ui/hud_medallion029.gd")
## Presentation layer for Act I; progression remains owned by ActDirector.
const SKIN := preload("res://scripts/ui/grimdark_theme.gd")
const VIDEO_FILE := "user://act1_display_023.cfg"

var run: Node2D
var hint_panel: PanelContainer
var hint_label: Label
var xp_bar: ProgressBar
var xp_label: Label
var overview: CanvasLayer
var settings: ColorRect
var settings_button: Button
var fullscreen: CheckButton
var reduce_flashes: CheckButton
var low_power: CheckButton
var settings_stack: VBoxContainer
var audio_column: VBoxContainer
var saved_window := Vector2i(960, 540)
var previous_world_mode := Node.PROCESS_MODE_INHERIT
var previous_run_process := true
var previous_inventory_available := false
var moved := false
var swung := false
var cast := false
var initial_place := Vector2.ZERO
var taught: Dictionary = {}
var transient_hint := ""
var hint_until := 0
var format_key := ""
var refresh_delay := 0.0


func bind(director: Node2D) -> void:
	run = director
	initial_place = run.player.global_position
	run.attack.swung.connect(_on_first_swing)
	run.menu.child_entered_tree.connect(_on_menu_child)
	var intro_details: Label = run.menu.get_child(3)
	intro_details.text = "У леса своя память. Держись дороги до первой развилки."
	for child in run.menu.get_children():
		_style_menu_child(child)
	for child in run.get_node("HUD").get_children():
		if child is Label and child.position.y == 514.0:
			child.hide() # Legacy all-controls-at-once strip.
	_build_hud()
	_build_settings()
	_load_display()
	_call_deferred_focus()
	if get_tree().has_meta("act023_resume"):
		get_tree().remove_meta("act023_resume")
		run._resume_act.call_deferred()


func _thin_box(ink: Color, outline: Color) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = ink
	result.border_color = outline
	result.set_border_width_all(1)
	result.content_margin_top = 0.0
	result.content_margin_bottom = 0.0
	return result


func _build_hud() -> void:
	var header: Panel = run.health_label.get_parent()
	header.size.y = 77
	var glass := _thin_box(Color(0.035,0.028,0.023,0.32),Color(0.65,0.52,0.41,0.21))
	header.add_theme_stylebox_override("panel",glass)
	run.health_label.position.y = 9
	run.health_bar.position.y = 29
	run.health_bar.size.y = 8
	run.wave_label.position = Vector2(234, 1)
	run.wave_label.size = Vector2(425, 77)
	run.wave_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	run.enemy_label.position = Vector2(665, 0)
	run.enemy_label.size = Vector2(225, 77)
	run.enemy_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	run.objective.position.y = 98
	run.objective.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	run.action_panel.position = Vector2(588, 298)
	run.action_panel.add_theme_constant_override("separation", 4)

	xp_label = SKIN.label_style(Label.new(), 12, SKIN.PAPER)
	xp_label.position = Vector2(20, 41)
	header.add_child(xp_label)
	xp_bar = ProgressBar.new()
	xp_bar.position = Vector2(20, 64)
	xp_bar.size = Vector2(194, 6)
	xp_bar.show_percentage = false
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_bar.add_theme_stylebox_override("background", _thin_box(Color("#221d1c"),SKIN.BORDER))
	xp_bar.add_theme_stylebox_override("fill", _thin_box(Color("#ba925c"),Color("#efd2a0")))
	header.add_child(xp_bar)
	xp_bar.set_deferred("size", Vector2(194,6))

	hint_panel = PanelContainer.new()
	var plate: StyleBoxFlat = SKIN.box(Color("#140f0eea"), SKIN.BORDER, 1)
	plate.content_margin_top = 5
	plate.content_margin_bottom = 5
	plate.content_margin_left = 15
	plate.content_margin_right = 15
	hint_panel.add_theme_stylebox_override("panel", plate)
	hint_panel.position = Vector2(244, 504)
	hint_panel.custom_minimum_size.x = 475
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.hide()
	run.get_node("HUD").add_child(hint_panel)
	hint_label = SKIN.label_style(Label.new(), 13, SKIN.PAPER)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint_panel.add_child(hint_label)


func _process(delta: float) -> void:
	refresh_delay -= delta
	if refresh_delay > 0.0:
		return
	refresh_delay = 0.075
	if not is_instance_valid(run) or not is_instance_valid(hint_panel):
		return
	var in_combat: bool = run.state == run.State.COMBAT and not run.inventory.is_open and not settings.visible
	settings_button.visible = not run.inventory.is_open and not settings.visible and not run.loot.trade_open and not run.journey.atlas.window.visible
	xp_label.visible = in_combat
	xp_bar.visible = in_combat
	if in_combat:
		if run.has_method("ui_xp"):
			var info: Vector2i = run.ui_xp()
			xp_bar.max_value = maxi(1, info.y)
			xp_bar.value = info.x
			xp_label.text = "ОПЫТ   %d / %d" % [info.x, info.y]
		else:
			var wave_idx: int = int(run.act.wave)
			if wave_idx < 3:
				var total: int = run.waves.WAVES[wave_idx].size()
				var defeated: int = maxi(0, total - int(run.waves.remaining)) if run.encounter == "forest" else 0
				xp_bar.max_value = total
				xp_bar.value = defeated
				xp_label.text = "ОПЫТ   %d / %d" % [defeated, total]
			else:
				xp_bar.max_value = 1
				xp_bar.value = 1
				xp_label.text = "ОПЫТ   ·   ДОЗОРЫ ПРОЙДЕНЫ"
	_update_hint(in_combat)
	if run.overlay.visible:
		_refresh_end_cards()


func _update_hint(enabled: bool) -> void:
	var caption := ""
	if enabled:
		if Time.get_ticks_msec() < hint_until:
			caption = transient_hint
		elif run.guide:
			if not moved and not run.act.chapel:
				moved = run.player.global_position.distance_to(initial_place) >= 40.0
				if not moved:
					caption = "Коснись поля и потяни для движения" if OS.has_feature("mobile") else "WASD · движение   Shift · шаг   /   мышь · потянуть"
			if caption.is_empty() and not swung and run.encounter == "forest":
				caption = "Подойди ближе: оружие атакует само."
			if caption.is_empty() and run.act.chapel and not cast and not taught.has("bell"):
				teach(&"bell", "Коснись колокола справа: звон ослабляет врагов, удар добивает." if OS.has_feature("mobile") else "Q · Звон ослабляет врагов. Следующий удар по отмеченному врагу сильнее.")
				caption = transient_hint
	if hint_label.text != caption:
		hint_label.text = caption
	hint_panel.visible = not caption.is_empty()


func teach(id: StringName, caption: String, duration: float = 4.5) -> void:
	if not run.guide or taught.has(id):
		return
	taught[id] = true
	transient_hint = caption
	hint_until = Time.get_ticks_msec() + roundi(duration * 1000.0)


func notify_loot() -> void:
	teach(&"bag", "Открой сумку справа и коснись вещи, чтобы надеть." if OS.has_feature("mobile") else "I · сравнить в сумке   /   удерживай Alt · названия добычи")


func notify_skill(caption: String = "") -> void:
	cast = true
	if not caption.is_empty():
		transient_hint = caption
		hint_until = Time.get_ticks_msec() + 1300


func _on_first_swing(_direction: Vector2) -> void:
	swung = true


func _on_menu_child(child: Node) -> void:
	_style_menu_child.call_deferred(child)


func _style_menu_child(child: Node) -> void:
	if not is_instance_valid(child) or child.get_parent() != run.menu:
		return
	if child is Label:
		var index: int = child.get_index()
		if index in [1, 3]:
			child.custom_minimum_size.x = 520
			child.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if index == 1:
			child.add_theme_font_size_override("font_size", 36)
	if child is Button and child.get_index() == 4:
		_call_deferred_focus()


func _call_deferred_focus() -> void:
	_focus_primary.call_deferred()


func _focus_primary() -> void:
	if run.overlay.visible and run.menu.get_child_count() > 4:
		var main: Control = run.menu.get_child(4)
		if main.visible:
			main.grab_focus()


func _refresh_end_cards() -> void:
	if run.menu.get_child_count() < 4:
		return
	var details: Node = run.menu.get_child(3)
	if not details is Label:
		return
	var rev: String = str(details.get_instance_id())
	if format_key == rev:
		return
	if run.state != run.State.DEFEAT and run.state != run.State.VICTORY:
		return
	format_key = rev
	if run.state == run.State.DEFEAT:
		var cause: String = str(run.player.get_meta("last_damage_source", "Не удалось определить"))
		var place := _checkpoint_title(str(run.act.checkpoint))
		details.text = "Причина: %s.\nТочка возврата: %s." % [cause, place]
		if not str(run.act.checkpoint).is_empty() and run.menu.get_child_count() >= 5:
			var retry: Button = run.menu.get_child(4)
			retry.text = "Вернуться к костру"
			if not retry.pressed.is_connected(_retry_checkpoint):
				if retry.pressed.is_connected(run._restart):
					retry.pressed.disconnect(run._restart)
				retry.pressed.connect(_retry_checkpoint)
	else:
		var trophies := ""
		var loot: Variant
		for property in run.get_property_list():
			if property.name == "loot":
				loot = run.get("loot")
				break
		if loot != null and loot.has_method("trophy_summary"):
			trophies = str(loot.trophy_summary())
		var camps: PackedStringArray = []
		if run.act.chapel:
			camps.append("Затопленная часовня")
		if run.act.watch:
			camps.append("Старая сторожка")
		details.text = "Впервые за долгие годы колокол зовёт живых.\nУдержано: %s.\nЗолото: %d.\nТрофеи: %s." % [
			", ".join(camps) if not camps.is_empty() else "нет",
			run.act.gold,
			trophies if not trophies.is_empty() else "нет"
		]


func _retry_checkpoint() -> void:
	get_tree().set_meta("act023_resume", true)
	if get_tree().reload_current_scene() != OK:
		get_tree().remove_meta("act023_resume")


func _checkpoint_title(id: String) -> String:
	match id:
		"chapel": return "затопленная часовня"
		"watch": return "старая сторожка"
		_: return "Дозорный огонь" if id == "approach" else ("Открытый порог" if id == "exit" else "начало леса")


func _build_settings() -> void:
	overview = CanvasLayer.new()
	overview.layer = 10
	add_child(overview)
	settings_button = MEDALLION.new()
	settings_button.configure(&"settings","Настройки [F10]")
	settings_button.position = MEDALLION.SETTINGS_AT
	settings_button.pressed.connect(_open_settings)
	overview.add_child(settings_button)
	settings = ColorRect.new()
	settings.color = SKIN.VEIL
	settings.hide()
	overview.add_child(settings)
	settings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	settings.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 460
	panel.add_theme_stylebox_override("panel", SKIN.panel_style())
	center.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 9)
	settings_stack = stack
	panel.add_child(stack)
	stack.add_child(SKIN.label_style(_text_label("Настройки"), 30, SKIN.GOLD, true))
	stack.add_child(SKIN.rule())
	fullscreen = _option("Полный экран  [F11]", _set_fullscreen)
	fullscreen.visible = not OS.has_feature("mobile")
	stack.add_child(fullscreen)
	low_power = _option("Экономия энергии · 30 FPS", _limit_frames)
	stack.add_child(low_power)
	reduce_flashes = _option("Уменьшить вспышки и тряску", _set_reduced_fx)
	stack.add_child(reduce_flashes)
	audio_column = VBoxContainer.new()
	stack.add_child(audio_column)
	var audio: Node = run.get_node("DungeonAudio")
	if audio.has_method("make_settings"):
		audio_column.add_child(audio.make_settings())
	var close := Button.new()
	close.text = "Вернуться" if OS.has_feature("mobile") else "Вернуться  [Esc]"
	close.custom_minimum_size.y = 42
	SKIN.button_style(close, true)
	close.pressed.connect(_close_settings)
	stack.add_child(close)


func _text_label(value: String) -> Label:
	var label := Label.new()
	label.text = value
	return label


func _option(value: String, update: Callable) -> CheckButton:
	var button := CheckButton.new()
	button.text = value
	button.custom_minimum_size.y = 35
	SKIN.button_style(button)
	button.toggled.connect(update)
	return button


func _open_settings() -> void:
	if settings.visible:
		return
	previous_world_mode = run.world.process_mode
	previous_run_process = run.is_processing()
	previous_inventory_available = run.inventory.available
	run.player.cancel_joystick()
	run.inventory.set_available(false)
	run.world.process_mode = Node.PROCESS_MODE_DISABLED
	run.set_process(false)
	run.touch_buttons.clear()
	run.pending_skill = 0
	run._cancel_spell_pointer()
	run.spell_dial.hide()
	settings.show()
	low_power.grab_focus()


func _close_settings() -> void:
	if not settings.visible:
		return
	settings.hide()
	run.inventory.set_available(previous_inventory_available)
	run.world.process_mode = previous_world_mode if previous_world_mode != Node.PROCESS_MODE_DISABLED or run.state != run.State.COMBAT else Node.PROCESS_MODE_INHERIT
	run.set_process(previous_run_process)
	_call_deferred_focus()


func _input(event: InputEvent) -> void:
	if not is_instance_valid(settings) or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F11:
		fullscreen.button_pressed = not fullscreen.button_pressed
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_F10 and (settings.visible or settings_button.visible):
		if settings.visible: _close_settings()
		elif not run.journey.atlas.window.visible and not run.loot.trade_open: _open_settings()
		get_viewport().set_input_as_handled()
	elif settings.visible:
		if event.keycode == KEY_ESCAPE:
			_close_settings()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode in [KEY_E, KEY_F, KEY_I, KEY_Q]:
			get_viewport().set_input_as_handled()


func _set_fullscreen(enabled: bool) -> void:
	if DisplayServer.get_name() != "headless":
		if enabled:
			saved_window = DisplayServer.window_get_size()
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(saved_window)
	_save_display()


func _set_reduced_fx(enabled: bool) -> void:
	run.player.set_meta("reduce_flashes", enabled)
	run.set_meta("reduce_flashes", enabled)
	_save_display()


func _limit_frames(enabled: bool) -> void:
	Engine.max_fps = 30 if enabled else (60 if OS.has_feature("mobile") else 0)
	_save_display()

func _load_display() -> void:
	var mobile := preload("res://scripts/mobile0311.gd").enabled()
	if mobile:
		low_power.set_pressed_no_signal(true)
		Engine.max_fps = 30
	var config := ConfigFile.new()
	if config.load(VIDEO_FILE) != OK:
		return
	low_power.set_pressed_no_signal(bool(config.get_value("video","low_power_0311",mobile)))
	if low_power.button_pressed: Engine.max_fps = 30
	elif mobile: Engine.max_fps = 60
	reduce_flashes.set_pressed_no_signal(bool(config.get_value("video", "reduce_fx", false)))
	run.player.set_meta("reduce_flashes", reduce_flashes.button_pressed)
	run.set_meta("reduce_flashes", reduce_flashes.button_pressed)
	fullscreen.set_pressed_no_signal(bool(config.get_value("video", "fullscreen", false)))
	if fullscreen.button_pressed:
		_set_fullscreen(true)


func _save_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var config := ConfigFile.new()
	config.set_value("video", "fullscreen", fullscreen.button_pressed)
	config.set_value("video", "reduce_fx", reduce_flashes.button_pressed)
	config.set_value("video","low_power_0311",low_power.button_pressed)
	config.save(VIDEO_FILE)
