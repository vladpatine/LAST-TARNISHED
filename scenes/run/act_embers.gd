extends Node2D

var positions: Array[Vector2] = []
var time := 0.0
var frame_clock := 0.0

func _process(delta: float) -> void:
	time += delta
	frame_clock += delta
	if frame_clock >= 0.05:
		frame_clock = 0
		queue_redraw()

func _draw() -> void:
	for i in range(positions.size()):
		var at := positions[i]
		var bump := sin(time * 11.4 + i * 1.9) * 2.0
		draw_colored_polygon(PackedVector2Array([at+Vector2(-6,1),at+Vector2(-3,-8),at+Vector2(bump,-16),at+Vector2(5,-6),at+Vector2(6,1)]),Color("#b86037"))
		draw_colored_polygon(PackedVector2Array([at+Vector2(-3,0),at+Vector2(bump,-9),at+Vector2(3,0)]),Color("#e6a45c"))
		for j in range(3):
			var life := fposmod(time * 1.2 + float(j)*0.33,1.0)
			var spark := at+Vector2(sin(life*6.0+float(j)*2.3)*5.0,-8.0-life*24.0)
			draw_circle(spark,1.2,Color(0.85,0.50,0.20,1.0-life))
