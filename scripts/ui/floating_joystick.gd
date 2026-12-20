extends Node2D

const BASE_INK: = Color(0.13, 0.1, 0.09, 0.26)
const RIM_INK: = Color(0.84, 0.73, 0.61, 0.5)
const HANDLE_INK: = Color(0.84, 0.73, 0.61, 0.35)

var radius: = 54.0
var offset: = Vector2.ZERO

func update_stick(center: Vector2, stick_offset: Vector2, is_active: bool) -> void :
	position = center
	offset = stick_offset.limit_length(radius)
	visible = is_active
	if is_active:
		queue_redraw()

func _draw() -> void :
	draw_circle(Vector2.ZERO, radius, BASE_INK, true, -1.0, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, RIM_INK, 2.0, true)
	draw_circle(Vector2.ZERO, 3.5, RIM_INK, true, -1.0, true)
	draw_circle(offset, 23.0, HANDLE_INK, true, -1.0, true)
	draw_arc(offset, 23.0, 0.0, TAU, 24, RIM_INK, 1.5, true)
