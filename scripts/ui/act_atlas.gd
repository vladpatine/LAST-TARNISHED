extends CanvasLayer

const MEDALLION := preload("res://scripts/ui/hud_medallion029.gd")
const SKIN := preload("res://scripts/ui/grimdark_theme.gd")
const J := preload("res://scenes/run/journey025.gd")
var run: Node2D
var sites: Dictionary = {}
var paths: Dictionary = {}
var safe := ""
var window: ColorRect
var plane: Control
var notes: Label
var launcher: Button
var close: Button
var old_mode := Node.PROCESS_MODE_INHERIT
var old_process := true
var plot_min := Vector2(-240, -540)
var plot_max := Vector2(7890, 540)

func bind(director: Node2D) -> void:
	run = director
	name = "ActAtlas"
	layer = 11
	launcher = MEDALLION.new()
	launcher.configure(&"atlas","Карта [M]")
	launcher.position = MEDALLION.ATLAS_AT
	launcher.pressed.connect(_toggle)
	add_child(launcher)
	window = ColorRect.new()
	window.color = SKIN.VEIL
	window.hide()
	add_child(window)
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	window.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 840
	panel.add_theme_stylebox_override("panel", SKIN.panel_style())
	center.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	var heading := SKIN.label_style(Label.new(), 29, SKIN.GOLD, true)
	heading.text = "Лес под Мороком"
	stack.add_child(heading)
	plane = Control.new()
	plane.custom_minimum_size = Vector2(790, 242)
	plane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plane.draw.connect(_draw_atlas)
	stack.add_child(plane)
	notes = SKIN.label_style(Label.new(), 15, SKIN.PAPER)
	notes.custom_minimum_size.x = 790
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(notes)
	close = Button.new()
	close.text = "Закрыть карту" if OS.has_feature("mobile") else "Закрыть карту [M / Esc]"
	close.custom_minimum_size.y = 39
	SKIN.button_style(close, true)
	close.pressed.connect(_toggle)
	stack.add_child(close)

func configure_journey(minimum: Vector2, maximum: Vector2) -> void:
	if maximum.x > minimum.x and maximum.y > minimum.y:
		plot_min = minimum
		plot_max = maximum

func reveal(id: StringName, title: String, world_position: Vector2) -> void:
	if id.is_empty() or title.is_empty() or not world_position.is_finite() or sites.size() >= 24 and not sites.has(String(id)):
		return
	sites[String(id)] = [title.left(80), world_position]
	_refresh()

func open_shortcut(id: StringName, title: String, world_path: PackedVector2Array) -> void:
	if id.is_empty() or title.is_empty() or world_path.size() < 2 or world_path.size() > 32:
		return
	for point in world_path:
		if not point.is_finite():
			return
	if paths.size() < 12 or paths.has(String(id)):
		paths[String(id)] = [title.left(80), world_path.duplicate()]
		_refresh()

func set_safe(id: StringName, title: String, world_position: Vector2) -> void:
	reveal(id, title, world_position)
	if sites.has(String(id)):
		safe = String(id)
		_refresh()

func export_atlas() -> Dictionary:
	var found := {}
	var opened := {}
	for id in sites:
		var p: Vector2 = sites[id][1]
		found[id] = [sites[id][0], [p.x, p.y]]
	for id in paths:
		var points := []
		for p: Vector2 in paths[id][1]:
			points.append([p.x, p.y])
		opened[id] = [paths[id][0], points]
	return {"sites": found, "shortcuts": opened, "safe": safe}

func import_atlas(data: Dictionary) -> void:
	sites.clear()
	paths.clear()
	safe = ""
	var found: Variant = data.get("sites", {})
	var opened: Variant = data.get("shortcuts", {})
	if found is Dictionary:
		for id: Variant in found:
			var entry: Variant = found[id]
			if id is String and entry is Array and entry.size() == 2 and entry[0] is String and _pair(entry[1]):
				reveal(StringName(id), entry[0], Vector2(entry[1][0], entry[1][1]))
	if opened is Dictionary:
		for id: Variant in opened:
			var entry: Variant = opened[id]
			if not (id is String and entry is Array and entry.size() == 2 and entry[0] is String and entry[1] is Array and entry[1].size() <= 32):
				continue
			var points := PackedVector2Array()
			for p: Variant in entry[1]:
				if _pair(p):
					points.append(Vector2(p[0], p[1]))
			if points.size() == entry[1].size():
				open_shortcut(StringName(id), entry[0], points)
	if data.get("safe") is String and sites.has(data.safe):
		safe = data.safe
	_refresh()

func _pair(p: Variant) -> bool:
	return p is Array and p.size() == 2 and (p[0] is float or p[0] is int) and (p[1] is float or p[1] is int) and is_finite(float(p[0])) and is_finite(float(p[1]))

func _settings_open() -> bool:
	var ui := run.get_node_or_null("ActPolishUI")
	return ui != null and is_instance_valid(ui.settings) and ui.settings.visible

func _process(_delta: float) -> void:
	if not is_instance_valid(window):
		return
	launcher.visible = run.state == run.State.COMBAT and not run.inventory.is_open and not _settings_open() and not window.visible and not run.loot.trade_open

func _input(event: InputEvent) -> void:
	if not is_instance_valid(window) or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_M or (event.keycode == KEY_ESCAPE and window.visible):
		if window.visible or launcher.visible:
			_toggle()
			get_viewport().set_input_as_handled()
	elif window.visible and event.physical_keycode in [KEY_I,KEY_F,KEY_E,KEY_Q]:
		get_viewport().set_input_as_handled()

func _toggle() -> void:
	if window.visible:
		window.hide()
		run.world.process_mode = old_mode
		run.set_process(old_process)
	elif launcher.visible:
		old_process = run.is_processing()
		old_mode = run.world.process_mode
		run.player.cancel_joystick()
		run.set_process(false)
		run.world.process_mode = Node.PROCESS_MODE_DISABLED
		window.show()
		close.grab_focus()
		_refresh()

func _refresh() -> void:
	if not is_instance_valid(notes):
		return
	var words := PackedStringArray()
	for id in sites:
		words.append("%02d  %s" % [words.size()+1, sites[id][0]])
	var shortcuts := PackedStringArray()
	for id in paths:
		shortcuts.append(paths[id][0])
	var task: String = run.objective.text.strip_edges() if is_instance_valid(run.objective) else ""
	notes.text = "◆ Ты здесь  ·  ◉ Последний костёр: %s" % [sites[safe][0] if sites.has(safe) else "не отмечен"]
	if not task.is_empty():
		notes.text += "\nСейчас: "+task
	if not shortcuts.is_empty():
		notes.text += "\nОткрытые проходы: "+", ".join(shortcuts)
	plane.queue_redraw()

func _scale(world_position: Vector2) -> Vector2:
	var f := (world_position - plot_min) / (plot_max - plot_min)
	return Vector2(21, 21) + f.clamp(Vector2.ZERO,Vector2.ONE) * (plane.size - Vector2(42,42))

func _draw_atlas() -> void:
	var rect := Rect2(Vector2.ZERO,plane.size)
	plane.draw_rect(rect,Color("#181817"))
	plane.draw_rect(rect.grow(-1),Color("#725d49"),false)
	var here: Vector2 = run.player.global_position
	var known := maxf(480.0,here.x+270.0)
	for id in sites:
		known = maxf(known,float(sites[id][1].x)+145.0)
	var horizon := _scale(Vector2(known,0)).x
	var rough := RandomNumberGenerator.new()
	rough.seed = 2707
	for i in range(420):
		var p := Vector2(rough.randf_range(2.0,plane.size.x-2.0),rough.randf_range(2.0,plane.size.y-2.0))
		var q := p+Vector2(rough.randf_range(1.0,6.0),rough.randf_range(-2.0,2.0))
		var opacity := rough.randf_range(.04,.12)
		if p.x < horizon:
			plane.draw_line(p,q,Color(.57,.47,.33,opacity))
	var road := PackedVector2Array()
	for x in range(0,mini(ceili(known),ceili(J.EXIT_X))+1,32):
		road.append(_scale(Vector2(float(x),J.trail(x))))
	if road.size()>1:
		plane.draw_polyline(road,Color("#382c24"),7.5,true)
		plane.draw_polyline(road,Color("#ac8e64"),2.6,true)
	var river: float = J.BEATS[1]-30.0
	if known >= river:
		var bend := PackedVector2Array()
		for y in range(-510,521,30):
			bend.append(_scale(Vector2(river+sin(float(y)*.012)*60.0+sin(float(y)*.021)*18.0,float(y))))
		plane.draw_polyline(bend,Color("#314b4b"),4.0,true)
		var crossing := _scale(Vector2(river,J.trail(river)))
		plane.draw_line(crossing-Vector2(6,0),crossing+Vector2(6,0),Color("#f0c486"),3.0,true)
	for id in paths:
		var scaled := PackedVector2Array()
		for p: Vector2 in paths[id][1]:
			scaled.append(_scale(p))
		plane.draw_polyline(scaled,Color("#87958b"),2.3,true)
	var chips := {
		"start":"Вход","junction":"Развилка","bridge":"Мост","chapel":"Храм",
		"watch":"Форпост","ash":"Тракт","chain":"Цепь","pyre":"Огонь","ridge":"Гребень",
		"approach":"Дозор","boss":"Курган","exit":"Выход","den":"Логово","elite":"Склеп"}
	var used: Array[Rect2] = []
	for id in sites:
		var spot := _scale(sites[id][1])
		var ink: Color = SKIN.GOLD if id == safe else Color("#d6c3a1")
		plane.draw_circle(spot,5.8,Color("#242526"))
		plane.draw_arc(spot,5.3,0,TAU,20,ink,1.4,true)
		if id == safe:
			plane.draw_circle(spot,2.4,SKIN.GOLD)
		if not chips.has(id):
			continue
		var label := String(chips[id])
		var width := SKIN.TEXT_FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
		var base := Vector2(clampf(spot.x-width*.5,8.0,plane.size.x-width-8.0),spot.y+19.0)
		for y: float in [base.y,spot.y-12.0,base.y+14.0]:
			base.y = clampf(y,32.0,plane.size.y-14.0)
			var box := Rect2(base-Vector2(3,12),Vector2(width+6,15))
			var clear := true
			for prior in used:
				if box.intersects(prior):
					clear = false
					break
			if clear:
				used.append(box)
				plane.draw_rect(box,Color(.08,.078,.069,.88))
				plane.draw_string(SKIN.TEXT_FONT,base,label,HORIZONTAL_ALIGNMENT_LEFT,-1,11,ink)
				break
	var me := _scale(here)
	plane.draw_colored_polygon(PackedVector2Array([me+Vector2(0,-7),me+Vector2(7,0),me+Vector2(0,7),me+Vector2(-7,0)]),Color("#dac18a"))
	plane.draw_circle(me,2.1,Color("#38291e"))
	if horizon < plane.size.x-155.0:
		plane.draw_string(SKIN.TEXT_FONT,Vector2(minf(plane.size.x-135.0,maxf(horizon+10.0,520.0)),plane.size.y-21.0),"ЗА МОРОКОМ",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#756e64"))
