extends Node2D

const WEATHERED_WALL := preload("res://assets/art/world026/river_wall.png")
const REEDS := preload("res://assets/art/world026/cattails.png")
const SHORE := preload("res://assets/art/world026/shore_stone.png")
const ATLAS_PILLAR := preload("res://assets/art/world026/pillar.png")
const ATLAS_WALL := preload("res://assets/art/world026/wall_fragment.png")
const FACADE := preload("res://assets/art/world026/sanctuary.png")
const PILLAR := preload("res://assets/art/sanctuary/pillar_intact.svg")
const BROKEN := preload("res://assets/art/sanctuary/pillar_broken.svg")
const ALTAR := preload("res://assets/art/world026/watchfire.png")
const PEWS := preload("res://assets/art/sanctuary/sunk_pews.svg")
const BELL := preload("res://assets/art/sanctuary/bronze_bell.svg")
const WALL := preload("res://assets/art/sanctuary/fallen_wall.svg")
const ROPE := preload("res://assets/art/sanctuary/rope.svg")
const WATER_SHADER := preload("res://shaders/sanctuary_water.gdshader")
const GROUNDING := preload("res://scenes/run/landmark_ground027.gd")
const ALTAR_POINT := Vector2(-10,86)
const GARDEN_WALLS := [Vector2(-186,24),Vector2(-164,50),Vector2(-129,72),Vector2(119,61),Vector2(153,53),Vector2(180,34)]
const DEEP_CENTER := Vector2(101,-25)
const DEEP_RADII := Vector2(27,35)
const NAVE := Rect2(-109,-102,222,192)
const WATER := [
	Vector2(-123,6),Vector2(-102,-41),Vector2(-63,-58),Vector2(-15,-49),Vector2(14,-63),Vector2(49,-55),
	Vector2(72,-67),Vector2(106,-65),Vector2(130,-47),Vector2(139,-21),Vector2(132,14),Vector2(114,33),
	Vector2(91,29),Vector2(60,47),Vector2(55,70),Vector2(22,79),Vector2(-12,63),Vector2(-42,76),
	Vector2(-79,72),Vector2(-111,57),Vector2(-131,32)
]

var held := false:
	set(value):
		held = value
		if is_instance_valid(water):
			if water.material is ShaderMaterial:
				water.material.set_shader_parameter("sanctified", 1.0 if held else 0.0)
			else:
				water.modulate = Color(1.28,1.13,1.0) if held else Color.WHITE
		if is_instance_valid(lighting):
			lighting.queue_redraw()
var pulse_time := 0.0
var pulse_center := Vector2.ZERO
var capture_age := -1.0
var struck := false
var bell: AudioStreamPlayer
var water: Polygon2D
var lighting: Node2D
var details: Node2D
var ground_depth: Node2D
var ripple_layer: Node2D
var pendulum: Node2D
var facade: Sprite2D
var units: Array[Sprite2D] = []
var ripple_data: Array[Vector4] = []
var flicker_tick := 0.0
var water_outline := PackedVector2Array()

func _ready() -> void:
	_prepare_audio()
	ground_depth = Node2D.new()
	ground_depth.draw.connect(_contact_depth)
	add_child(ground_depth)
	lighting = Node2D.new()
	lighting.draw.connect(_paint_light)
	add_child(lighting)
	water = Polygon2D.new()
	water_outline = _round_shore(PackedVector2Array(WATER))
	water.polygon = water_outline
	if preload("res://scripts/mobile0311.gd").enabled():
		water.texture = preload("res://assets/art/world026/pool_mobile.png")
		var uv := PackedVector2Array()
		for vertex in water_outline:
			uv.append(vertex+water.texture.get_size()*0.5)
		water.uv = uv
	else:
		var paint := ShaderMaterial.new()
		paint.shader = WATER_SHADER
		paint.set_shader_parameter("stone_reflection", FACADE)
		paint.set_shader_parameter("sanctified", 1.0 if held else 0.0)
		water.material = paint
	add_child(water)
	details = Node2D.new()
	details.draw.connect(_paint_water_edges)
	add_child(details)
	# One solid three-quarter cutout from the project. Camera sees tower, roof, flank and stairs together.
	facade = _sprite(FACADE,Vector2(5,-100),Vector2(.55,.55),0)
	# The flooded nave is exterior scenery, not floor. The chapel encounter and altar
	# are in the processional court; the painted crypt door is visibly shut and solid.
	GROUNDING.masonry(self,[Vector2(-194,-46),Vector2(-168,-89),Vector2(-142,-117),Vector2(-104,-121),Vector2(-94,-83),Vector2(-113,-38),Vector2(-130,8),Vector2(-170,1),Vector2(-193,-14)],"WestFoundation")
	GROUNDING.masonry(self,[Vector2(-155,-116),Vector2(-82,-166),Vector2(-9,-177),Vector2(72,-170),Vector2(146,-161),Vector2(181,-120),Vector2(167,-72),Vector2(115,-65),Vector2(21,-93),Vector2(-59,-61),Vector2(-115,-58)],"RearFoundation")
	GROUNDING.masonry(self,[Vector2(93,-132),Vector2(143,-135),Vector2(168,-114),Vector2(180,-70),Vector2(208,-34),Vector2(189,-2),Vector2(147,18),Vector2(124,11),Vector2(116,-27),Vector2(73,-62)],"EastBellFoundation")
	GROUNDING.masonry(self,[Vector2(-121,-42),Vector2(-76,-54),Vector2(-38,-57),Vector2(21,-69),Vector2(73,-64),Vector2(124,-43),Vector2(133,13),Vector2(90,32),Vector2(61,30),Vector2(30,18),Vector2(-16,19),Vector2(-52,11),Vector2(-114,3)],"FloodedCryptFront")
	# Low crypt plinth and stone toes visible in the lower part of the atlas.
	# Do not close the processional courtyard below y=45.
	GROUNDING.masonry(self,[Vector2(-135,0),Vector2(-103,-7),Vector2(-74,-1),Vector2(-58,12),Vector2(-74,24),Vector2(-108,22),Vector2(-135,14)],"NaveButtressToe")
	GROUNDING.masonry(self,[Vector2(36,12),Vector2(76,16),Vector2(112,10),Vector2(144,1),Vector2(160,15),Vector2(145,30),Vector2(117,41),Vector2(80,42),Vector2(50,32)],"CryptStonePlinth")
	GROUNDING.masonry(self,[Vector2(-189,-22),Vector2(-158,-23),Vector2(-150,-9),Vector2(-151,7),Vector2(-172,11),Vector2(-195,1)],"WestLooseButtress")
	var relic_scale := 53.0/float(ALTAR.get_width())
	_sprite(ALTAR,Vector2(-10,58),Vector2.ONE*relic_scale,1).modulate = Color(.75,.71,.62,.94)
	_rect_body(Vector2(-10,65),Vector2(27,10))
	for i in range(GARDEN_WALLS.size()):
		var at: Vector2 = GARDEN_WALLS[i]
		var w := 62.0 if i==1 or i==4 else 47.0
		var stone := WEATHERED_WALL if i==1 or i==4 else ATLAS_WALL
		_ground_wall(stone,at,w,i%2==0)
	for entry in [
		[Vector2(-104,38),PILLAR,false],[Vector2(92,40),BROKEN,false],
		[Vector2(-85,57),BROKEN,true],[Vector2(80,57),PILLAR,true]
	]:
		var at: Vector2 = entry[0]
		var width := 29.0 if not entry[2] else 34.0
		var scalar := width/float(ATLAS_PILLAR.get_width())
		var item := _sprite(ATLAS_PILLAR,at+Vector2(0.0,-7.0),Vector2.ONE*scalar,12 if entry[2] else 1)
		item.flip_h = at.x > 0
		item.modulate = Color(.77,.80,.74,.91)
		_round_body(at,10.2)
		if entry[2]: units.append(item)
	for at in [Vector2(-169,74),Vector2(164,73)]:
		var wall_shape := _sprite(ATLAS_WALL,at+Vector2(0,-11),Vector2.ONE*.29,12)
		wall_shape.modulate = Color(.78,.82,.75,.91)
		wall_shape.flip_h = at.x > 0
		units.append(wall_shape)
		_rect_body(at,Vector2(44,10))
	_deep_body()
	pendulum = Node2D.new()
	pendulum.position = Vector2(111,-193)
	pendulum.scale = Vector2.ONE*.46
	pendulum.draw.connect(_paint_chain)
	add_child(pendulum)
	var toll := Sprite2D.new()
	toll.texture = BELL
	toll.position = Vector2(0,32)
	# Original art already includes its own bell: only expose the animated overlay while ringing.
	toll.visible = false
	pendulum.add_child(toll)
	ripple_layer = Node2D.new()
	ripple_layer.z_index = 10
	ripple_layer.draw.connect(_paint_ripples)
	add_child(ripple_layer)

func _ground_wall(art: Texture2D, foot: Vector2, w: float, mirrored: bool) -> void:
	var zoom := w/float(art.get_width())
	var item := _sprite(art,foot+Vector2(0,-float(art.get_height())*zoom*.30),Vector2.ONE*zoom,12)
	item.modulate = Color(.64,.70,.65,.91)
	item.flip_h = mirrored
	units.append(item)
	var x := w*.40
	GROUNDING.masonry(self,[foot+Vector2(-x,-6),foot+Vector2(-x*.7,-14),foot+Vector2(x*.8,-10),foot+Vector2(x,5),foot+Vector2(-x*.8,8)],"ProcessionalWall")

func _sprite(asset: Texture2D, at: Vector2, zoom: Vector2, layer := 0) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = asset
	item.position = at
	item.scale = zoom
	item.z_index = layer
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(item)
	return item

func _body(at: Vector2, shape: Shape2D) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = at
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)

func _rect_body(at: Vector2, extent: Vector2) -> void:
	var rect := RectangleShape2D.new()
	rect.size = extent
	_body(at,rect)

func _round_body(at: Vector2, radius: float) -> void:
	var circle := CircleShape2D.new()
	circle.radius = radius
	_body(at,circle)

func _round_shore(points: PackedVector2Array) -> PackedVector2Array:
	var current := points
	for iteration in range(2):
		var next := PackedVector2Array()
		for i in range(current.size()):
			var a := current[i]
			var b := current[(i+1)%current.size()]
			next.append(a.lerp(b,.26))
			next.append(a.lerp(b,.74))
		current = next
	return current

func _deep_outline() -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i in range(12):
		shape.append(Vector2.from_angle(TAU*float(i)/12.0)*DEEP_RADII)
	return shape

func _deep_body() -> void:
	var shape := ConvexPolygonShape2D.new()
	shape.points = _deep_outline()
	_body(DEEP_CENTER,shape)

func surface_at(world_point: Vector2) -> StringName:
	var at := to_local(world_point)
	if Geometry2D.is_point_in_polygon(at,water_outline if not water_outline.is_empty() else PackedVector2Array(WATER)):
		return &"water"
	if NAVE.has_point(at) or Rect2(-152,40,304,56).has_point(at):
		return &"wet_stone" if Geometry2D.get_closest_point_to_segment(at,Vector2(-90,31),Vector2(100,30)).distance_to(at) < 46.0 else &"stone"
	return &""

func walk_multiplier(world_point: Vector2) -> float:
	return 0.84 if surface_at(world_point) == &"water" else 1.0

func interior_amount(world_point: Vector2) -> float:
	var p := to_local(world_point)
	return (1.0-smoothstep(75.0,141.0,absf(p.x))) * (1.0-smoothstep(49.0,111.0,p.y)) * smoothstep(-170.0,-108.0,p.y)

func capture_point() -> Vector2:
	return to_global(ALTAR_POINT)

func enter_capture() -> void:
	held = true
	capture_age = 0.0
	struck = false
	var listeners := get_tree().get_nodes_in_group("act_acoustics")
	if not listeners.is_empty():
		get_tree().call_group("act_acoustics","sanctuary_capture",capture_point())

func ring(at: Vector2) -> void:
	bell.play()
	pulse_center = to_local(at)
	pulse_time = 0.48
	ripple_layer.queue_redraw()

func foot_contact(at: Vector2, strength := 1.0) -> void:
	if surface_at(at) != &"water":
		return
	var p := to_local(at)
	if ripple_data.size() >= 24:
		ripple_data.pop_front()
	ripple_data.append(Vector4(p.x,p.y,0.0,clampf(strength,0.15,1.3)))
	ripple_layer.queue_redraw()

func _process(dt: float) -> void:
	if capture_age >= 0.0:
		capture_age += dt
		if not struck and capture_age >= 0.42:
			struck = true
			if get_tree().get_nodes_in_group("act_acoustics").is_empty():
				bell.play()
			pulse_center = ALTAR_POINT
			pulse_time = 0.48
			foot_contact(capture_point(),1.3)
		pendulum.get_child(0).visible = true
		pendulum.rotation = 0.04 * sin(capture_age*19.0) if not struck else sin((capture_age-0.42)*9.0)*0.47*exp(-1.0*(capture_age-0.42))
		pendulum.queue_redraw()
		if capture_age >= 3.1:
			capture_age = -1.0
			pendulum.rotation = 0.0
			pendulum.get_child(0).visible = false
	if pulse_time > 0.0 or not ripple_data.is_empty():
		pulse_time = maxf(0.0,pulse_time-dt)
		for i in range(ripple_data.size()-1,-1,-1):
			ripple_data[i].z += dt
			if ripple_data[i].z > 0.66:
				ripple_data.remove_at(i)
		ripple_layer.queue_redraw()
	_fade_architecture(dt)
	if held:
		flicker_tick = fmod(flicker_tick+dt,1000.0)
		if Engine.get_process_frames() % 4 == 0:
			lighting.queue_redraw()

func _fade_architecture(dt: float) -> void:
	var game := get_parent().get_parent()
	if not is_instance_valid(game) or not game.has_method("_road_point"):
		return
	var hero: Node2D = game.get("player")
	if not is_instance_valid(hero):
		return
	var distance := hero.global_position.distance_to(global_position)
	var camera := hero.get_node_or_null("Camera2D") as Camera2D
	if is_instance_valid(camera):
		var lift := -65.0 * (1.0-smoothstep(110.0,360.0,distance))
		camera.offset.y = move_toward(camera.offset.y,lift,dt*145.0)
	if distance > 700.0:
		return
	var local_feet := to_local(hero.global_position)
	# Roof masks only the rear ledge; below the exterior steps the actor is in front.
	var behind := Rect2(-196,-242,397,119).has_point(local_feet)
	facade.z_index = 10 if behind else 0
	facade.modulate.a = move_toward(facade.modulate.a,.47 if behind else 1.0,dt*6.4)
	var points := PackedVector2Array([hero.global_position])
	for target in get_tree().get_nodes_in_group("attack_targets"):
		if is_instance_valid(target) and target is Node2D and target.global_position.distance_squared_to(global_position) < 56000.0:
			points.append(target.global_position)
	var maybe: Variant = game.get("loot")
	if is_instance_valid(maybe) and maybe.has_method("visible_drop_positions"):
		points.append_array(maybe.call("visible_drop_positions"))
	for item in units:
		var footprint := item.texture.get_size() * item.scale
		var curtain := Rect2(item.global_position-footprint*.55,footprint*1.10)
		var shade := 1.0
		for point in points:
			if curtain.has_point(point):
				shade = 0.28
				break
		item.modulate.a = move_toward(item.modulate.a,shade,dt*6.4)

func _contact_depth() -> void:
	GROUNDING.footbed(ground_depth,Vector2(13,-45),Vector2(256,196),Color("#636c5d"),3550)
	GROUNDING.court(ground_depth,Vector2(-12,66),Vector2(193,107),Color("#6d7163"),3551)
	GROUNDING.apron(ground_depth,Vector2(-10,40),Vector2(-20,143),89.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 201108
	for i in range(17):
		var side := -1.0 if i%2==0 else 1.0
		var at := Vector2(side*rng.randf_range(79.0,219.0),rng.randf_range(18.0,98.0))
		GROUNDING.wall_stamp(ground_depth,REEDS if i%3!=0 else SHORE,at,rng.randf_range(12.0,29.0),Color(.59,.66,.55,rng.randf_range(.49,.69)),side>0)

	for at in [Vector2(-64,-103),Vector2(69,-104),Vector2(-73,-40),Vector2(68,-48),Vector2(-71,46),Vector2(74,53),Vector2(-101,90),Vector2(99,98)]:
		ground_depth.draw_set_transform(at+Vector2(7,3),.22,Vector2(1.0,.51))
		for i in range(6):
			ground_depth.draw_circle(Vector2.ZERO,25.0-float(i)*2.5,Color(0.027,.054,.057,.097))
	ground_depth.draw_set_transform(Vector2.ZERO)
func _paint_light() -> void:
	if held:
		var shimmer := .76+.18*sin(flicker_tick*10.1)+.06*sin(flicker_tick*22.7)
		for i in range(8):
			lighting.draw_circle(ALTAR_POINT+Vector2(-6,-16),54.0-float(i)*6.0,Color(0.89,.43,.15,0.028*shimmer))
			lighting.draw_circle(ALTAR_POINT+Vector2(10,-18),45.0-float(i)*5.0,Color(0.87,.5,.16,0.022*shimmer))

func _paint_water_edges() -> void:
	GROUNDING.soft_patch(details,GROUNDING.TERRAIN,Vector2(-118.0,27.0),Vector2(48.0,27.0),Color("#344641"),.31,519,112.0)


func _paint_chain() -> void:
	var length := 13.0+1.6*sin(capture_age*19.0) if capture_age >= 0.0 and not struck else 16.0
	for i in range(5):
		var y := (length/4.0)*float(i)
		pendulum.draw_arc(Vector2(0,y),2.4,0.0,TAU,12,Color("#6c756e") if i%2==0 else Color("#383e39"),1.1,true)

func _paint_ripples() -> void:
	for drop in ripple_data:
		var life := drop.z/.66
		var radius := 4.0 + 30.0*life*drop.w
		ripple_layer.draw_set_transform(Vector2(drop.x,drop.y),0,Vector2(1,.58))
		ripple_layer.draw_arc(Vector2.ZERO,radius,0,TAU,25,Color(.5,.72,.72,(1-life)*.44),1.0,true)
		if life < .28:
			for i in range(4):
				var d := Vector2.from_angle(i*1.7) * (3.0+22.0*life)
				ripple_layer.draw_circle(d,1.0,Color(.56,.72,.69,.54-life))
	ripple_layer.draw_set_transform(Vector2.ZERO)
	if pulse_time > 0.0:
		var fade := pulse_time/.48
		ripple_layer.draw_arc(pulse_center,155.0,0,TAU,72,Color(.72,.79,.62,fade*.55),1.4,true)
		ripple_layer.draw_arc(pulse_center,lerpf(12.0,155.0,1.0-fade),0,TAU,72,Color(.72,.79,.62,fade),2.3,true)

func _prepare_audio() -> void:
	bell = AudioStreamPlayer.new()
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(tone.mix_rate * 2)
	for i in range(tone.mix_rate):
		var t := float(i) / tone.mix_rate
		var strike := minf(1.0,t*290.0)
		var partial := .54*sin(TAU*117.0*t)*exp(-3.6*t) + .29*sin(TAU*279.0*t)*exp(-6.2*t) + .16*sin(TAU*488.0*t)*exp(-11.0*t)
		samples.encode_s16(i*2,roundi(partial*strike*(1.0-t)*27500.0))
	tone.data = samples
	bell.stream = tone
	bell.volume_db = -13
	if AudioServer.get_bus_index(&"ActEffects") != -1:
		bell.bus = &"ActEffects"
	add_child(bell)
