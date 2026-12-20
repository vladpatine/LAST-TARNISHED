extends Control


signal weapon_changed(equipped: bool)
signal open_changed(is_open: bool)

signal contents_changed
signal gear_changed

const MEDALLION := preload("res://scripts/ui/hud_medallion029.gd")
const ACT_ITEMS := preload("res://scripts/progression/act_items.gd")
const CAPACITY: = 20
const GrimUI: = preload("res://scripts/ui/grimdark_theme.gd")
const LOOT_ART := preload("res://scripts/ui/loot_art.gd")

const GREAT_SWORD: = {"id": "greatsword", "label": "Двуручный меч", "weapon": true}

var slots: Array[Dictionary] = []
var weapon: Dictionary = GREAT_SWORD.duplicate()
var clothes := {"armor":{},"cloak":{}}
var chaos_points := 0
var _gear_buttons: Dictionary = {}
var _chaos_label: Label
var is_open: = false
var available: = false
var _overlay: ColorRect
var _open_button: Button
var _weapon_button: Button
var _cells: Array[Button] = []
var _status: Label
var compare_attack: Node2D
var _compare: Label


func _init() -> void :
	slots.resize(CAPACITY)
	for i in range(CAPACITY):
		slots[i] = {}


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_refresh()


func has_weapon() -> bool:
	return not weapon.is_empty()


func set_available(enabled: bool) -> void :
	available = enabled
	if not available:
		set_open(false)
	if is_instance_valid(_open_button):
		_open_button.visible = available


func set_open(opened: bool) -> void :
	if (opened and not available) or is_open == opened:
		return
	is_open = opened
	if is_instance_valid(_overlay):
		_overlay.visible = opened
	if is_instance_valid(_open_button):
		_open_button.visible = available and not opened
	open_changed.emit(opened)


func put_item(id: String, label: String, can_equip: bool = false) -> int:
	if id.is_empty() or label.is_empty():
		return -1
	for i in range(CAPACITY):
		if slots[i].is_empty():
			slots[i] = {"id": id, "label": label, "weapon": can_equip}
			_refresh()
			return i
	return -1


func put_catalogue(id: String) -> int:
	var entry := ACT_ITEMS.materialize(id)
	if entry.is_empty():
		return -1
	for i in range(CAPACITY):
		if slots[i].is_empty():
			slots[i] = entry
			_refresh()
			return i
	return -1

func restore_catalogue(ids: Array[String], equipped_id: String, armor_id: String = "", cloak_id: String = "", chaos: int = 0) -> void:
	for i in range(CAPACITY):
		slots[i] = ACT_ITEMS.materialize(ids[i]) if i < ids.size() else {}
	weapon = ACT_ITEMS.materialize(equipped_id)
	clothes.armor = ACT_ITEMS.materialize(armor_id) if ACT_ITEMS.item_slot(armor_id) == "armor" else {}
	clothes.cloak = ACT_ITEMS.materialize(cloak_id) if ACT_ITEMS.item_slot(cloak_id) == "cloak" else {}
	chaos_points = chaos
	weapon_changed.emit(has_weapon())
	gear_changed.emit()
	_refresh()

func remove_slot(index: int) -> bool:
	if index < 0 or index >= CAPACITY or slots[index].is_empty():
		return false
	slots[index] = {}
	_refresh()
	return true

func equip_slot(index: int) -> bool:
	if index < 0 or index >= CAPACITY:
		return false
	var picked := slots[index]
	var role := str(picked.get("slot","weapon" if picked.get("weapon",false) else ""))
	if role in clothes:
		slots[index] = clothes[role]
		clothes[role] = picked
		gear_changed.emit()
		contents_changed.emit()
		_refresh("Надето: %s." % picked.label)
		return true
	if role != "weapon":
		return false
	slots[index] = weapon
	weapon = picked
	weapon_changed.emit(true)
	contents_changed.emit()
	_refresh("Оружие экипировано.")
	return true


func unequip_gear(role: String) -> bool:
	if not clothes.has(role) or clothes[role].is_empty():
		return false
	for i in range(CAPACITY):
		if slots[i].is_empty():
			slots[i] = clothes[role]
			clothes[role] = {}
			gear_changed.emit()
			contents_changed.emit()
			_refresh("Убрано в сумку.")
			return true
	_refresh("Нет свободной ячейки.")
	return false


func unequip_weapon() -> bool:
	if not has_weapon():
		return false
	for i in range(CAPACITY):
		if slots[i].is_empty():
			slots[i] = weapon
			weapon = {}
			weapon_changed.emit(false)
			contents_changed.emit()
			_refresh("Оружие убрано в инвентарь.")
			return true
	_refresh("Нет свободной ячейки.")
	return false


func _unhandled_key_input(event: InputEvent) -> void :
	if event is InputEventKey and event.pressed and not event.echo:
		if (event.physical_keycode == KEY_I and available) or (event.keycode == KEY_ESCAPE and is_open):
			set_open( not is_open)
			get_viewport().set_input_as_handled()


func _button(title: String, size_px: Vector2, primary: bool = false) -> Button:
	var button: = Button.new()
	button.text = title
	button.custom_minimum_size = size_px
	button.focus_mode = Control.FOCUS_ALL
	GrimUI.button_style(button, primary)
	return button


func _label(title: String, font_size: int, ink: Color, display: bool = false) -> Label:
	var label: = Label.new()
	label.text = title
	return GrimUI.label_style(label, font_size, ink, display)


func _build() -> void :
	_open_button = MEDALLION.new()
	_open_button.configure(&"bag","Инвентарь [I]")
	add_child(_open_button)
	_open_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_open_button.offset_left = MEDALLION.BAG_AT.x - 960.0
	_open_button.offset_top = MEDALLION.BAG_AT.y
	_open_button.offset_right = _open_button.offset_left + MEDALLION.SIZE.x
	_open_button.offset_bottom = _open_button.offset_top + MEDALLION.SIZE.y
	_open_button.pressed.connect(set_open.bind(true))
	_open_button.visible = available and not is_open

	_overlay = ColorRect.new()
	_overlay.color = GrimUI.VEIL
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = is_open
	var center: = CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel: = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", GrimUI.panel_style())
	center.add_child(panel)

	var stack: = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	panel.add_child(stack)

	var heading: = HBoxContainer.new()
	stack.add_child(heading)
	var caption: = _label("ИНВЕНТАРЬ", 30, GrimUI.GOLD, true)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(caption)
	var close_button: = _button("Закрыть", Vector2(112, 39))
	heading.add_child(close_button)
	close_button.pressed.connect(set_open.bind(false))

	stack.add_child(GrimUI.rule())
	stack.add_child(_label("НАДЕТО: ОРУЖИЕ  /  БРОНЯ  /  ПЛАЩ", 14, GrimUI.GOLD))
	_weapon_button = _button("", Vector2(0, 45), true)
	_weapon_button.pressed.connect(unequip_weapon)
	_weapon_button.focus_entered.connect(_show_comparison.bind(-1))
	_weapon_button.mouse_entered.connect(_show_comparison.bind(-1))
	_weapon_button.add_theme_constant_override("icon_max_width", 68)
	var equipment_row: = HBoxContainer.new()
	equipment_row.add_theme_constant_override("separation", 8)
	stack.add_child(equipment_row)
	_weapon_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment_row.add_child(_weapon_button)
	for role: String in ["armor","cloak"]:
		var worn := _button("",Vector2(130,45))
		worn.pressed.connect(unequip_gear.bind(role))
		worn.focus_entered.connect(_show_comparison.bind(-2 if role == "armor" else -3))
		worn.mouse_entered.connect(_show_comparison.bind(-2 if role == "armor" else -3))
		worn.add_theme_constant_override("icon_max_width",36)
		worn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		equipment_row.add_child(worn)
		_gear_buttons[role] = worn

	var bag_head := HBoxContainer.new()
	var bag_title := _label("СУМКА  •  20 ЯЧЕЕК",14,GrimUI.GOLD)
	bag_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_head.add_child(bag_title)
	_chaos_label = _label("",14,ACT_ITEMS.COLORS[3])
	bag_head.add_child(_chaos_label)
	stack.add_child(bag_head)
	var grid: = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	stack.add_child(grid)
	for i in range(CAPACITY):
		var cell: = _button("", Vector2(100, 46))
		cell.add_theme_font_size_override("font_size", 14)
		cell.add_theme_constant_override("icon_max_width", 28)
		cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.pressed.connect(equip_slot.bind(i))
		cell.focus_entered.connect(_show_comparison.bind(i))
		cell.mouse_entered.connect(_show_comparison.bind(i))
		grid.add_child(cell)
		_cells.append(cell)
	_status = _label("", 14, GrimUI.ASH)
	stack.add_child(_status)
	_compare = _label("", 14, GrimUI.PAPER)
	_compare.custom_minimum_size = Vector2(500, 72)
	_compare.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_compare)


func _refresh(notice: String = "") -> void :
	if not is_instance_valid(_weapon_button):
		return
	_weapon_button.text = String(weapon["label"]) + "  ·  снять" if has_weapon() else "Пусто"
	_weapon_button.disabled = not has_weapon()
	_weapon_button.tooltip_text = ACT_ITEMS.info(str(weapon.get("id","")),str(weapon.get("id","")),compare_attack)
	_weapon_button.icon = LOOT_ART.texture(str(weapon.get("id","")))
	for role: String in _gear_buttons:
		var worn: Button = _gear_buttons[role]
		var entry: Dictionary = clothes[role]
		var id := str(entry.get("id",""))
		worn.text = ("Броня" if role == "armor" else "Плащ") + (" · снять" if id != "" else " · нет")
		worn.disabled = id == ""
		worn.tooltip_text = ACT_ITEMS.info(id,"",compare_attack)
		worn.icon = LOOT_ART.texture(id)
		worn.add_theme_color_override("font_color",ACT_ITEMS.COLORS[int(entry.get("rarity",0))])
	_chaos_label.text = "ОЧКИ ХАОСА: %d" % chaos_points
	for i in range(CAPACITY):
		var item: = slots[i]
		_cells[i].text = "%02d" % (i + 1) if item.is_empty() else String(item["label"])
		_cells[i].disabled = item.is_empty()
		_cells[i].tooltip_text = ACT_ITEMS.info(str(item.get("id","")),str(weapon.get("id","")),compare_attack)
		_cells[i].icon = LOOT_ART.texture(str(item.get("id","")))
		_cells[i].add_theme_color_override("font_color", ACT_ITEMS.COLORS[int(item.get("rarity", 0))])
		if not item.is_empty():
			_cells[i].text = ACT_ITEMS.MARKS[int(item.get("rarity", 0))] + " " + str(item.label)
	_status.text = notice if not notice.is_empty() else "Нажми на вещь в сумке, чтобы надеть. Подбор не меняет экипировку."

	_show_comparison(-1)


func _show_comparison(index: int) -> void:
	if not is_instance_valid(_compare):
		return
	var id := str(weapon.get("id","")) if index == -1 else str(clothes.armor.get("id","")) if index == -2 else str(clothes.cloak.get("id","")) if index == -3 else str(slots[index].get("id",""))
	_compare.text = ACT_ITEMS.info(id, str(weapon.get("id", "")), compare_attack)
	if _compare.text.is_empty():
		_compare.text = "Наведи на предмет, чтобы сравнить. Реликвии покупает торговец."