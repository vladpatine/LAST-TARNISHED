extends Button
## Hand-cut bronze icon buttons. Faces stay compact while targets are easy to hit.
const SIZE := Vector2(46.0,46.0)
const SETTINGS_AT := Vector2(771,125)
const ATLAS_AT := Vector2(827,125)
const BAG_AT := Vector2(883,125)
const IRON := Color("#907a63")
const LIGHT := Color("#c5ad87")
const EDGE := Color("#72533b")
const DARK := Color("#1c1917")

var kind: StringName
var motion := 0.0
var hover_t := 0.0

func configure(glyph: StringName, hint: String) -> void:
	kind = glyph
	text = ""
	tooltip_text = hint
	accessibility_name = hint
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = SIZE
	size = SIZE
	var blank := StyleBoxEmpty.new()
	for state: StringName in [&"normal",&"hover",&"pressed",&"hover_pressed",&"disabled",&"focus"]:
		add_theme_stylebox_override(state,blank)

func _has_point(p: Vector2) -> bool:
	return p.distance_squared_to(size*.5) <= 23.5*23.5

func _process(dt: float) -> void:
	var down := 1.0 if is_pressed() else 0.0
	var aim := 1.0 if is_hovered() or has_focus() else 0.0
	var m := move_toward(motion,down,dt*14.0)
	var h := move_toward(hover_t,aim,dt*10.0)
	if not is_equal_approx(m,motion) or not is_equal_approx(h,hover_t):
		motion = m
		hover_t = h
		queue_redraw()

func _draw() -> void:
	var c := size*.5+Vector2(0,1.65*motion)
	var dark_edge := Color("#493528")
	var bezel := IRON.lightened(hover_t*.10)
	var face := Color("#292420").lerp(Color("#4a392d"),hover_t*.52)
	var ink := LIGHT.lightened(hover_t*.16)
	draw_circle(c+Vector2(.2,2.7-1.4*motion),21.3,Color(0.017,0.012,0.011,.78),true,-1.0,true)
	draw_circle(c,20.1,dark_edge,true,-1.0,true)
	draw_circle(c+Vector2(0,-.55),18.8,bezel.darkened(.34),true,-1.0,true)
	draw_circle(c,17.2,Color("#100e0d"),true,-1.0,true)
	for i in range(9):
		var t := float(i)/8.0
		draw_circle(c+Vector2(-2.4,-3.1)*t,16.5-t*10.5,face.lightened(t*.19),true,-1.0,true)
	draw_arc(c+Vector2(0,-.1),19.2,PI+0.2,TAU-.21,36,Color(bezel,.77),1.4,true)
	draw_arc(c,18.9,.20,PI-.08,36,Color("#372921"),1.6,true)
	draw_arc(c,16.5,-2.82,-.52,24,Color(EDGE,.74),1.1,true)
	draw_arc(c,16.2,.47,2.55,24,Color(IRON,.31),1.0,true)
	for i in range(10):
		var angle := TAU*float(i)/10.0+0.31
		var dir := Vector2.from_angle(angle)
		var r := 19.2 + (0.28 if i%3==0 else 0.0)
		var fleck := Color(LIGHT,.47) if dir.y < -0.05 else Color("#37251b")
		draw_line(c+dir*r,c+dir*r+dir.orthogonal()*1.9,fleck,0.82,true)
	if hover_t > 0.0:
		draw_arc(c,21.3,-2.65,-.33,28,Color(ink,hover_t*.43),1.1,true)
	match kind:
		&"settings": _gear(c,ink)
		&"atlas": _folded(c,ink)
		&"bag": _satchel(c,ink)

func _gear(c: Vector2, ink: Color) -> void:
	var rim := PackedVector2Array()
	for i in range(8):
		var a := -PI*.5+i*TAU/8.0
		for k in range(4):
			var off: float = [-.36,-.18,.18,.36][k]
			var r := 8.6 if k==0 or k==3 else 11.0
			rim.append(c+Vector2.from_angle(a+off)*r)
	var contour := rim.duplicate()
	contour.append(rim[0])
	var shadow := rim.duplicate()
	for i in range(shadow.size()): shadow[i] += Vector2(.7,1.3)
	draw_colored_polygon(shadow,DARK)
	draw_colored_polygon(rim,ink.darkened(.41))
	draw_polyline(contour,ink,0.93,true)
	draw_circle(c,4.8,DARK,true,-1.0,true)
	draw_arc(c,4.7,.08,TAU+.08,24,ink.darkened(.21),1.0,true)
	draw_circle(c,2.2,Color("#34291e"),true,-1.0,true)

func _folded(c: Vector2, ink: Color) -> void:
	var p := PackedVector2Array([c+Vector2(-11,-6),c+Vector2(-4,-9),c+Vector2(4,-6),c+Vector2(11,-9),c+Vector2(11,6),c+Vector2(4,9),c+Vector2(-4,6),c+Vector2(-11,9)])
	draw_colored_polygon(PackedVector2Array([p[0],p[1],p[6],p[7]]),ink.darkened(.34))
	draw_colored_polygon(PackedVector2Array([p[1],p[2],p[5],p[6]]),ink.darkened(.52))
	draw_colored_polygon(PackedVector2Array([p[2],p[3],p[4],p[5]]),ink.darkened(.26))
	p.append(p[0])
	draw_polyline(p,ink,.9,true)
	draw_line(p[1],p[6],Color(ink,.72),.84,true)
	draw_line(p[2],p[5],Color(ink,.54),.8,true)
	draw_polyline(PackedVector2Array([c+Vector2(-7,3),c+Vector2(-3,0),c+Vector2(1,2),c+Vector2(5,0),c+Vector2(8,1)]),Color("#55402b"),1.5,true)
	draw_circle(c+Vector2(7,-2),1.25,ink.lightened(.10),true,-1.0,true)

func _satchel(c: Vector2, ink: Color) -> void:
	draw_arc(c+Vector2(0,-6.7),4.2,PI,TAU,18,Color(ink,.82),1.3,true)
	var p := PackedVector2Array([c+Vector2(-9,-4),c+Vector2(-6,-7),c+Vector2(6,-7),c+Vector2(9,-4),c+Vector2(9,7),c+Vector2(7,10),c+Vector2(-7,10),c+Vector2(-9,7)])
	draw_colored_polygon(p,Color("#67513f").lightened(hover_t*.15))
	p.append(p[0])
	draw_polyline(p,ink,1.0,true)
	var flap := PackedVector2Array([c+Vector2(-8,-4),c+Vector2(-5,-7),c+Vector2(5,-7),c+Vector2(8,-4),c+Vector2(7,0),c+Vector2(0,3),c+Vector2(-7,0)])
	draw_colored_polygon(flap,ink.darkened(.31))
	flap.append(flap[0])
	draw_polyline(flap,Color(ink,.8),0.86,true)
	draw_rect(Rect2(c+Vector2(-2.2,1.0),Vector2(4.4,4.5)),DARK,true)
	draw_rect(Rect2(c+Vector2(-2.2,1.0),Vector2(4.4,4.5)),ink.lightened(.12),false,.7)
	for i in range(5):
		draw_line(c+Vector2(-5+i*2.5,7),c+Vector2(-4+i*2.5,7),Color(ink,.43),.85,true)
