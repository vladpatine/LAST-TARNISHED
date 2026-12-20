extends Node2D

enum State{INTRO, COMBAT, UPGRADE, VICTORY, DEFEAT}
enum ChapelPhase{HIDDEN, SEEK, FIGHT, RETURN, HELD, TRIAL}

const CHAPEL := preload("res://scenes/run/flooded_chapel.gd")

const DUNGEON_AUDIO: = preload("res://scripts/audio/dungeon_audio.gd")
const FLOATING_JOYSTICK: = preload("res://scripts/ui/floating_joystick.gd")
const FIELD_INVENTORY: = preload("res://scripts/ui/field_inventory.gd")
const GrimUI: = preload("res://scripts/ui/grimdark_theme.gd")
const CREAM: = GrimUI.PAPER
const MUTED: = GrimUI.ASH
const GOLD: = GrimUI.GOLD

@onready var world: Node2D = $World
@onready var player: Node2D = $World / PlayerSlot / Player
@onready var attack: Node2D = $World / PlayerSlot / Player / AutoAttack
@onready var waves: Node2D = $World / Enemies

static var next_death_pose: = 0

var state: = State.INTRO
var wave_index: = 0
var health_bar: ProgressBar
var health_label: Label
var wave_label: Label
var enemy_label: Label
var overlay: Control
var menu: VBoxContainer
var inventory: Control
var fps_label: Label
var fps_tick: = 0.0
var chapel: Node2D
var chapel_phase := ChapelPhase.HIDDEN
var chapel_hint: Label
var bell_button: Button
var trial_button: Button
var bell_cooldown := 0.0
var trial_done := false


func _ready() -> void :
	var joystick: = FLOATING_JOYSTICK.new()
	joystick.name = "FloatingJoystick"
	joystick.hide()
	$HUD.add_child(joystick)
	player.joystick_changed.connect(joystick.update_stick)
	_build_hud()
	_build_chapel_hud()
	chapel = CHAPEL.new()
	chapel.name = "FloodedChapel"
	var chapel_x := 335.0
	chapel.position = Vector2(chapel_x, $Forest._trail_y(chapel_x))
	world.add_child(chapel)
	world.move_child(chapel, 0)
	chapel.hide()
	var dungeon_audio: = DUNGEON_AUDIO.new()
	dungeon_audio.name = "DungeonAudio"
	add_child(dungeon_audio)
	dungeon_audio.bind_combat(attack, player)
	inventory = FIELD_INVENTORY.new()
	inventory.name = "FieldInventory"
	$HUD.add_child(inventory)
	inventory.weapon_changed.connect(player.set_weapon_equipped)
	inventory.open_changed.connect(_on_inventory_open_changed)
	player.set_weapon_equipped(inventory.has_weapon())
	player.health_changed.connect(_on_health_changed)
	waves.remaining_changed.connect(_on_remaining_changed)
	waves.wave_cleared.connect(_on_wave_cleared)
	_on_health_changed(player.health)
	_show_menu(
		"УРОВЕНЬ 01  /  ЛЕС", 
		"Лесная тропа", 
		"Коснись поля и потяни джойстик. Отбей три волны.\nВраги идут из-за края экрана. Удар срабатывает автоматически."
	)
	_add_button("Начать забег", _start_wave)


func _process(delta: float) -> void :
	if state == State.COMBAT and not inventory.is_open and chapel_phase != ChapelPhase.HIDDEN:
		_tick_chapel(delta)
	else:
		bell_button.hide()
		trial_button.hide()
	fps_tick += delta
	if fps_tick >= 0.7:
		fps_tick = 0.0
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func _start_wave() -> void :
	state = State.COMBAT
	overlay.hide()
	player.cancel_joystick()
	world.process_mode = Node.PROCESS_MODE_INHERIT
	inventory.set_available(true)
	wave_label.text = "ВОЛНА  %d / %d" % [wave_index + 1, waves.WAVES.size()]
	waves.start_wave(wave_index)


func _on_inventory_open_changed(is_open: bool) -> void :
	player.cancel_joystick()
	world.process_mode = Node.PROCESS_MODE_DISABLED if is_open or state != State.COMBAT else Node.PROCESS_MODE_INHERIT


func _on_health_changed(current: int) -> void :
	health_bar.value = current
	health_label.text = "ЗДОРОВЬЕ   %d / %d" % [current, player.MAX_HEALTH]
	if current == 0 and state == State.COMBAT:
		state = State.DEFEAT
		player.cancel_joystick()
		inventory.set_available(false)
		world.process_mode = Node.PROCESS_MODE_DISABLED
		var style: = next_death_pose
		next_death_pose = (next_death_pose + 1) % 4
		await player.get_node("Marker").play_death(style)
		_show_menu("ЗАБЕГ ЗАВЕРШЁН", "Поражение", "Ты дошёл до волны %d из %d." % [wave_index + 1, waves.WAVES.size()])
		_add_button("Попробовать снова", _restart)


func _on_remaining_changed(remaining: int) -> void :
	enemy_label.text = "ОСТАЛОСЬ  %02d" % remaining


func _on_wave_cleared() -> void :
	if state != State.COMBAT:
		return
	if chapel_phase == ChapelPhase.FIGHT:
		chapel_phase = ChapelPhase.RETURN
		return
	if chapel_phase == ChapelPhase.TRIAL:
		chapel_phase = ChapelPhase.HELD
		wave_label.text = "ЧАСОВНЯ ВЗЯТА"
		enemy_label.text = "ИСПЫТАНИЕ ПРОЙДЕНО"
		return
	if wave_index + 1 == waves.WAVES.size():
		_reveal_chapel()
		return

	state = State.UPGRADE
	_show_menu("ВОЛНА %d ОТБИТА" % (wave_index + 1), "Выбери усиление", "Усиление действует до конца забега.")
	_add_button("Сильный удар   ·   +1 к урону", _choose_upgrade.bind("damage"))
	_add_button("Широкий замах   ·   +24 к радиусу", _choose_upgrade.bind("range"))
	_add_button("Передышка   ·   +40 здоровья, удар быстрее на 15%", _choose_upgrade.bind("recovery"))


func _reveal_chapel() -> void:
	chapel_phase = ChapelPhase.SEEK
	chapel.show()
	chapel_hint.show()
	wave_label.text = "ФОРПОСТ"
	enemy_label.text = "ТРОПА СВОБОДНА"

func _tick_chapel(delta: float) -> void:
	bell_cooldown = maxf(0.0, bell_cooldown - delta)
	chapel_hint.show()
	var offset: Vector2 = chapel.global_position - player.global_position
	var near := offset.length() <= 91.0
	match chapel_phase:
		ChapelPhase.SEEK:
			chapel_hint.text = "Затопленная часовня    %s   %d м" % [_bearing(offset), ceili(offset.length() / 8.0)]
			if near:
				chapel_phase = ChapelPhase.FIGHT
				wave_label.text = "ОБОРОНА"
				waves.start_chapel_wave(false)
		ChapelPhase.FIGHT:
			chapel_hint.text = "Отбей дозор часовни"
		ChapelPhase.RETURN:
			chapel_hint.text = "Вернись к колоколу    %s   %d м" % [_bearing(offset), ceili(offset.length() / 8.0)]
			if near:
				chapel_phase = ChapelPhase.HELD
				chapel.held = true
				chapel.queue_redraw()
				player.heal(player.MAX_HEALTH)
				wave_label.text = "ЧАСОВНЯ ВЗЯТА"
				enemy_label.text = "ФОРПОСТ УДЕРЖАН"
				chapel.ring(chapel.global_position)
		ChapelPhase.HELD:
			chapel_hint.text = "Испытание пройдено  ·  Часовня удержана" if trial_done else "Погребальный звон открыт  ·  Испытай его на новой волне"
		ChapelPhase.TRIAL:
			chapel_hint.text = "Испытание звона  ·  подпусти скелетов ближе"
	if chapel_phase in [ChapelPhase.HELD, ChapelPhase.TRIAL]:
		bell_button.show()
		bell_button.disabled = bell_cooldown > 0.0
		bell_button.text = "Звон   %d с" % ceili(bell_cooldown) if bell_cooldown > 0.0 else "Погребальный звон [Q]"
	else:
		bell_button.hide()
	trial_button.visible = chapel_phase == ChapelPhase.HELD and near and not trial_done

func _bearing(offset: Vector2) -> String:
	if offset.length() <= 91.0:
		return "•"
	var compass := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
	return compass[posmod(roundi(offset.angle() / (PI / 4.0)), 8)]

func _start_bell_trial() -> void:
	if state != State.COMBAT or inventory.is_open or trial_done or chapel_phase != ChapelPhase.HELD:
		return
	if player.global_position.distance_to(chapel.global_position) > 91.0:
		return
	chapel_phase = ChapelPhase.TRIAL
	trial_button.hide()
	wave_label.text = "ИСПЫТАНИЕ ЗВОНА"
	waves.start_chapel_wave(true)

func _cast_bell() -> void:
	if state != State.COMBAT or inventory.is_open or bell_cooldown > 0.0:
		return
	if chapel_phase not in [ChapelPhase.HELD, ChapelPhase.TRIAL]:
		return
	bell_cooldown = 8.0
	chapel.ring(player.global_position)
	for enemy in get_tree().get_nodes_in_group("attack_targets"):
		if not enemy.is_queued_for_deletion() and player.global_position.distance_squared_to(enemy.global_position) <= 155.0 * 155.0:
			enemy.take_hit(3)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_Q and event.pressed and not event.echo:
		_cast_bell()

func _build_chapel_hud() -> void:
	chapel_hint = _label("", 17, GOLD)
	chapel_hint.position = Vector2(0, 77)
	chapel_hint.size.x = 960
	chapel_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapel_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUD.add_child(chapel_hint)
	chapel_hint.hide()
	bell_button = Button.new()
	bell_button.position = Vector2(26, 458)
	bell_button.custom_minimum_size = Vector2(231, 42)
	bell_button.focus_mode = Control.FOCUS_NONE
	GrimUI.button_style(bell_button, true)
	$HUD.add_child(bell_button)
	bell_button.pressed.connect(_cast_bell)
	bell_button.hide()
	trial_button = Button.new()
	trial_button.text = "Испытать звон"
	trial_button.position = Vector2(268, 458)
	trial_button.custom_minimum_size = Vector2(164, 42)
	trial_button.focus_mode = Control.FOCUS_NONE
	GrimUI.button_style(trial_button, false)
	$HUD.add_child(trial_button)
	trial_button.pressed.connect(_start_bell_trial)
	trial_button.hide()


func _choose_upgrade(upgrade: String) -> void :
	if state != State.UPGRADE:
		return
	match upgrade:
		"damage":
			attack.damage += 1
		"range":
			attack.attack_range += 24.0
		"recovery":
			player.heal(40)
			attack.attack_interval *= 0.85
	wave_index += 1
	_start_wave()


func _restart() -> void :
	get_tree().reload_current_scene()


func _build_hud() -> void :
	var hud: CanvasLayer = $HUD
	var header: = Panel.new()
	header.position = Vector2(24, 15)
	header.size = Vector2(912, 58)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_stylebox_override("panel", GrimUI.panel_style())
	hud.add_child(header)

	health_label = _label("ЗДОРОВЬЕ", 14, CREAM)
	health_label.position = Vector2(20, 10)
	header.add_child(health_label)
	health_bar = ProgressBar.new()
	health_bar.position = Vector2(20, 35)
	health_bar.size = Vector2(194, 9)
	health_bar.show_percentage = false
	health_bar.max_value = player.MAX_HEALTH
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GrimUI.bar_style(health_bar)
	header.add_child(health_bar)

	wave_label = _label("ВОЛНА  — / 3", 25, GOLD, true)
	wave_label.position = Vector2(320, 0)
	wave_label.size = Vector2(272, 58)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(wave_label)
	enemy_label = _label("ОСТАЛОСЬ  —", 16, CREAM)
	enemy_label.position = Vector2(677, 0)
	enemy_label.size = Vector2(214, 58)
	enemy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	enemy_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(enemy_label)

	var hint: = _label("Коснись поля, потяни и удерживай   ·   Удар автоматический", 14, MUTED)
	hint.position = Vector2(0, 514)
	hint.size.x = 960
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(hint)

	fps_label = _label("— FPS", 14, GOLD)
	fps_label.position = Vector2(835, 513)
	fps_label.size = Vector2(101, 22)
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(fps_label)

	overlay = ColorRect.new()
	overlay.color = GrimUI.VEIL
	hud.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: = CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: = PanelContainer.new()
	var panel_style: = GrimUI.panel_style()
	panel_style.content_margin_top = 22
	panel_style.content_margin_bottom = 22
	panel_style.content_margin_left = 28
	panel_style.content_margin_right = 28
	panel.add_theme_stylebox_override("panel", panel_style)
	panel.custom_minimum_size.x = 544
	center.add_child(panel)
	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 11)
	panel.add_child(menu)


func _show_menu(context: String, title: String, details: String) -> void :
	if is_instance_valid(inventory):
		inventory.set_available(false)
	player.cancel_joystick()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	for child in menu.get_children():
		menu.remove_child(child)
		child.queue_free()
	menu.add_child(_label(context, 14, GOLD))
	menu.add_child(_label(title, 42, CREAM, true))
	menu.add_child(GrimUI.rule())
	menu.add_child(_label(details, 17, MUTED))
	overlay.show()


func _add_button(caption: String, action: Callable) -> void :
	var button: = Button.new()
	button.text = caption
	button.custom_minimum_size.y = 45
	GrimUI.button_style(button, menu.get_child_count() == 4)
	menu.add_child(button)
	button.pressed.connect(action)


func _label(content: String, font_size: int, color: Color, display: bool = false) -> Label:
	var label: = Label.new()
	label.text = content
	return GrimUI.label_style(label, font_size, color, display)

