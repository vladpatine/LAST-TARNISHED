extends Node2D
## River asset cutouts and actual animated current, independent of the forest tiles.
const J := preload("res://scenes/run/journey025.gd")
const BRIDGE := preload("res://assets/art/world026/bridge.png")
const CURRENT_TEXTURE := preload("res://assets/art/world026/clean_flow.png")
const ROCK := preload("res://assets/art/world026/shore_stone.png")
const SHALE := preload("res://assets/art/world026/shale.png")
const REEDS := preload("res://assets/art/world026/cattails.png")
const ROOTS := preload("res://assets/art/world026/dead_root.png")
const DECK_APERTURE := 43.0
const EDGE_REACH := 635.0

static func deck_y(x: float) -> float:
	var cross := crossing_point()
	return cross.y + (x-cross.x)*.10

func _block_current(bridge: Vector2) -> void:
	var walls := StaticBody2D.new()
	walls.collision_layer = 2
	walls.collision_mask = 0
	walls.name = "DeepRiverCollision"
	add_child(walls)
	# Main river inlet and outlet both extend beyond the cliff edge.
	for side: float in [-1.0,1.0]:
		var west := PackedVector2Array()
		var east := PackedVector2Array()
		for i in range(35):
			var raw := bridge.y+side*(DECK_APERTURE+float(i)*24.0)
			if i>0 and absf(raw)>EDGE_REACH:
				raw = side*EDGE_REACH
			var m := bend_y(raw)
			var w := maxf(30.0,half_width(raw)-7.0)
			var lx := m-w
			var rx := m+w
			west.append(Vector2(lx,raw+(lx*.10 if i==0 else 0.0)))
			east.append(Vector2(rx,raw+(rx*.10 if i==0 else 0.0)))
			if absf(raw)>=EDGE_REACH:
				break
		east.reverse()
		west.append_array(east)
		var collider := CollisionPolygon2D.new()
		collider.polygon = west
		walls.add_child(collider)


static func crossing_point() -> Vector2:
	var x: float = J.BEATS[1] - 30.0
	return Vector2(x,J.trail(x))

static func bend_y(y: float) -> float:
	var t := y - crossing_point().y
	return sin(t*.013)*28.0+sin(t*.0054)*23.0

static func half_width(y: float) -> float:
	var t := y-crossing_point().y
	return 58.0 + 14.0 * sin(t * .011 + 1.3) + 9.0 * sin(t*.021+.6)

static func surface(at: Vector2) -> StringName:
	var bridge := crossing_point()
	if absf(at.x-bridge.x)>164.0 or absf(at.y)>567.0:
		return &""
	var u := at - bridge
	if absf(u.x)<133.0 and absf(u.y-u.x*.10)<33.0:
		return &"wood"
	if absf(u.x-bend_y(at.y)) < half_width(at.y)-3.0:
		return &"water"
	return &""

func _ready() -> void:
	var bridge := crossing_point()
	position.x = bridge.x
	_block_current(bridge)
	var west := PackedVector2Array()
	var east := PackedVector2Array()
	var uvs := PackedVector2Array()
	var east_uvs := PackedVector2Array()
	for i in range(66):
		var y := -585.0+float(i)*18.0
		var mid := bend_y(y)
		var w := half_width(y)
		west.append(Vector2(mid-w,y))
		east.append(Vector2(mid+w,y))
		uvs.append(Vector2(0.0,float(i)/65.0))
		east_uvs.append(Vector2(1.0,float(i)/65.0))
	if preload("res://scripts/mobile0311.gd").enabled():
		var current := Sprite2D.new()
		current.name = "BakedCurrent"
		current.texture = preload("res://assets/art/world026/river_mobile.png")
		add_child(current)
	else:
		var poly := Polygon2D.new()
		var full := west.duplicate()
		var back := east.duplicate()
		back.reverse()
		east_uvs.reverse()
		full.append_array(back)
		uvs.append_array(east_uvs)
		poly.polygon = full
		poly.uv = uvs
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/river_current026.gdshader")
		mat.set_shader_parameter('bridge_y', bridge.y)
		mat.set_shader_parameter('current_texture', CURRENT_TEXTURE)
		poly.material = mat
		add_child(poly)
	draw.connect(func() -> void:
		for bank: PackedVector2Array in [west,east]:
			draw_polyline(bank,Color(.08,.09,.077,.63),11.0,true)
			draw_polyline(bank,Color(.41,.40,.31,.24),2.0,true)
	)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1262190
	for i in range(37):
		var y := -570.0 + float(i)*31.0
		if absf(y-bridge.y)<63:
			continue
		var mid := bend_y(y)
		var w := half_width(y)
		for side: float in [-1.0,1.0]:
			var kind: int = rng.randi_range(0,9)
			var tex: Texture2D = [ROCK,SHALE,REEDS,ROOTS][0 if kind<3 else (1 if kind<6 else (2 if kind<9 else 3))]
			var width := rng.randf_range(26.0,54.0) if kind < 6 else rng.randf_range(22.0,43.0)
			var shove := rng.randf_range(-4.0,15.0)
			var item := _paint(tex,Vector2(mid+(w+shove)*side,y+rng.randf_range(-8.0,8.0)),width,0.0,rng.randf()<.5)
			item.modulate = Color(.74,.80,.78,.90)
	for sign_x: float in [-1.0,1.0]:
		var to := Vector2(sign_x * 112.0,bridge.y+sign_x*9.0+16.0)
		_paint(SHALE,to,64.0,.14*sign_x,sign_x>0.0).modulate = Color(.87,.86,.76)
	# Original diagonal hand-placed boards are rotated to match the east/west play route.
	_paint(BRIDGE,Vector2(4.0,bridge.y-2.0),284.0,.35,false)

func _paint(art: Texture2D, at: Vector2, width: float, turn: float, mirrored: bool) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = art
	if art == REEDS and not preload("res://scripts/mobile0311.gd").enabled():
		var wind := ShaderMaterial.new()
		wind.shader = preload("res://shaders/wind031.gdshader")
		wind.set_shader_parameter("sway",3.2)
		item.material = wind
	item.position = at
	item.scale = Vector2.ONE * (width/float(art.get_width()))
	item.rotation = turn
	item.flip_h = mirrored
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(item)
	return item

