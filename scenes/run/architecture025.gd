extends Node2D
## Detached landmark: ground shadow, collidable foundations, and fadeable superstructure.
const OUTPOST := preload("res://assets/art/world026/outpost.png")
const GATE := preload("res://assets/art/world026/grave_arch.png")
const PILLAR := preload("res://assets/art/world026/pillar.png")
const WALL := preload("res://assets/art/world026/wall_fragment.png")
const STAKE := preload("res://assets/art/world026/dead_root.png")
const SHALE := preload("res://assets/art/world026/long_rock.png")
const FIRE := preload("res://assets/art/world026/watchfire.png")
const MAUSOLEUM_WALL := preload("res://assets/art/world026/river_wall.png")
const CAIRN := preload("res://assets/art/world026/shale.png")
const CUT_EDGE := preload("res://shaders/masonry_edge029.gdshader")
const BONES := preload("res://assets/art/world026/bones.png")
const BRAZIERS := [Vector2(-103,-69),Vector2(-82,73),Vector2(82,-71),Vector2(91,96)]
const WATCH_PERIMETER := [Vector2(-193,17),Vector2(-163,51),Vector2(-140,84),Vector2(103,58),Vector2(151,76),Vector2(181,36)]
const GROUNDING := preload("res://scenes/run/landmark_ground027.gd")
var kind: StringName = &"watch"
var hero: Node2D
var loot: Node2D
var overhead: Array[Node2D] = []
var masks: Array[Rect2] = []
var edge_material := ShaderMaterial.new()

func _ready() -> void:
	if not preload("res://scripts/mobile0311.gd").enabled(): edge_material.shader = CUT_EDGE
	if kind == &"gate":
		_gatehouse()
	else:
		GROUNDING.masonry(self,[Vector2(-65,-103),Vector2(-48,-136),Vector2(20,-143),Vector2(48,-112),Vector2(44,-71),Vector2(29,-55),Vector2(-42,-47),Vector2(-63,-66)],"TowerAndPalisade")
		GROUNDING.masonry(self,[Vector2(76,-97),Vector2(103,-95),Vector2(121,-64),Vector2(122,-32),Vector2(106,-11),Vector2(85,-20),Vector2(70,-33),Vector2(80,-46)],"EastPalisade")
		GROUNDING.masonry(self,[Vector2(-124,-48),Vector2(-103,-78),Vector2(-68,-83),Vector2(-40,-58),Vector2(-27,-34),Vector2(7,-23),Vector2(-11,-15),Vector2(-35,-11),Vector2(-49,-8),Vector2(-97,-6),Vector2(-120,-18)],"RockCellar")
		for i in range(WATCH_PERIMETER.size()):
			var at: Vector2 = WATCH_PERIMETER[i]
			var w := 51.0 if i==1 or i==4 else 43.0
			GROUNDING.masonry(self,[at+Vector2(-w*.36,-8),at+Vector2(w*.27,-10),at+Vector2(w*.41,4),at+Vector2(-w*.26,7)],"WatchBerm")
		# Contact polygons follow the painted stone toe and post bases, not the rectangular cutout.
		GROUNDING.masonry(self,[Vector2(-124,-46),Vector2(-106,-66),Vector2(-83,-71),Vector2(-72,-55),Vector2(-89,-31),Vector2(-111,-29)],"WatchWestBedrock")
		GROUNDING.masonry(self,[Vector2(-54,-19),Vector2(-26,-26),Vector2(-1,-24),Vector2(10,-14),Vector2(-7,-6),Vector2(-42,-1),Vector2(-58,-8)],"CellarStairCheek")
		GROUNDING.masonry(self,[Vector2(79,-43),Vector2(101,-60),Vector2(122,-53),Vector2(131,-34),Vector2(115,-23),Vector2(91,-20)],"WatchRightStockade")
		_rect(Vector2(34,-66),Vector2(28,17))
		_rect(Vector2(108,44),Vector2(22,15))
		# The court and the path through the gap remain walkable.
		overhead.append(_object(OUTPOST,Vector2(12,-101),286.0,0))
		masks.append(Rect2(-129,-221,258,94))

func _gatehouse() -> void:
	# Ground/near-face coordinates are also the physical footprints. The stone
	# wraps around the passage; the masonry never spans its clear middle lane.
	var hills: Array[Vector3] = [
		Vector3(-159,-180,142),Vector3(-74,-176,151),Vector3(22,-227,172),Vector3(126,-184,157),Vector3(205,-229,168),
		Vector3(-91,168,116),Vector3(-18,191,143),Vector3(78,187,149),Vector3(162,211,157),Vector3(228,179,142)]
	for i in range(hills.size()):
		var h := hills[i]
		var at := Vector2(h.x,h.y)
		_anchored(SHALE,at,h.z,0,Color(.60,.61,.51,.98),i%2==0)
		_anchored(STAKE,at+Vector2(12,-11),h.z*.57,0,Color(.53,.55,.44,.96),i%2!=0)
		var w := h.z*.39
		GROUNDING.masonry(self,[at+Vector2(-w,-14),at+Vector2(-w*.46,-35),at+Vector2(w*.66,-32),at+Vector2(w,5),at+Vector2(w*.65,19),at+Vector2(-w*.68,17)],"EmbeddedBluff")
	# Dark stone returns tie the two sides into the burial mound.
	for e: Array in [
		[Vector2(-87,-120),148.0,false], [Vector2(34,-143),164.0,false], [Vector2(122,-124),146.0,true], [Vector2(194,-129),106.0,false],
		[Vector2(6,134),133.0,true], [Vector2(119,147),139.0,true], [Vector2(190,123),121.0,false]
	]:
		var at: Vector2 = e[0]
		var wide: float = e[1]
		var flipped: bool = e[2]
		_anchored(WALL if at.y>0.0 else MAUSOLEUM_WALL,at,wide,1,Color(.69,.71,.60,.99),flipped)
		_anchored(CAIRN,at+Vector2(18,4),wide*.50,1,Color(.55,.57,.46,.96),not flipped)
		GROUNDING.masonry(self,[at+Vector2(-wide*.38,-15),at+Vector2(-wide*.21,-30),at+Vector2(wide*.36,-25),at+Vector2(wide*.40,4),at+Vector2(wide*.13,14),at+Vector2(-wide*.34,8)],"GatehouseWall")
	# The lower arch footprint is out of the middle aisle. The rest of this
	# large painted sprite is overhead, only softly fading while one crosses.
	GROUNDING.masonry(self,[Vector2(-49,-79),Vector2(-40,-109),Vector2(25,-118),Vector2(61,-94),Vector2(56,-63),Vector2(26,-49),Vector2(-28,-48)],"NorthPier")
	GROUNDING.masonry(self,[Vector2(-48,53),Vector2(-20,39),Vector2(31,43),Vector2(60,61),Vector2(49,99),Vector2(-23,107),Vector2(-44,87)],"SouthPier")
	overhead.append(_anchored(GATE,Vector2(1,50),249.0,11,Color(.89,.90,.81),false))
	masks.append(Rect2(-119,-139,238,184))
	overhead.append(_anchored(PILLAR,Vector2(-23,77),118.0,12,Color(.76,.78,.65),false))
	masks.append(Rect2(-77,-45,140,109))
	_anchored(PILLAR,Vector2(48,-72),125.0,1,Color(.71,.74,.61),true)
	_anchored(PILLAR,Vector2(-125,-94),104.0,1,Color(.63,.65,.54),false)
	_rect(Vector2(-125,-86),Vector2(51,26))
	_rect(Vector2(46,-65),Vector2(50,20))
	for i in range(BRAZIERS.size()):
		var at: Vector2 = BRAZIERS[i]
		_anchored(FIRE,at,57.0 if i<2 else 47.0,1,Color(.82,.75,.59),i%2==0)
		var radius := 13.0 if i<2 else 10.0
		_rect(at+Vector2(0,3),Vector2(radius*2.0,15.0))

func _anchored(tex: Texture2D, foot: Vector2, width: float, layer: int, dye: Color, flip: bool) -> Sprite2D:
	var h := width * float(tex.get_height()) / float(tex.get_width())
	var sprite := _object(tex,foot+Vector2(0,-h*.34),width,layer)
	sprite.modulate = dye
	if edge_material.shader != null: sprite.material = edge_material
	sprite.flip_h = flip
	return sprite

func _object(tex: Texture2D, at: Vector2, width: float, z: int) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = tex
	item.position = at
	item.scale = Vector2.ONE*(width/float(tex.get_width()))
	item.z_index = z
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(item)
	return item

func _rect(at: Vector2, dimensions: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = at
	var c := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = dimensions
	c.shape = rect
	body.add_child(c)
	add_child(body)

func _process(delta: float) -> void:
	if not is_instance_valid(hero):
		return
	if hero.global_position.distance_squared_to(global_position) > 270000:
		return
	var pts := PackedVector2Array([to_local(hero.global_position)])
	for foe in get_tree().get_nodes_in_group("attack_targets"):
		if is_instance_valid(foe) and foe is Node2D and foe.global_position.distance_squared_to(global_position) < 42000.0:
			pts.append(to_local(foe.global_position))
	if is_instance_valid(loot) and loot.has_method("visible_drop_positions"):
		for p: Vector2 in loot.visible_drop_positions():
			if p.distance_squared_to(global_position) < 50000:
				pts.append(to_local(p))
	for i in range(overhead.size()):
		var goal := 1.0
		for pt in pts:
			if masks[i].has_point(pt):
				goal = .38 if kind == &"gate" else .48
				break
		if kind == &"watch":
			overhead[i].z_index = 11 if masks[i].has_point(pts[0]) else 0
		overhead[i].modulate.a = move_toward(overhead[i].modulate.a,goal,delta*5.1)

func _draw() -> void:
	if kind == &"gate":
		GROUNDING.footbed(self,Vector2(0,14),Vector2(288.0,200.0),Color("#616154"),929529)
		GROUNDING.court(self,Vector2(-40,5),Vector2(173,92),Color("#776b58"),929529,false)
		GROUNDING.soft_patch(self,GROUNDING.TERRAIN,Vector2(8,-11),Vector2(104,71),Color("#282723"),.68,9743,210.0)
		GROUNDING.apron(self,Vector2(-204,3),Vector2(96,0),116.0)
		for i in range(BRAZIERS.size()):
			var at: Vector2 = BRAZIERS[i]
			_stamp(at,Vector2(53,24),Color("#774826"))
			GROUNDING.wall_stamp(self,BONES,at+Vector2((-39 if i%2==0 else -25),21),30.0+i*2.0,Color(.63,.60,.47,.87),i%2==1)
		for i in range(12):
			var p := Vector2(-175.0+float((i*47)%310),float(42+i%4*11)*(1.0 if i%2==0 else -1.0))
			GROUNDING.wall_stamp(self,CAIRN if i%3!=0 else BONES,p,15.0+float(i%5)*4.0,Color(.52,.54,.44,.83),i%2==1)

	else:
		GROUNDING.footbed(self,Vector2(3,-35),Vector2(223.0,152.0),Color("#83755d"),4880)
		GROUNDING.court(self,Vector2(23,46),Vector2(157,97),Color("#80725d"),4881,false)
		GROUNDING.apron(self,Vector2(44,10),Vector2(-7,111),104.0)
		for i in range(WATCH_PERIMETER.size()):
			var at: Vector2 = WATCH_PERIMETER[i]
			var art := STAKE if i%3==0 else SHALE
			GROUNDING.wall_stamp(self,art,at,52.0+float(i%3)*8.0,Color(.65,.66,.55,.94),i%2==0)
		GROUNDING.wall_stamp(self,FIRE,Vector2(108,44),66.0,Color(.77,.75,.62,.92),false)
		for i in range(9):
			var at := Vector2(-177+float(i)*12.0,74.0+sin(float(i)*.41)*37.0)
			GROUNDING.wall_stamp(self,STAKE,at,19.0+float(i%3)*3.0,Color(.58,.59,.50,.82),i%2==0)
		_stamp(Vector2(16,-65),Vector2(103,52),Color("#111614"))
		_stamp(Vector2(-91,-41),Vector2(51,32),Color("#171912"))

func _stamp(at: Vector2, radii: Vector2, ink: Color) -> void:
	draw_set_transform(at,0.16,Vector2(1,radii.y/radii.x))
	for i in range(9):
		draw_circle(Vector2.ZERO,radii.x*(1.0-.077*i),Color(ink,.075))
	draw_set_transform(Vector2.ZERO)
