extends Node2D
const SHALE := preload("res://assets/art/world026/shale.png")
const LONG_ROCK := preload("res://assets/art/world026/long_rock.png")
const SHORE_ROCK := preload("res://assets/art/world026/shore_stone.png")
const PILLAR := preload("res://assets/art/world026/pillar.png")
const ARCH := preload("res://assets/art/world026/broken_arch.png")
const WALL := preload("res://assets/art/world026/wall_fragment.png")
const SLUICE_ART := preload("res://assets/art/world026/sluice.png")
const RUIN_WALL := preload("res://assets/art/world026/river_wall.png")
const REEDS := preload("res://assets/art/world026/cattails.png")
const BONES := preload("res://assets/art/world026/bones.png")
const CRYPT := preload("res://assets/art/world026/crypt.png")
const GRAVE_ARCH := preload("res://assets/art/world026/grave_arch.png")
const G := preload("res://scenes/run/landmark_ground027.gd")
const BEDROCK_X := 9847.0
const ROOT := preload("res://assets/art/world026/dead_root.png")
const TRUNK := preload("res://assets/art/world026/fallen_tree.png")
const J := preload("res://scenes/run/journey025.gd")
var run: Node
var posts := {}
var embers: Node2D
var _look := -10000

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_gorge_footings()
	_court_footings()
	for id in [&"start",&"chapel",&"watch",&"approach"]:
		posts[id] = J.site(id)
	embers = preload("res://scenes/run/act_embers.gd").new()
	var positions: Array[Vector2] = [posts[&"start"]+Vector2(-69,-72), posts[&"watch"]+Vector2(28,-63), posts[&"approach"]+Vector2(-46,-72)]
	embers.positions = positions
	add_child(embers)
	queue_redraw()

# A real bedrock cut, not a gate state: the road remains open. Only the
# visible high rubble shoulders have collision. Act completion is still a quest condition.
func _gorge_footings() -> void:
	for side in [-1.0,1.0]:
		var pile := _gorge_profile(side)
		var hull: Array[Vector2] = []
		for i in range(pile.size()):
			var p := pile[i]
			hull.append(p+Vector2(-43.0-6.0*sin(i*1.9),0.0))
		for i in range(pile.size()-1,-1,-1):
			var p := pile[i]
			hull.append(p+Vector2(38.0+9.0*cos(i*1.1),0.0))
		G.masonry(self,hull,"ExitNorthRock" if side<0 else "ExitSouthRock")

func _gorge_profile(side: float) -> PackedVector2Array:
	var mid := J.trail(BEDROCK_X)
	var bank := -555.0 if side < 0 else 554.0
	var result := PackedVector2Array()
	for i in range(13):
		var y := lerpf(mid+side*64.0,bank,float(i)/12.0)
		var px := BEDROCK_X+sin(i*.82+side)*22.0+sin(i*2.31)*13.0
		result.append(Vector2(px,y))
	return result

func _court_footings() -> void:
	var at := J.site(&"boss")
	G.masonry(self,[at+Vector2(-239,-159),at+Vector2(-156,-177),at+Vector2(-53,-155),at+Vector2(64,-169),at+Vector2(171,-149),at+Vector2(230,-163),at+Vector2(229,-131),at+Vector2(145,-119),at+Vector2(-59,-121),at+Vector2(-164,-112),at+Vector2(-227,-130)],"BarrowNorthMasonry")
	# Separate lintel returns sit away from the combat lane. The four painted grave
	# rise points in the arena are left open for summoning and evasion.
	for offset in [Vector2(-206,-62),Vector2(209,-52)]:
		var toe: Vector2 = at+offset
		G.masonry(self,[toe+Vector2(-21,-11),toe+Vector2(13,-13),toe+Vector2(20,-5),toe+Vector2(16,8),toe+Vector2(-17,10)],"BarrowOuterGravepostWest" if toe.x<at.x else "BarrowOuterGravepostEast")
	for offset in [Vector2(-173,107),Vector2(171,115)]:
		var side: Vector2 = at+offset
		G.masonry(self,[side+Vector2(-42,-16),side+Vector2(30,-19),side+Vector2(44,-6),side+Vector2(37,12),side+Vector2(-27,11)],"BarrowSideWall")

func _process(_dt: float) -> void:
	var focus := floori(run.player.global_position.x/440.0)
	if focus != _look:
		_look = focus
		queue_redraw()

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	var from_x: int = (_look-2)*440
	var to_x: int = (_look+3)*440
	for x in scenery_samples(from_x,to_x):
		rng.seed = x+6731
		var zone := J.zone(x)
		var y := J.trail(x)
		var at := Vector2(x, y)
		match zone:
			0:
				for i in range(3):
					var dirt := at+Vector2(rng.randf_range(-15,15),rng.randf_range(-120,120))
					draw_line(dirt,dirt+Vector2(8.0,2.0),Color(0.51,0.41,0.24,0.15),1.2,true)
			1:
				# Uneven leaf litter and grounded masonry, not repeated angular marks.
				if int(x/26.0)%3==1:
					var outer := at+Vector2(rng.randf_range(-12,12),rng.randf_range(86,200)*(-1.0 if rng.randf()<.5 else 1.0))
					_stamp(SHORE_ROCK,outer,rng.randf_range(22.0,42.0),Color(.58,.62,.54,.82))
			2:
				if int(x/26.0)%4==1:
					for side: float in [-1.0,1.0]:
						var muddy := at+Vector2(rng.randf_range(-22,22),rng.randf_range(85,225)*side)
						_stamp(REEDS,muddy,rng.randf_range(23.0,44.0),Color(.64,.72,.62,.78),side<0.0)
			3:
				for i in range(5):
					var ash := at+Vector2(rng.randf_range(-24,24),rng.randf_range(-400,400))
					draw_line(ash,ash+Vector2(rng.randf_range(7,26),3),Color(0.75,0.62,0.47,rng.randf_range(0.05,0.23)),rng.randf_range(1,3),true)
					if i < 2 and absf(ash.y-y)>65: _stone(ash,6.0,5.0,Color("#43413c"))
			4:
				var yard: Vector2 = J.site(&"boss")
				if absf(x-yard.x)<214.0 or int(x/26.0)%3==0: continue
				for side: float in [-1.0,1.0]:
					var grave := at+Vector2(rng.randf_range(-13,13),rng.randf_range(132,263)*side)
					var worn := Color(.71,.74,.67,.87)
					_stamp(PILLAR,grave,rng.randf_range(28,53),worn,side<0.0)
					_stamp(BONES,grave+Vector2(-20,7),rng.randf_range(21,37),Color(.66,.64,.51,.83))
	_barrow_approaches(from_x,to_x)
	_burial_court(from_x,to_x)
	for x: float in [820.0,1975.0,2690.0,3070.0,4220.0,5290.0,5950.0,6480.0,J.site(&"approach").x-110.0]:
		if x < from_x-150 or x > to_x+150: continue
		var at := Vector2(x,J.trail(x))
		_stone(at+Vector2(-7,-52),9,24,Color("#65665b"))
		_stone(at+Vector2(7,51),8,13,Color("#5a605a"))
	if BEDROCK_X > from_x-220 and BEDROCK_X < to_x+220:
		_draw_gorge()
	var overlook := J.site(&"approach") + Vector2(-140,-120)
	if absf(overlook.x-float(_look)*440.0)<1350.0:
		# Dark textured scree joins the old stone lookout to the slope.
		G.soft_patch(self,G.TERRAIN,overlook,Vector2(225,81),Color("#625d50"),.44,91342,307.0)
		_reliquary(overlook+Vector2(-48,22),2)
	for i in range(3):
		var point := [Vector2(2280,-224),Vector2(3485,310),Vector2(6030,351)][i] as Vector2
		if point.x >= from_x and point.x <= to_x:
			_reliquary(point,i)

static func scenery_samples(lo: int, hi: int) -> Array[int]:
	var result: Array[int] = []
	for i in range(ceili(float(maxi(lo,-250))/26.0),floori(float(mini(hi,ceili(J.EXIT_X)+240))/26.0)+1):
		result.append(i*26)
	return result

func _stamp(art: Texture2D, at: Vector2, width: float, ink := Color.WHITE, mirrored := false) -> void:
	var h := width*float(art.get_height())/float(art.get_width())
	draw_set_transform(at,0.0,Vector2(-1.0 if mirrored else 1.0,1.0))
	draw_texture_rect(art,Rect2(Vector2(-width*.50,-h*.83),Vector2(width,h)),false,ink)
	draw_set_transform(Vector2.ZERO)

func _stone(at: Vector2,w: float,h: float,c: Color) -> void:
	var choose := posmod(int(at.x*.56+at.y*1.69),3)
	var art: Texture2D = [SHALE,LONG_ROCK,SHORE_ROCK][choose]
	var dim := maxf(w*2.75,h*1.30)
	var tint := c.lightened(.43)
	draw_set_transform(at+Vector2(2,2),0.15,Vector2(1,.45))
	draw_circle(Vector2.ZERO,dim*.43,Color(.025,.034,.03,.34))
	draw_set_transform(Vector2.ZERO)
	_stamp(art,at,dim,tint,choose==2)

func _barrow_approaches(from_x: float, to_x: float) -> void:
	if to_x < 8700.0 or from_x > 9430.0:
		return
	var paths := J.barrow_approaches()
	for side in range(paths.size()):
		var path: PackedVector2Array = paths[side]
		var ink := Color("#a48163") if side == 0 else Color("#80928b")
		for i in range(1,path.size()-1):
			var here := path[i]
			var h := path[i+1] - path[i-1]
			var n := h.normalized().orthogonal()
			var edge := here + n * (-39.0 if side == 0 else 40.0)
			if edge.x < from_x-170 or edge.x > to_x+170:
				continue
			for stone in range(4):
				var chip := edge + h.normalized()*(float(stone)*12.0-16.0)+n*float(stone%2)*8.0
				_stamp(SHALE,chip,19.0+float(stone%3)*5.0,ink.darkened(.13),stone%2==0)
			if side == 0:
				_stamp(ARCH if i%2==0 else PILLAR,edge,69.0 if i%2==0 else 48.0,ink,i%2==0)
				_stamp(LONG_ROCK,edge+Vector2(-19,9),44.0,ink.darkened(.16))
			else:
				_stamp(PILLAR,edge-Vector2(12,0),54.0,ink,i%2==1)
				_stamp(BONES,edge+Vector2(13,2),32.0,ink.darkened(.04))
				_stamp(SHORE_ROCK,edge+Vector2(23,6),37.0,ink.darkened(.13),i%2==1)

func _burial_court(from_x: float, to_x: float) -> void:
	var at: Vector2 = J.site(&"boss")
	if at.x<from_x-400 or at.x>to_x+400: return
	var stone_ring := PackedVector2Array()
	for i in range(53):
		var a := float(i)*TAU/52.0
		var crack := 1.0+.020*sin(a*11.0)+.016*cos(a*27.0)
		stone_ring.append(at+Vector2(cos(a)*233.0,sin(a)*166.0)*crack)
	# Worn earth blends to the old grass instead of outlining a spell-sized circle.
	var colors := PackedColorArray()
	var ground_points := PackedVector2Array()
	var center := Color(.23,.23,.17,.31)
	var rim := Color(.22,.23,.16,0.0)
	for i in range(stone_ring.size()-1):
		ground_points.append_array(PackedVector2Array([at,stone_ring[i],stone_ring[i+1]]))
		colors.append_array(PackedColorArray([center,rim,rim]))
		draw_polygon(ground_points,colors)
		ground_points.clear()
		colors.clear()
		if i%5<2 or i%11==8:
			var q := stone_ring[i]
			_stamp(SHALE,q,17.0+cos(i*1.8)*4.5,Color(.51,.52,.45,.73),i%2==0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2607330
	for i in range(68):
		var z := rng.randf_range(13,225)
		var a := rng.randf_range(0,TAU)
		var p := at+Vector2(cos(a),sin(a)*.69)*z
		var q := PackedVector2Array([p+Vector2(-6,2),p+Vector2(-6,-4),p+Vector2(5,-6),p+Vector2(11,1),p+Vector2(3,4)])
		draw_colored_polygon(q,Color(.48,.46,.36,rng.randf_range(.11,.24)))
		if i%4==0: _stamp(SHALE,p,rng.randf_range(12.0,20.0),Color(.59,.60,.54,.76),i%2==0)
	# All four cast points have tangible grave art with space for skeletons to rise in front.
	var grave_points := [Vector2(-112,-65),Vector2(92,-89),Vector2(124,42),Vector2(-103,68)]
	for i in range(4):
		var p: Vector2 = at+grave_points[i]
		_stamp(ARCH if i%2==0 else PILLAR,p+Vector2(0,-9),48.0,Color(.81,.79,.67),i>1)
		_stamp(BONES,p+Vector2(15,8),41.0,Color(.78,.75,.60),i%2==0)
	for i in range(5):
		var p := at+Vector2(float(i)*85.0-184.0,-162.0+float(i%2)*23.0)
		_stamp(RUIN_WALL if i%2==0 else WALL,p,119.0,Color(.69,.71,.60,.94),i%2==0)
	# The distant silhouette reads as an ancient destination rather than a door on the trail.
	_stamp(WALL,at+Vector2(-112,-171),147.0,Color(.48,.52,.49,.95),true)
	_stamp(WALL,at+Vector2(102,-173),155.0,Color(.48,.51,.48,.94))
	_stamp(CRYPT,at+Vector2(-19,-158),261.0,Color(.79,.77,.68,.98))
	_stamp(PILLAR,at+Vector2(-142,-147),67.0,Color(.60,.59,.52),true)
	_stamp(PILLAR,at+Vector2(120,-146),65.0,Color(.60,.59,.52))
	_stamp(WALL,at+Vector2(-175,106),99.0,Color(.73,.73,.60),true)
	_stamp(WALL,at+Vector2(170,112),94.0,Color(.73,.73,.60))
	_stamp(PILLAR,at+Vector2(-206,-66),63.0,Color(.77,.75,.61))
	_stamp(PILLAR,at+Vector2(209,-55),57.0,Color(.76,.73,.60),true)

func _draw_gorge() -> void:
	for side in [-1.0,1.0]:
		var spine := _gorge_profile(side)
		for i in range(spine.size()-1, -1, -1):
			var at := spine[i]
			var n := float(i)
			var w := 120.0+15.0*sin(n*3.7)
			var shade := Color(.51,.58,.49) if side<0 else Color(.51,.54,.43)
			if i%3==1:
				_stamp(TRUNK,at+Vector2(22.0,side*12.0),98.0,Color(.45,.50,.43,.89),side<0.0)
			_stamp(LONG_ROCK,at+Vector2(8.0,side*8.0),w,shade,i%2==0)
			_stamp(SHALE,at+Vector2(-40.0,0),58.0+sin(n*1.1)*15.0,shade.darkened(.11),i%3==0)
			if i%3!=2:
				_stamp(ROOT,at+Vector2(43.0,side*11.0),65.0,Color(.49,.57,.45,.89),side>0.0)
			_stamp(SHORE_ROCK,at+Vector2(-65.0,side*14.0),38.0+n*1.4,Color(.49,.52,.43,.85),i%2!=0)

func _reliquary(at: Vector2, kind: int) -> void:
	for i in range(8):
		var p := at+Vector2.from_angle(float(i)*TAU/8.0)*Vector2(41,25)
		_stone(p,7,4,Color("#515950"))
	if kind == 0:
		for i in range(5):
			draw_line(at+Vector2(-18,-11+i*5),at+Vector2(19,-11+i*5),Color("#524337"),3,true)
	elif kind == 1:
		for i in range(7):
			draw_line(at+Vector2(-21+i*2,-20+i*5),at+Vector2(22-i*2,-20+i*5),Color("#776955").darkened(i*.08),3,true)
	else:
		_stone(at,13,34,Color("#595c59"))
		draw_line(at+Vector2(-12,-23),at+Vector2(11,-24),Color("#76746a"),2,true)
