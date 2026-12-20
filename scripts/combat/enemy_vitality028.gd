extends Node2D
## A single low-contrast iron-and-blood gauge above each living enemy.
var capacity := 1
var shown := 1.0
var target_ratio := 1.0

func mount(actor: Node2D, offset: float) -> void:
	name = "Vitality"
	position.y = offset
	z_index = 1
	capacity = maxi(1,int(actor.get("health")))
	actor.add_child(self)
	set_process(false)

func sync(value: int) -> void:
	visible = value > 0
	target_ratio = clampf(float(value)/float(capacity),0.0,1.0)
	set_process(visible and not is_equal_approx(shown,target_ratio))
	queue_redraw()

func _process(delta: float) -> void:
	shown = move_toward(shown,target_ratio,delta*2.2)
	queue_redraw()
	if is_equal_approx(shown,target_ratio):
		set_process(false)

func _draw() -> void:
	var full := Rect2(-16,-2,32,4)
	draw_rect(full.grow(1),Color("#141011ad"))
	draw_line(full.position,Vector2(full.end.x,full.position.y),Color("#aa98776b"),1)
	draw_rect(Rect2(full.position+Vector2(1,1),Vector2(30*shown,2)),Color("#b66e59ab"))
	draw_rect(Rect2(full.position+Vector2(1,1),Vector2(30*target_ratio,2)),Color("#912e35df"))

