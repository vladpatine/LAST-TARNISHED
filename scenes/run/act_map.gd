extends Node2D

const JOURNEY := preload("res://scenes/run/journey025.gd")
const ORDER := [&"start", &"junction", &"chapel", &"watch", &"ash", &"approach", &"boss"]
const TITLES := {
	&"start": "Лесная тропа",
	&"chapel": "Затопленная часовня",
	&"junction": "Перекрёсток",
	&"watch": "Старая сторожка",
	&"boss": "Могильный двор",
	&"ash": "Пепельный тракт",
	&"approach": "Дозорный огонь",
}
const CELL := 128
const CLIFF_STEP := 45
const INK := Color("#202729")
const STONE := Color("#646a62")
const PALE := Color("#9d9b82")
var player: Node2D
var forest: Node2D
var site_x := JOURNEY.SITES.duplicate()
var built_landmarks := true
var discovered: Dictionary = {}
var known_sites: Dictionary = {}
var loops: Array[PackedVector2Array] = []
var last_cell := Vector2i(-99999, -99999)
var left_bound := -280.0
var right_bound := 1940.0
var safe_band := 540.0
const PATH_TEXTURE := preload("res://assets/art/forest/path_v2.png")
var path_meshes: Array[ArrayMesh] = []
const CLIFF_ROCK := preload("res://assets/art/world026/long_rock.png")
const CLIFF_SHALE := preload("res://assets/art/world026/shale.png")
const CLIFF_TRUNK := preload("res://assets/art/world026/fallen_tree.png")
const CLIFF_ROOT := preload("res://assets/art/world026/dead_root.png")
const CLIFF_TEXTURE := preload("res://assets/art/forest/ground_v2.png")
const RIVER_INSTALL := preload("res://scenes/run/river026.gd")

func _cliff_edge(x: float, side: float) -> float:
	return side*(safe_band-10.0+sin(x*.015+side)*8.7+sin(x*.038+side*3.0)*7.1)

func _curved_cliff(side: float) -> void:
	var body := StaticBody2D.new()
	body.name = "NorthBedrock" if side<0.0 else "SouthBedrock"
	body.collision_layer = 2
	body.collision_mask = 0
	add_child(body)
	var lines := PackedVector2Array()
	var first := floori((left_bound-40.0)/CLIFF_STEP)*CLIFF_STEP
	var before := Vector2(float(first),_cliff_edge(float(first),side))
	for xx in range(first+CLIFF_STEP,ceili(right_bound)+90,CLIFF_STEP):
		var after := Vector2(float(xx),_cliff_edge(float(xx),side))
		lines.append_array(PackedVector2Array([before,after]))
		before = after
	var rock := ConcavePolygonShape2D.new()
	rock.segments = lines
	var hit := CollisionShape2D.new()
	hit.shape = rock
	body.add_child(hit)

func _cliff_stamp(art: Texture2D, at: Vector2, width: float, aim: float, shade: Color, mirror: bool) -> void:
	var height := width*float(art.get_height())/float(art.get_width())
	draw_set_transform(at,aim,Vector2(-1.0 if mirror else 1.0,1.0))
	draw_texture_rect(art,Rect2(Vector2(-width*.5,-height*.62),Vector2(width,height)),false,shade)
	draw_set_transform(Vector2.ZERO)

func _draw_cliffs() -> void:
	var half_screen := maxf(700.0,get_viewport_rect().size.x*.62)
	var camera := get_viewport().get_camera_2d()
	if is_instance_valid(camera):
		half_screen = maxf(half_screen,get_viewport_rect().size.x*.5/maxf(camera.zoom.x,.1)+210.0)
	var pivot := float(last_cell.x*CELL) if last_cell.x > -99990 else left_bound
	var left := maxf(left_bound-140.0,pivot-half_screen-280.0)
	var right := minf(right_bound+140.0,pivot+half_screen+360.0)
	if right<=left:
		return
	var river_x := RIVER_INSTALL.crossing_point().x
	var tile := float(CLIFF_TEXTURE.get_width())
	var anchored := floorf(left / tile)*tile
	var tile_end := ceilf(right / tile)*tile
	draw_texture_rect(CLIFF_TEXTURE,Rect2(anchored,-safe_band-400.0,tile_end-anchored,400.0),true,Color(.42,.49,.43,.63))
	draw_texture_rect(CLIFF_TEXTURE,Rect2(anchored,safe_band,tile_end-anchored,400.0),true,Color(.37,.45,.39,.61))
	var rng := RandomNumberGenerator.new()
	for side: float in [-1.0,1.0]:
		var face := PackedVector2Array()
		var chips := PackedVector2Array()
		var canopy := PackedVector2Array()
		for step: int in range(floori(left/CLIFF_STEP),ceili(right/CLIFF_STEP)+1):
			var x := float(step*CLIFF_STEP)
			var edge := _cliff_edge(x,side)
			rng.seed = step*8333+int(side)*5813
			var face_height := rng.randf_range(63,142)
			face.append(Vector2(x,edge-side*11.0))
			chips.append(Vector2(x+sin(x)*6.0,edge+side*(33.0+8.0*cos(x*.029))))
			canopy.append(Vector2(x,edge+side*face_height))
		for i in range(face.size()-1):
			var a := face[i]
			var b := face[i+1]
			var c := chips[i+1]
			var d := chips[i]
			var q := PackedVector2Array([a,b,c,d])
			var uv := PackedVector2Array()
			for vertex: Vector2 in q:
				uv.append((vertex+Vector2(248.0,0.0))/280.0)
			draw_polygon(q,PackedColorArray([Color(.33,.38,.33,.0),Color(.35,.39,.33,.0),Color(.39,.40,.35,.92),Color(.31,.35,.30,.91)]),uv,CLIFF_TEXTURE)
			var back := PackedVector2Array([d,c,canopy[i+1],canopy[i]])
			var rock_uv := PackedVector2Array()
			for vertex: Vector2 in back:
				rock_uv.append((vertex+Vector2(380.0,37.0))/240.0)
			draw_polygon(back,PackedColorArray([Color(.31,.35,.30,.91),Color(.39,.40,.35,.92),Color(.19,.25,.20,0.0),Color(.20,.26,.21,0.0)]),rock_uv,CLIFF_TEXTURE)
			if absf(a.x-river_x)<97.0:
				continue
			rng.seed = floori(a.x)*613 + int(side)*997
			var dims := rng.randf_range(61.0,116.0)
			var mid := a.lerp(d,rng.randf_range(.12,.46))+Vector2(rng.randf_range(-13.0,15.0),0.0)
			var key := cliff_key(a.x,side)
			var pick: Texture2D = [CLIFF_ROCK,CLIFF_SHALE,CLIFF_ROCK,CLIFF_TRUNK][posmod(key,4)]
			_cliff_stamp(pick,mid,dims,rng.randf_range(-.18,.18),Color(.72,.74,.64,.92),posmod(key,3)==0)
			if posmod(key,2)==0:
				_cliff_stamp(CLIFF_ROOT,mid+Vector2(-19.0,side*38.0),rng.randf_range(55.0,94.0),rng.randf_range(-.20,.20),Color(.52,.60,.48,.87),posmod(key,4)==0)
	for edge_x: float in [left_bound,right_bound]:
		if edge_x<left-100.0 or edge_x>right+100.0:
			continue
		var direction := -1.0 if edge_x==left_bound else 1.0
		for i in range(11):
			var y := -500.0+float(i)*99.0
			var x := edge_x+direction*(12.0+19.0*cos(float(i)*2.3))
			_cliff_stamp(CLIFF_ROCK,Vector2(x,y),130.0,.29+float(i%3)*.20,Color(.57,.65,.57,.96),i%2==0)
			_cliff_stamp(CLIFF_TRUNK,Vector2(x+direction*23.0,y-28.0),117.0,.56,Color(.46,.55,.46,.83),i%3==0)


static func cliff_key(x: float, side: float) -> int:
	return roundi(x/CLIFF_STEP) + (7 if side < 0.0 else 0)


func is_visually_hidden(point: Vector2) -> bool:
	if not is_instance_valid(player):
		return true
	var estimate := ((point-player.global_position)*Vector2(1.0,1.08)).length()
	if estimate < 365.0:
		return false
	var cell := Vector2i((point / float(CELL)).floor())
	return not discovered.has(cell)

func position_for(id: StringName) -> Vector2:
	var x: float = site_x.get(id, 0.0)
	return JOURNEY.site(id) if JOURNEY.SITES.has(id) else Vector2(x,JOURNEY.trail(x))

func _ready() -> void:
	left_bound = position_for(&"start").x - 240.0
	right_bound = JOURNEY.EXIT_X + 190.0
	loops = JOURNEY.routes()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_cache_paths()
	_curved_cliff(-1.0)
	_curved_cliff(1.0)
	_barrier(Vector2(left_bound - 20.0, 0.0), Vector2(40.0, safe_band * 2.0))
	_barrier(Vector2(right_bound + 20.0, 0.0), Vector2(40.0, safe_band * 2.0))
	if is_instance_valid(player):
		reveal_near(player.global_position)
		var fog := preload("res://scenes/run/fog026.gd").new()
		fog.hero = player
		add_child(fog)

func _loop(a: Vector2, b: Vector2, rise: float) -> PackedVector2Array:
	return PackedVector2Array([a, a.lerp(b, 0.20) + Vector2(0, rise * 0.7), a.lerp(b, 0.48) + Vector2(0, rise), a.lerp(b, 0.78) + Vector2(0, rise * 0.64), b])

func _barrier(center: Vector2, size: Vector2) -> void:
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

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var point := player.global_position
	var cell := Vector2i((point / float(CELL)).floor())
	if cell != last_cell:
		last_cell = cell
		reveal_near(point)

func reveal_near(point: Vector2, radius: int = 2) -> void:
	var cell := Vector2i((point / float(CELL)).floor())
	for x in range(cell.x - radius, cell.x + radius + 1):
		for y in range(cell.y - radius, cell.y + radius + 1):
			discovered[Vector2i(x, y)] = true
	for id in ORDER:
		if position_for(id).distance_to(point) <= float(radius + 1) * CELL:
			known_sites[id] = true
	queue_redraw()

func _draw() -> void:
	var palette := [Color(0.13,0.17,0.16,0.12), Color(0.21,0.16,0.12,0.13), Color(0.10,0.18,0.22,0.16), Color(0.12,0.18,0.15,0.15), Color(0.30,0.27,0.23,0.17)]
	var limits: Array = [left_bound]+JOURNEY.DIVIDES+[right_bound]
	for i in range(palette.size()):
		var start := float(limits[i])
		var end := float(limits[i+1])
		var ink: Color = palette[i]
		_banded_tint(start, start+65.0, Color(ink,0.0), ink)
		_banded_tint(start+65.0, end-65.0, ink, ink)
		_banded_tint(end-65.0, end, ink, Color(ink,0.0))
	var width := right_bound - left_bound
	draw_rect(Rect2(left_bound - 350, -safe_band - 200, width + 700, 200), Color("#171e20"))
	draw_rect(Rect2(left_bound - 350, safe_band, width + 700, 200), Color("#151f20"))
	draw_rect(Rect2(left_bound - 350, -safe_band, 350, safe_band * 2), Color("#171d20"))
	draw_rect(Rect2(right_bound, -safe_band, 350, safe_band * 2), Color("#171d20"))
	for mesh in path_meshes:
		draw_mesh(mesh,PATH_TEXTURE)
	_draw_cliffs()

func _cache_paths() -> void:
	for path in loops+JOURNEY.side_paths():
		var curve := Curve2D.new()
		for j in range(path.size()):
			var tangent := (path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)])*.18
			curve.add_point(path[j],-tangent,tangent)
		var len := curve.get_baked_length()
		var verts := PackedVector2Array()
		var uv := PackedVector2Array()
		var tint := PackedColorArray()
		var ix := PackedInt32Array()
		var segments := ceili(len/9.0)
		for row in range(segments+1):
			var px := minf(float(row)*9.0,len)
			var c := curve.sample_baked(px)
			var v := curve.sample_baked(minf(px+8.0,len))-curve.sample_baked(maxf(px-8.0,0.0))
			var lift := v.normalized().orthogonal()*(17.5+sin(px*.04)*3.25+sin(px*.07)*1.3)
			for s: float in [-1.0,-.52,0.0,.52,1.0]:
				verts.append(c+lift*s)
				uv.append(Vector2(px/384.0,(s+1.0)*.5))
				tint.append(Color(.83,.8,.75,0.0 if absf(s)>.9 else (.53 if s!=0.0 else .79)))
			if row>0:
				for col in range(4):
					var a := (row-1)*5+col
					var b := row*5+col
					ix.append_array(PackedInt32Array([a,b,a+1,b,b+1,a+1]))
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=verts
		data[Mesh.ARRAY_TEX_UV]=uv
		data[Mesh.ARRAY_COLOR]=tint
		data[Mesh.ARRAY_INDEX]=ix
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
		path_meshes.append(mesh)

func _banded_tint(left: float, right: float, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(left,-safe_band),Vector2(right,-safe_band),Vector2(right,safe_band),Vector2(left,safe_band)]),PackedColorArray([a,b,b,a]))

func _paint_fog_tile(tile: Vector2i) -> void:
	var at := Vector2(tile * CELL)
	var color := Color(0.07,0.09,0.11,0.34)
	var corners := [Vector2i(-1,-1),Vector2i(1,-1),Vector2i(1,1),Vector2i(-1,1)]
	var alpha := PackedColorArray()
	for corner: Vector2i in corners:
		var visible_edge := discovered.has(tile + Vector2i(corner.x,0)) or discovered.has(tile + Vector2i(0,corner.y)) or discovered.has(tile + corner)
		alpha.append(Color(color, 0.15 if visible_edge else 0.34))
	draw_polygon(PackedVector2Array([at,at+Vector2(CELL,0),at+Vector2(CELL,CELL),at+Vector2(0,CELL)]),alpha)

func _landmark(id: StringName, at: Vector2) -> void:
	var base := at + Vector2(0, -41)
	var color := PALE if known_sites.has(id) else STONE
	match id:
		&"start":
			draw_line(base + Vector2(-28, 0), base + Vector2(-28, -35), color, 4.0, true)
			draw_line(base + Vector2(-40, -28), base + Vector2(-12, -24), color, 5.0, true)
		&"chapel":
			# The existing playable chapel supplies its own actual facade and bell.
			draw_arc(base + Vector2(0, -9), 24.0, PI, TAU, 20, color, 3.0, true)
		&"junction":
			draw_line(base + Vector2(0, 4), base + Vector2(0, -44), color, 4.0, true)
			draw_line(base + Vector2(-21, -35), base + Vector2(17, -40), color, 5.0, true)
			draw_line(base + Vector2(-12, -21), base + Vector2(26, -15), color.darkened(0.30), 5.0, true)
		&"watch":
			draw_colored_polygon(PackedVector2Array([base + Vector2(-37, 4), base + Vector2(-30, -74), base + Vector2(26, -88), base + Vector2(41, 4)]), INK)
			draw_line(base + Vector2(-37, 5), base + Vector2(-23, -70), color, 8.0, true)
			draw_line(base + Vector2(40, 5), base + Vector2(21, -77), color, 8.0, true)
			draw_line(base + Vector2(-28, -68), base + Vector2(32, -78), color.darkened(0.18), 10.0, true)
			draw_line(base + Vector2(-34, -39), base + Vector2(31, -34), color.darkened(0.32), 7.0, true)
			for j in range(6):
				var y := -57.0 + j*9.0
				draw_line(base + Vector2(-23,y),base + Vector2(25,y-2),Color(0.30,0.27,0.22,0.7),2,true)
				draw_line(base + Vector2(-20,y+3),base + Vector2(16,y),Color(0.52,0.46,0.37,0.31),1,true)
			draw_line(base + Vector2(-27,-35),base + Vector2(23,-8),Color("#282522"),5,true)
		&"boss":
			for ring in range(10):
				draw_circle(base + Vector2(12,10), 96.0-ring*5.0, Color(0.56,0.52,0.43,0.025))
			for seed_index in range(65):
				var sand := Vector2.from_angle(seed_index*2.39)*sqrt(float(seed_index))*10
				draw_line(base + sand, base + sand + Vector2(4,-1), Color(0.61,0.57,0.47,0.13), 1,true)
			for j in range(7):
				var tomb := base + Vector2(j * 18.0 - 58.0, 8.0)
				var height := 21.0 + float((j * 19) % 27)
				draw_line(tomb, tomb + Vector2(3, -height), color.darkened(0.19), 8.0, true)
				draw_line(tomb + Vector2(-3, -height + 8), tomb + Vector2(10, -height + 7), color, 3.0, true)

