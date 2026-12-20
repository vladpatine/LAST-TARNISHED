extends Node2D
## Low-cost ground-set dressing. Cached geometry, redrawn only for the fire/embers.
var map: Node2D
const EMBERS := preload("res://scenes/run/act_embers.gd")
var flame: Node2D
var anchors: Dictionary = {}

func _ready() -> void:
	for id in [&"start",&"chapel",&"watch",&"boss"]:
		anchors[id] = map.position_for(id)
	flame = EMBERS.new()
	var locations: Array[Vector2] = [anchors[&"start"] + Vector2(-65,26), anchors[&"watch"] + Vector2(85,41)]
	flame.positions = locations
	_footprint(anchors[&"watch"]+Vector2(0,-99),Vector2(54,46))
	add_child(flame)

func _footprint(center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = center
	var shape := RectangleShape2D.new()
	shape.size = size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 831762
	var start: Vector2 = anchors[&"start"] + Vector2(-65,26)
	var chapel: Vector2 = anchors[&"chapel"]
	var watch: Vector2 = anchors[&"watch"]
	var hill: Vector2 = anchors[&"boss"]
	# Low, broken grave slabs are painted flat on the ground, not disguised barriers.
	for i in range(17):
		var turn := float(i) * 2.39996
		var r := 104.0 + float(i % 3) * 21.0
		var at := hill + Vector2.from_angle(turn) * Vector2(r,r*0.72)
		if absf(at.y-hill.y) < 26.0:
			continue
		_flat_stone(at, i, Color("#606265"))
	for i in range(19):
		var at := chapel + Vector2(rng.randf_range(-117,117),rng.randf_range(20,77))
		if absf(at.x - chapel.x) < 33.0:
			continue
		_flat_stone(at, i, Color("#4c5d63"))
	for side in [-1.0,1.0]:
		for i in range(4):
			var at := watch + Vector2(side*(54+i*12),25+sin(i*1.7)*12)
			draw_line(at,at+Vector2(14.0*side,-4),Color("#3e3930"),4,true)
			draw_line(at+Vector2(0,-2),at+Vector2(14.0*side,-6),Color("#766354"),1,true)
	for camp in [start,watch+Vector2(85,41)]:
		draw_set_transform(camp,0,Vector2(1.0,0.52))
		for band in range(7):
			draw_circle(Vector2.ZERO,50.0-band*6.0,Color(0.59,0.25,0.08,0.025))
		draw_circle(Vector2.ZERO,11.0,Color("#232424"))
		for stone in range(8):
			var at := Vector2.from_angle(stone*TAU/8.0)*11.0
			draw_circle(at,3.7,Color("#646359") if stone%3==0 else Color("#494940"))
		draw_set_transform(Vector2.ZERO)

func _flat_stone(at: Vector2, seed: int, ink: Color) -> void:
	var width := 5.0 + float(seed % 5)
	var slab := PackedVector2Array([at+Vector2(-width,2),at+Vector2(-width*.66,-5),at+Vector2(width*.55,-6),at+Vector2(width,0)])
	draw_colored_polygon(slab,ink)
	draw_line(slab[1],slab[2],ink.lightened(0.21),1.3,true)
