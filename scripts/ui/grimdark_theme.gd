extends RefCounted


const DISPLAY_FONT: = preload("res://assets/fonts/Merriweather-Regular.ttf")
const TEXT_FONT: = preload("res://assets/fonts/Merriweather-Regular.ttf")

const PAPER: = Color("#f0e5d3")
const GOLD: = Color("#d0ad76")
const ASH: = Color("#bfb3a5")
const VEIL: = Color("#0c0a0aeb")
const BORDER: = Color("#705746")


static func box(fill: Color, edge: Color, width: int = 1, radius: int = 2) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style


static func panel_style() -> StyleBoxFlat:
	var style: = box(Color("#191414"), BORDER, 2)
	style.border_width_top = 3
	style.shadow_color = Color("#070506bb")
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	style.content_margin_left = 22
	style.content_margin_right = 22
	return style


static func label_style(label: Label, font_size: int, ink: Color, display: bool = false) -> Label:
	label.add_theme_font_override("font", DISPLAY_FONT if display else TEXT_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func button_style(button: Button, primary: bool = false) -> void :
	button.add_theme_font_override("font", TEXT_FONT)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_hover_color", Color("#fff3de"))
	button.add_theme_color_override("font_pressed_color", PAPER)
	button.add_theme_color_override("font_focus_color", PAPER)
	button.add_theme_color_override("font_disabled_color", Color("#998e84"))
	button.add_theme_stylebox_override("normal", box(Color("#4b2527") if primary else Color("#2d2220"), BORDER, 2))
	button.add_theme_stylebox_override("hover", box(Color("#643437") if primary else Color("#49342c"), GOLD, 2))
	button.add_theme_stylebox_override("pressed", box(Color("#231618"), GOLD, 2))
	button.add_theme_stylebox_override("disabled", box(Color("#221c1d"), Color("#493b35")))
	var focus: = box(Color.TRANSPARENT, GOLD, 2)
	focus.expand_margin_left = 2
	focus.expand_margin_right = 2
	focus.expand_margin_top = 2
	focus.expand_margin_bottom = 2
	button.add_theme_stylebox_override("focus", focus)


static func bar_style(bar: ProgressBar) -> void :
	bar.add_theme_stylebox_override("background", box(Color("#2c1a20"), Color("#6a4645")))
	var fill: = box(Color("#a63e47"), Color("#d58175"))
	fill.border_width_bottom = 2
	bar.add_theme_stylebox_override("fill", fill)


static func rule() -> HSeparator:
	var divider: = HSeparator.new()
	var line: = StyleBoxLine.new()
	line.color = BORDER
	line.thickness = 1
	divider.add_theme_stylebox_override("separator", line)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return divider
