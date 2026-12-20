extends Node2D

const JOURNEY := preload("res://scenes/run/journey025.gd")
const CHUNK_SIZE: = 384.0
const ATLAS_CELL: = 128
const GROUND: = preload("res://assets/art/forest/ground_v2.png")
const TRAIL: = preload("res://assets/art/forest/path_v2.png")
const FOREST_ATLAS: = preload("res://assets/art/forest/environment_atlas.png")
const TRAIL_OFFSETS: = [-47.0, -31.0, 0.0, 31.0, 47.0]
const TRAIL_ALPHA: = [0.0, 0.89, 1.0, 0.89, 0.0]

@export var player: Node2D

const MOBILE := preload("res://scripts/mobile0311.gd")
var wind := ShaderMaterial.new()
var center_chunk: Vector2i
var chunk_radius: = Vector2i.ONE
var active_chunks: Dictionary = {}
var tree_layouts: Dictionary = {}
var prop_textures: Array[AtlasTexture] = []
var road_mesh: ArrayMesh
var road_span: = Vector2i(-2147483648, -2147483648)
var visible_terrain: = Rect2()
var act_paths: Array[PackedVector2Array] = []
var act_corridor := false
var terrain_accents: Array[Vector4] = []


func _ready() -> void :
	if not MOBILE.enabled(): wind.shader = preload("res://shaders/wind031.gdshader")
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in range(16):
		var tile: = AtlasTexture.new()
		tile.atlas = FOREST_ATLAS
		tile.region = Rect2((i % 4) * ATLAS_CELL, floori(float(i) / 4.0) * ATLAS_CELL, ATLAS_CELL, ATLAS_CELL)
		tile.filter_clip = true
		prop_textures.append(tile)
	_place_prop(self, Vector2(-54, 23), 12, 49.0, 0.25, 1.2)
	get_viewport().size_changed.connect(_update_coverage)
	_update_coverage()


func _process(_delta: float) -> void :
	var current: = Vector2i((player.global_position / CHUNK_SIZE).floor())
	if current != center_chunk:
		center_chunk = current
		_refresh_chunks()


func _update_coverage() -> void :
	var half_view: = get_viewport_rect().size / 2.0
	var camera := get_viewport().get_camera_2d()
	if is_instance_valid(camera):
		half_view /= Vector2(maxf(camera.zoom.x,.1),maxf(camera.zoom.y,.1))
	center_chunk = Vector2i((player.global_position / CHUNK_SIZE).floor())


	chunk_radius = Vector2i(((half_view + Vector2(180,170)) / CHUNK_SIZE).ceil()) if act_corridor else Vector2i((half_view / CHUNK_SIZE).ceil()) + Vector2i.ONE
	_refresh_chunks()


func _refresh_chunks() -> void :
	_sync_trees()
	var first: = center_chunk - chunk_radius
	var last: = center_chunk + chunk_radius
	var coverage_min: = Vector2(first) * CHUNK_SIZE
	var coverage_max: = Vector2(last + Vector2i.ONE) * CHUNK_SIZE

	var tile_size: = GROUND.get_size()
	var tile_min: = (coverage_min / tile_size).floor() * tile_size
	var tile_max: = (coverage_max / tile_size).ceil() * tile_size
	visible_terrain = Rect2(tile_min, tile_max - tile_min)
	_bake_terrain_accents(first, last)
	var new_span: = Vector2i(int(coverage_min.x) - 48, int(coverage_max.x) + 48)
	if MOBILE.enabled() and act_corridor:
		# Reuse one immutable road mesh while streaming trees.
		new_span = Vector2i(-1152,11520)
	if new_span != road_span:
		road_span = new_span
		road_mesh = _make_road(new_span)
	queue_redraw()


func _draw() -> void :
	draw_texture_rect(GROUND, visible_terrain, true, Color("#a3adb0") if act_corridor else Color.WHITE)
	for accent in terrain_accents:
		var point := Vector2(accent.x,accent.y)
		var wet := accent.w > 0.0
		var tone := Color(0.11,0.19,0.20,0.14) if wet else Color(0.46,0.41,0.28,0.11)
		draw_set_transform(point, accent.w * 0.3, Vector2(1.0,0.46))
		draw_circle(Vector2.ZERO, accent.z, tone, true, -1.0, true)
		if wet:
			draw_line(Vector2(-accent.z * 0.64,-2),Vector2(accent.z * 0.64,-2),Color(0.54,0.68,0.69,0.12),1.0,true)
	draw_set_transform(Vector2.ZERO)
	if road_mesh != null:
		draw_mesh(road_mesh, TRAIL)


func _bake_terrain_accents(first: Vector2i, last: Vector2i) -> void:
	terrain_accents.clear()
	if not act_corridor:
		return
	var rng := RandomNumberGenerator.new()
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			rng.seed = hash(Vector2i(x,y)) ^ 28719
			for index in range(12):
				var point := (Vector2(x,y) + Vector2(rng.randf(),rng.randf())) * CHUNK_SIZE
				if absf(point.y - _trail_y(point.x)) < 55.0 or absf(point.y) > 531.0:
					continue
				terrain_accents.append(Vector4(point.x,point.y,rng.randf_range(8.0,26.0),rng.randf_range(-1.0,1.0)))

func _make_road(span: Vector2i) -> ArrayMesh:


	var vertices: = PackedVector2Array()
	var uvs: = PackedVector2Array()
	var colors: = PackedColorArray()
	var indices: = PackedInt32Array()
	var stride: = TRAIL_OFFSETS.size()
	for x in range(span.x, span.y + 24, 24):
		var road_y: = _trail_y(x)
		for j in range(stride):
			vertices.append(Vector2(x, road_y + TRAIL_OFFSETS[j]))
			uvs.append(Vector2(float(x) / 384.0, float(j) / (stride - 1)))
			colors.append(Color(1, 1, 1, TRAIL_ALPHA[j]))
		var first: = vertices.size() - stride
		if first < stride:
			continue
		for j in range(stride - 1):
			var a: = first - stride + j
			var b: = first + j
			indices.append_array(PackedInt32Array([a, b, a + 1, b, b + 1, a + 1]))
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


func _sync_trees() -> void :
	var bounds: = Rect2i(center_chunk - chunk_radius, chunk_radius * 2 + Vector2i.ONE)
	for chunk: Vector2i in active_chunks.keys():
		if not bounds.has_point(chunk):
			var old_body: StaticBody2D = active_chunks[chunk]
			remove_child(old_body)
			old_body.queue_free()
			active_chunks.erase(chunk)
			tree_layouts.erase(chunk)
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var chunk: = Vector2i(x, y)
			if active_chunks.has(chunk):
				continue
			var layout: = _tree_layout(chunk)
			tree_layouts[chunk] = layout
			var body: = StaticBody2D.new()
			body.collision_layer = 2
			body.collision_mask = 0
			_build_props(body, chunk)
			for tree: Vector3 in layout:
				var disk: = CircleShape2D.new()
				disk.radius = _trunk_radius(tree.z)
				var collider: = CollisionShape2D.new()
				collider.position = Vector2(tree.x, tree.y)
				collider.shape = disk
				body.add_child(collider)
				var seed_value: = hash(Vector2(tree.x, tree.y)) & 2147483647
				_place_prop(body, collider.position, seed_value % 7, tree.z * 2.4, 
					fposmod(seed_value * 0.143, TAU), 0.84 + float(seed_value % 14) / 50.0)
			add_child(body)
			active_chunks[chunk] = body


func _build_props(body: Node2D, chunk: Vector2i) -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash(chunk) ^ 301723
	var origin: = Vector2(chunk) * CHUNK_SIZE
	for i in range(13):
		var point: = origin + Vector2(rng.randf(), rng.randf()) * CHUNK_SIZE
		if absf(point.y - _trail_y(point.x)) < 60.0 or point.length() < 58.0 or _blocked_for_act_tree(point):
			continue
		var art: = rng.randi_range(7, 15)
		var size: = rng.randf_range(19.0, 35.0) if art != 10 else rng.randf_range(46.0, 62.0)
		_place_prop(body, point, art, size, rng.randf_range( - PI, PI), rng.randf_range(0.82, 1.15))


func _place_prop(parent: Node2D, point: Vector2, art: int, size: float, heading: float, tone: float) -> void :
	if MOBILE.enabled() and parent is StaticBody2D:
		# One canvas item per chunk, with the existing collision shapes.
		if not parent.has_meta(&"stamps"):
			parent.set_meta(&"stamps",[])
			parent.draw.connect(_paint_chunk.bind(parent))
		parent.get_meta(&"stamps").append([point,art,size,heading,tone])
		return
	var sprite: = Sprite2D.new()
	sprite.texture = prop_textures[art]
	if art<7:
		sprite.material = wind
		var shade := Sprite2D.new()
		shade.texture = sprite.texture
		shade.position = point+Vector2(size*.21,size*.19)
		shade.scale = Vector2(size*1.32,size*.82)/ATLAS_CELL
		shade.rotation = heading
		shade.modulate = Color("#09070b83")
		parent.add_child(shade)
	sprite.position = point
	sprite.scale = Vector2.ONE * (size / ATLAS_CELL)
	sprite.rotation = heading
	sprite.modulate = Color(tone, tone, tone, 1)
	parent.add_child(sprite)


func _paint_chunk(body: StaticBody2D) -> void:
	for item in body.get_meta(&"stamps",[]):
		var at: Vector2 = item[0]
		var art: int = item[1]
		var width: float = item[2]
		var tone: float = item[4]
		var dim := Vector2.ONE * width
		if art < 7:
			body.draw_set_transform(at+dim*0.18,item[3],Vector2(1.22,0.84))
			body.draw_texture_rect(prop_textures[art],Rect2(-dim*0.5,dim),false,Color("#09070b73"))
		body.draw_set_transform(at,item[3])
		body.draw_texture_rect(prop_textures[art],Rect2(-dim*0.5,dim),false,Color(tone,tone,tone))
	body.draw_set_transform(Vector2.ZERO)

func configure_act_paths(paths: Array[PackedVector2Array]) -> void:
	act_paths = paths
	act_corridor = true
	# This runs once before the player starts moving.
	for chunk in active_chunks.keys():
		var old: StaticBody2D = active_chunks[chunk]
		remove_child(old)
		old.queue_free()
	active_chunks.clear()
	tree_layouts.clear()
	_update_coverage()

func _blocked_for_act_tree(point: Vector2) -> bool:
	if not act_corridor:
		return false
	if point.distance_squared_to(Vector2(1320,272)) < 218.0*218.0:
		return true
	for id: StringName in JOURNEY.SITES:
		var center := JOURNEY.site(id)
		var radius := 320.0 if id == &"boss" else (230.0 if id == &"chapel" else (198.0 if id == &"watch" else 112.0))
		if point.distance_squared_to(center) < radius*radius:
			return true
	if Rect2(2940,-310,390,213).has_point(point) or Rect2(3365,226,202,146).has_point(point) or Rect2(5950,192,181,166).has_point(point):
		return true
	if (point.x > JOURNEY.DIVIDES[3]+40 and absf(point.y-_trail_y(point.x))<280.0) or point.x > JOURNEY.EXIT_X-140.0:
		return true
	for path in act_paths:
		for i in range(path.size() - 1):
			if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point, path[i], path[i+1])) < 1900.0:
				return true
	return false

func _tree_layout(chunk: Vector2i) -> Array[Vector3]:
	var random: = RandomNumberGenerator.new()
	random.seed = hash(chunk)
	var origin: = Vector2(chunk) * CHUNK_SIZE

	for index in range(64):
		random.randf()
		random.randf()
		random.randf_range(0.7, 3.1)
	var layout: Array[Vector3] = []
	var zone := JOURNEY.zone(origin.x+CHUNK_SIZE*0.5)
	var count := int([8,21,8,4,3][zone]) if act_corridor else 9
	for index in range(count):
		var point: = origin + Vector2(random.randf(), random.randf()) * CHUNK_SIZE
		if absf(point.y - _trail_y(point.x)) > 76.0 and point.length() > 150.0:
			var size := random.randf_range(15.0, 31.0)
			if not _blocked_for_act_tree(point):
				layout.append(Vector3(point.x, point.y, size))
	return layout


func _trunk_radius(size: float) -> float:
	return size * 0.31


func _trail_y(x: float) -> float:
	return JOURNEY.trail(x)
