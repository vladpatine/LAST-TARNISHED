extends Control
## Screen-space gauge, independent from the moving Warden sprite.
var capacity := 1
var shown := 1.0
var ratio := 1.0
var fade := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func sync(value: int) -> void:
	ratio = clampf(float(value)/float(maxi(capacity,1)),0.0,1.0)

func _process(delta: float) -> void:
	shown = move_toward(shown,ratio,delta*0.67)
	fade = move_toward(fade,1.0 if ratio>0.0 else 0.0,delta*(4.0 if ratio>0.0 else 0.85))
	queue_redraw()
	if fade <= 0.001 and ratio <= 0.0:
		get_parent().queue_free()

func _draw() -> void:
	var w := minf(340.0,size.x*0.48)
	var x := size.x*0.5-w*0.5
	var display := Rect2(x,73,w,8)
	var a := fade
	draw_rect(display.grow(2),Color("#171214",a*0.63))
	draw_rect(display.grow(1),Color("#b49d7e",a*0.65),false,1)
	draw_rect(Rect2(display.position,Vector2(w*shown,8)),Color("#b76e57",a*0.65))
	draw_rect(Rect2(display.position,Vector2(w*ratio,8)),Color("#792b3f",a*0.9))
	draw_line(display.position+Vector2(0,1),display.position+Vector2(w*ratio,1),Color("#dda17a",a*0.74),1)
	for side: float in [-1.0,1.0]:
		var p := Vector2(size.x*0.5+side*(w*0.5+6.0),77.0)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-4,0),p+Vector2(0,-4),p+Vector2(4,0),p+Vector2(0,4)]),Color("#c9a275",a*0.8))

