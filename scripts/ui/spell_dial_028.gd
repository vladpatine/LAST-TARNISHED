extends Control
## Unlocked, thumb-sized slots on a quarter-circle. Art is drawn in-place so it
## stays sharp under viewport stretch; touch hit testing uses the same centers.
const ORIGIN := Vector2(777, 368)
const BELL := Vector2(40, 55)
const DASH := Vector2(123, 100)
const BELL_R := 30.0
const DASH_R := 37.0
const GOLD := Color("#d3ad65")
const SILVER := Color("#9bbdc7")

var available := [false,false,false]
var remaining := [0.0,0.0,0.0]
var held := 0
var hover := 0
var cast_id := 0
var glint := 0.0
var ready_glint := [0.0,0.0,0.0]

func _ready() -> void:
	position = ORIGIN
	size = Vector2(178, 160)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS

func update_slots(bell_unlocked: bool, dash_unlocked: bool, bell_cd: float, dash_cd: float) -> void:
	if bell_unlocked and (not available[1] or (remaining[1] > 0.0 and bell_cd <= 0.0)):
		ready_glint[1] = 0.45
	if dash_unlocked and (not available[2] or (remaining[2] > 0.0 and dash_cd <= 0.0)):
		ready_glint[2] = 0.45
	available[1] = bell_unlocked
	available[2] = dash_unlocked
	remaining[1] = bell_cd
	remaining[2] = dash_cd
	visible = bell_unlocked or dash_unlocked
	queue_redraw()

func center_for(id: int) -> Vector2:
	return BELL if id == 1 else DASH

func screen_center(id: int) -> Vector2:
	return get_global_transform_with_canvas() * center_for(id)

func slot_at(screen: Vector2) -> int:
	if not is_visible_in_tree():
		return 0
	var at := get_global_transform_with_canvas().affine_inverse()*screen
	if available[2] and at.distance_to(DASH) <= DASH_R+8.0: return 2
	if available[1] and at.distance_to(BELL) <= BELL_R+8.0: return 1
	return 0

func show_cast(id: int) -> void:
	cast_id = id
	glint = 0.28
	queue_redraw()

func _process(dt: float) -> void:
	for id in [1,2]:
		if ready_glint[id] > 0.0:
			ready_glint[id] = maxf(0.0,ready_glint[id]-dt)
			queue_redraw()
	if glint > 0.0:
		glint = maxf(0.0,glint-dt)
		queue_redraw()

func _draw() -> void:
	if available[1] and available[2]:
		var pivot := Vector2(119,6)
		draw_arc(pivot, 95.0, deg_to_rad(92.0),deg_to_rad(161.0),40,Color("#1d191a"), 6.0,true)
		draw_arc(pivot, 95.0, deg_to_rad(92.0),deg_to_rad(161.0),40,Color("#574c3f"), 1.2,true)
		draw_arc(pivot, 102.0, deg_to_rad(96.0),deg_to_rad(154.0),32,Color(0.40,0.34,0.28,0.55), 1.0,true)
		for i in range(5):
			var dir := Vector2.from_angle(deg_to_rad(100.0+i*13.0))
			draw_line(pivot+dir*94.0,pivot+dir*104.0,Color("#4b4035"),1.0,true)
	if available[1]: _slot(1,BELL,BELL_R,"Q",GOLD,8.0)
	if available[2]: _slot(2,DASH,DASH_R,"E",SILVER,6.0)

func _slot(id: int, c: Vector2, radius: float, shortcut: String, tone: Color, period: float) -> void:
	var cd: float = remaining[id]
	var focus := id == held or id == hover
	var ink := tone
	var edge := ink if focus else ink.darkened(0.27)
	draw_circle(c+Vector2(0,4),radius+3.6,Color(0.02,0.016,0.02,0.69),true,-1.0,true)
	draw_circle(c,radius,Color(0.08,0.074,0.079,0.87),true,-1.0,true)
	var temper := Color("#33261b") if id == 1 else Color("#17272d")
	var glow := 0.74 if focus else 0.45
	if cd > 0.0: glow *= 0.49
	for i in range(9):
		var t := float(i)/8.0
		draw_circle(c+Vector2(-1.4,-3.2)*t,radius-5.0-t*(radius-10.2),Color(temper.lightened(t*0.15),glow+t*0.05),true,-1.0,true)
	draw_arc(c,radius-6.7,-2.70,-.57,29,Color(ink,.17 if cd>0.0 else .30),.9,true)
	draw_arc(c,radius,0,TAU,60,edge,1.6,true)
	draw_arc(c,radius-4,0,TAU,52,Color(0.45,0.38,0.32,0.7),0.9,true)
	for i in 4:
		var angle := PI*0.25+PI*0.5*i
		var dir := Vector2.from_angle(angle)
		var p := c+dir*(radius-1.0)
		_fill([p+dir*2.0,p+dir.orthogonal()*2.6,p-dir*2.5,p-dir.orthogonal()*2.6],edge)
	if cast_id == id and glint > 0.0:
		draw_arc(c,radius+5.5+4.0*(1.0-glint/0.28),0,TAU,60,Color(tone,glint/0.48),1.8,true)
	if ready_glint[id] > 0.0 and cd <= 0.0:
		var ready_f := float(ready_glint[id])/0.45
		draw_arc(c,radius+2.5+3.0*(1.0-ready_f),0,TAU,60,Color(tone,ready_f*0.57),1.0,true)
	var art_ink := ink if cd <= 0.0 else ink.darkened(0.18)
	if id == 1: _bell(c+Vector2(0,-4),art_ink)
	else: _dash(c+Vector2(0,-5),art_ink)
	var caption := shortcut if not OS.has_feature("mobile") else ""
	if cd > 0.0:
		draw_arc(c,radius-3,-PI*.5,-PI*.5+TAU*(1.0-cd/period),52,tone,2.0,true)
		caption = "%d" % ceili(cd)
	if caption != "":
		_center_text(c+Vector2(0,radius-9),caption,12,tone.lightened(0.10))
	if (hover == id or held == id) and not OS.has_feature("mobile"):
		var name := "Погребальный звон" if id == 1 else "Рассекающий шаг"
		_center_text(Vector2(68,145),name,12,tone)
		if id == 1:
			_center_text(Vector2(68,159),"Оглушение · 1,5 с",10,tone.lightened(0.18))

func _bell(c: Vector2, ink: Color) -> void:
	var contour := [Vector2(-14,10),Vector2(-11,5),Vector2(-9,3),Vector2(-8,-6),Vector2(-5,-11),Vector2(0,-13),Vector2(5,-11),Vector2(8,-6),Vector2(9,3),Vector2(11,5),Vector2(14,10)]
	var path := PackedVector2Array()
	for p: Vector2 in contour: path.append(c+p)
	draw_colored_polygon(path,ink.darkened(0.56))
	path.append(c+contour[0])
	draw_polyline(path,ink,1.55,true)
	draw_arc(c+Vector2(0,-14),3.4,PI,TAU,12,ink,1.6,true)
	draw_line(c+Vector2(-8,5),c+Vector2(8,5),ink.darkened(0.15),1.0,true)
	draw_polyline(PackedVector2Array([c+Vector2(-6,-4),c+Vector2(-4,-8),c+Vector2(-1,-9)]),ink.lightened(0.18),1.05,true)
	draw_circle(c+Vector2(0,13),2.8,ink,true,-1.0,true)
	for sign_: float in [-1.0,1.0]:
		draw_arc(c+Vector2(12.5*sign_,1.0),5.8,-0.67 if sign_>0.0 else 2.47,0.75 if sign_>0.0 else 3.81,9,ink.darkened(0.24),1.14,true)

func _dash(c: Vector2, ink: Color) -> void:
	_fill([c+Vector2(-9,7),c+Vector2(6,-9),c+Vector2(16,-14),c+Vector2(12,-5),c+Vector2(-4,11)],ink.darkened(.29))
	draw_polyline(PackedVector2Array([c+Vector2(-9,7),c+Vector2(6,-9),c+Vector2(16,-14),c+Vector2(12,-5),c+Vector2(-4,11)]),ink.lightened(.14),1.5,true)
	draw_line(c+Vector2(-12,13),c+Vector2(12,-9),ink.lightened(.38),1.15,true)
	var trail := ink.darkened(.24)
	draw_polyline(PackedVector2Array([c+Vector2(-18,5),c+Vector2(-10,0),c+Vector2(-2,-8)]),trail,1.6,true)
	draw_polyline(PackedVector2Array([c+Vector2(-20,12),c+Vector2(-12,9),c+Vector2(-4,1)]),trail,1.1,true)
	draw_line(c+Vector2(-1,13),c+Vector2(6,6),trail,1.0,true)

func _fill(points: Array, ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),ink)

func _center_text(at: Vector2, caption: String, size_: int, ink: Color) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size_).x
	draw_string_outline(font,at-Vector2(w*.5,0),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size_,3,Color("#171315"))
	draw_string(font,at-Vector2(w*.5,0),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size_,ink)
