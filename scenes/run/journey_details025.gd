extends Node2D
const J := preload("res://scenes/run/journey025.gd")
const RIVER := preload("res://scenes/run/river026.gd")
const WATCHFIRE := preload("res://assets/art/world026/watchfire.png")
const RUINS := preload("res://assets/art/world026/ruins.png")
const WALL := preload("res://assets/art/world026/wall_fragment.png")
const CRYPT := preload("res://assets/art/world026/crypt.png")
const BANK_WALL := preload("res://assets/art/world026/river_wall.png")
const BANK_REEDS := preload("res://assets/art/world026/cattails.png")
const BANK_STONE := preload("res://assets/art/world026/shore_stone.png")
const DEAD_ROOT := preload("res://assets/art/world026/dead_root.png")
const FALLEN_TREE := preload("res://assets/art/world026/fallen_tree.png")
const GRAVE_ARCH := preload("res://assets/art/world026/grave_arch.png")
const FOREST_BONES := preload("res://assets/art/world026/bones.png")
const GROUNDING := preload("res://scenes/run/landmark_ground027.gd")
var run: Node
var page := -999
var architecture: Array[Sprite2D] = []
var foot_lines: Array[float] = []
var area := -1
var seen := {}
var story: Label
var ttl := 0.0
var records := [
	[Vector2(1335,-96),"На столбе выбито только одно: не слушай звон после заката."],
	[Vector2(3100,-36),"На камнях три отметки воды. Верхняя выше человеческого роста."],
	[J.chapel_entry()+Vector2(-35,9),"Конец каната перерезан. Сам колокол всё ещё наверху."],
	[Vector2(5290,61),"В пепле отпечаток латной ноги. Рядом нет второго."],
	[Vector2(6845,-90),"Решётку не взломали. Её вывернули изнутри."]]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var river := RIVER.new()
	river.name = "Blackwater"
	add_child(river)
	_footprints()
	_architecture_sprite(RUINS,Vector2(3130,-156),318.0,Color(.90,.91,.85))
	_architecture_sprite(CRYPT,Vector2(3485,303),151.0,Color(.88,.88,.85),true)
	_architecture_sprite(CRYPT,Vector2(6050,288),216.0,Color(.94,.90,.86))
	var approach := J.site(&"approach")
	_architecture_sprite(WATCHFIRE,J.site(&"start")+Vector2(-73,-33),224.0,Color(.90,.94,.91))
	_architecture_sprite(WATCHFIRE,approach+Vector2(-42,-36),207.0,Color(.92,.91,.84),true)
	story = run._label("",14,Color("#cfc0a0"))
	story.name = "RoadStory"
	story.set_anchors_preset(Control.PRESET_TOP_WIDE)
	story.position = Vector2(170,117)
	story.custom_minimum_size.x = 620
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story.hide()
	run.get_node("HUD").add_child(story)

func _footprints() -> void:
	GROUNDING.masonry(self,[Vector2(2964,-169),Vector2(2998,-195),Vector2(3026,-177),Vector2(3045,-154),Vector2(3024,-117),Vector2(2992,-114),Vector2(2965,-135)],"RuinedWestRetaining")
	GROUNDING.masonry(self,[Vector2(3175,-142),Vector2(3230,-157),Vector2(3265,-168),Vector2(3276,-145),Vector2(3255,-122),Vector2(3208,-111),Vector2(3180,-116)],"RuinedEastRetaining")
	GROUNDING.masonry(self,[Vector2(3420,276),Vector2(3438,261),Vector2(3454,271),Vector2(3456,299),Vector2(3439,317),Vector2(3423,311)],"BellCryptWestWing")
	GROUNDING.masonry(self,[Vector2(3516,268),Vector2(3542,258),Vector2(3563,273),Vector2(3568,303),Vector2(3545,321),Vector2(3523,307)],"BellCryptEastWing")
	GROUNDING.masonry(self,[Vector2(5951,272),Vector2(5977,255),Vector2(6003,259),Vector2(6023,278),Vector2(6012,297),Vector2(5980,312),Vector2(5959,302)],"GraveWestWing")
	GROUNDING.masonry(self,[Vector2(6090,265),Vector2(6124,247),Vector2(6152,263),Vector2(6154,286),Vector2(6122,310),Vector2(6095,302)],"GraveEastWing")
	GROUNDING.masonry(self,[Vector2(3002,-220),Vector2(3059,-281),Vector2(3123,-263),Vector2(3140,-197),Vector2(3090,-163),Vector2(3040,-159)],"FloodedRuinFooting")
	GROUNDING.masonry(self,[Vector2(3198,-256),Vector2(3251,-240),Vector2(3264,-185),Vector2(3231,-147),Vector2(3189,-163),Vector2(3181,-206)],"FloodedAnnex")
	GROUNDING.masonry(self,[Vector2(3438,267),Vector2(3473,246),Vector2(3524,253),Vector2(3534,278),Vector2(3517,304),Vector2(3499,299),Vector2(3487,280),Vector2(3457,302),Vector2(3433,291)],"BellCryptFooting")
	GROUNDING.masonry(self,[Vector2(5994,212),Vector2(6026,190),Vector2(6081,204),Vector2(6111,240),Vector2(6113,277),Vector2(6086,286),Vector2(6074,252),Vector2(6035,241),Vector2(6015,270),Vector2(5993,257)],"GraveCryptFooting")
	# The sealed ruin gate and real masonry touch the ground; puddles, reeds,
	# alternate routes and the path to the crypt interaction stay passable.
	GROUNDING.masonry(self,[Vector2(3050,-171),Vector2(3074,-184),Vector2(3100,-180),Vector2(3112,-162),Vector2(3090,-150),Vector2(3060,-152)],"FloodedRetainingToe")
	GROUNDING.masonry(self,[Vector2(3154,-172),Vector2(3183,-179),Vector2(3214,-167),Vector2(3212,-149),Vector2(3180,-143),Vector2(3155,-149)],"FloodedRuinEastStones")
	GROUNDING.masonry(self,[Vector2(3453,307),Vector2(3476,296),Vector2(3491,303),Vector2(3491,314),Vector2(3474,321),Vector2(3455,320)],"BellCryptLeftStairRail")
	GROUNDING.masonry(self,[Vector2(6068,285),Vector2(6088,277),Vector2(6110,284),Vector2(6111,296),Vector2(6086,309),Vector2(6070,305)],"GraveCryptRightStairRail")
	var a := J.site(&"approach")
	var western_wall := a+Vector2(-162,-117)
	GROUNDING.masonry(self,[western_wall+Vector2(-42,-15),western_wall+Vector2(28,-12),western_wall+Vector2(42,1),western_wall+Vector2(19,11),western_wall+Vector2(-34,7)],"OverlookWesternWall")
	_watchfire_footprint(J.site(&"start")+Vector2(-73,-33),224.0,false)
	_watchfire_footprint(a+Vector2(-42,-36),207.0,true)
	GROUNDING.masonry(self,[a+Vector2(0,-197),a+Vector2(77,-222),a+Vector2(123,-195),a+Vector2(118,-146),a+Vector2(86,-132),a+Vector2(26,-153)],"OverlookStonework")

func _watchfire_footprint(at: Vector2, width: float, mirrored: bool) -> void:
	# Bases sampled from the camp atlas; the platform and surrounding floor are not solids.
	var k := width / 608.0
	var h := float(WATCHFIRE.get_height())*k
	var mx := -1.0 if mirrored else 1.0
	var fire := at+Vector2(19.0*k*mx,-h*.225)
	var pier := at+Vector2(94.0*k*mx,-h*.295)
	var suffix := "Approach" if mirrored else "Camp"
	GROUNDING.masonry(self,[fire+Vector2(-19,-7),fire+Vector2(10,-9),fire+Vector2(19,1),fire+Vector2(14,8),fire+Vector2(-14,8)],"WatchfireRing"+suffix)
	GROUNDING.masonry(self,[pier+Vector2(-13,-10),pier+Vector2(15,-13),pier+Vector2(21,-5),pier+Vector2(13,6),pier+Vector2(-10,5)],"WatchfireRearPier"+suffix)

func _architecture_sprite(art: Texture2D, at: Vector2, width: float, dye: Color, mirrored := false) -> void:
	var h := width*float(art.get_height())/float(art.get_width())
	var item := Sprite2D.new()
	item.texture = art
	item.scale = Vector2.ONE*width/float(art.get_width())
	item.position = at+Vector2(0,-h*.25)
	item.flip_h = mirrored
	item.modulate = dye
	add_child(item)
	architecture.append(item)
	foot_lines.append(at.y-h*.045)

func _process(dt: float) -> void:
	var at: Vector2 = run.player.global_position
	for i in range(architecture.size()):
		var item := architecture[i]
		if absf(at.x-item.position.x)>420.0 and item.z_index==0:
			continue
		var behind := at.y<foot_lines[i] and item.get_rect().grow(4.0).has_point(item.to_local(at))
		item.z_index = 6 if behind else 0
		item.modulate.a = move_toward(item.modulate.a,.49 if behind else 1.0,dt*6.0)
	var new_page := floori(at.x/500.0)
	if page != new_page:
		page = new_page
		queue_redraw()
	if run.state != run.State.COMBAT or run.inventory.is_open or run.encounter != "" or run.loot.trade_open:
		story.hide()
		return
	for i in range(records.size()):
		var site: Vector2 = records[i][0]
		if not seen.has(i) and at.distance_squared_to(site)<49.0*49.0:
			seen[i] = true
			ttl = 4.5
			story.text = records[i][1]
			story.show()
			break
	ttl = maxf(0.0,ttl-dt)
	story.visible = ttl > 0
	story.modulate.a = minf(1.0,ttl/0.8)

func _draw() -> void:
	var x0 := float(page-3)*500.0
	var x1 := float(page+4)*500.0
	var approach := J.site(&"approach")
	if x0<approach.x+220.0 and x1>approach.x-290.0:
		_overlook(approach+Vector2(-95,-99))
	if x0<5270 and x1>5270:
		_cart(Vector2(5280,J.trail(5280)+55))
	if x0<1335 and x1>1335:
		_sign(Vector2(1335,-96))
		_ember_glade()
	if x0<3340 and x1>2900:
		GROUNDING.footbed(self,Vector2(3125,-159),Vector2(227,127),Color("#616f63"),3130)
		GROUNDING.court(self,Vector2(3120,-95),Vector2(143,68),Color("#757b71"),3132)
		GROUNDING.apron(self,Vector2(3128,-102),Vector2(3067,-17),87.0)
		_stamp(BANK_WALL,Vector2(2994,-128),79.0,Color(.75,.79,.72),true)
		_stamp(WALL,Vector2(3243,-124),73.0,Color(.72,.77,.72),false)
		for i in range(10):
			var side := -1.0 if i%2==0 else 1.0
			var at := Vector2(3118.0+side*(57.0+float(i)*9.2),-82.0+sin(i*.74)*25.0)
			_stamp(BANK_REEDS if i%3!=0 else BANK_STONE,at,34.0+float(i%4)*7.0,Color(.61,.72,.65,.78),side<0.0)
	if x0<3650 and x1>3200:
		GROUNDING.court(self,Vector2(3480,347),Vector2(148,89),Color("#716957"),3485)
		_stamp(WALL,Vector2(3434,305),64.0,Color(.71,.74,.64))
		_stamp(WALL,Vector2(3550,307),54.0,Color(.74,.73,.61),true)
	if x0<6230 and x1>5790:
		GROUNDING.court(self,Vector2(6040,338),Vector2(169,106),Color("#817668"),6050)
		GROUNDING.apron(self,Vector2(6038,300),Vector2(5987,409),85.0)
		_stamp(WALL,Vector2(5980,300),67.0,Color(.68,.72,.63),true)
		_stamp(WALL,Vector2(6122,303),71.0,Color(.70,.72,.62),false)
	for x: float in [810,1195,1680,1889,2410,2680,4520,4775,5075,5480,5650,5782,6110,6275,6400]:
		if x<x0 or x>x1: continue
		var p := Vector2(x,J.trail(x))
		for i in range(2):
			var f := float(i)
			var snag := p+Vector2(f*48.0-22.0,(1.0 if i%2==0 else -1.0)*(79.0+f*40.0))
			var art := FALLEN_TREE if int(x+i)%4<2 else DEAD_ROOT
			_stamp(art,snag,54.0+float(int(x)%31),Color(.60,.66,.60,.86),int(x+i)%2==0)

func _ember_glade() -> void:
	var p := Vector2(1320,272)
	GROUNDING.footbed(self,p,Vector2(153,105),Color("#78634d"),132029)
	GROUNDING.soft_patch(self,GROUNDING.TERRAIN,p+Vector2(9,21),Vector2(130,78),Color("#422e21"),.61,54357,235.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 132029
	for i in range(14):
		var theta := float(i)*2.39996
		var at := p+Vector2.from_angle(theta)*Vector2(128,103)*rng.randf_range(.75,1.21)
		_stamp(DEAD_ROOT if i%3!=2 else BANK_STONE,at,rng.randf_range(19.0,47.0),Color(.53,.54,.39,.91),i%2==0)
	for i in range(9):
		var at := p+Vector2(rng.randf_range(-77,67),rng.randf_range(-31,41))
		_stamp(BANK_STONE,at,rng.randf_range(7.0,18.0),Color(.41,.31,.23,.72),i%2==1)
	_stamp(FALLEN_TREE,p+Vector2(-111,65),94.0,Color(.47,.42,.32,.89),true)

func _stamp(art: Texture2D, at: Vector2, width: float, ink := Color.WHITE, mirrored := false) -> void:
	var h := width*float(art.get_height())/float(art.get_width())
	draw_set_transform(at,0.0,Vector2(-1.0 if mirrored else 1.0,1.0))
	draw_texture_rect(art,Rect2(Vector2(-width*.50,-h*.75),Vector2(width,h)),false,ink)
	draw_set_transform(Vector2.ZERO)

func _shape(at: Vector2, points: Array, ink: Color) -> void:
	var path := PackedVector2Array()
	for p: Vector2 in points:
		path.append(at+p)
	draw_colored_polygon(path,ink)

func _overlook(at: Vector2) -> void:
	GROUNDING.soft_patch(self,GROUNDING.TERRAIN,at+Vector2(24,-17),Vector2(216,74),Color("#4d5044"),.51,9168,336.0)
	_stamp(GRAVE_ARCH,at+Vector2(142,-58),140.0,Color(.58,.64,.59,.82))
	_stamp(WALL,at+Vector2(-67,-18),116.0,Color(.60,.62,.55,.83),true)
	_stamp(FOREST_BONES,at+Vector2(53,23),65.0,Color(.70,.69,.57,.71))
	
func _cart(at: Vector2) -> void:
	_shape(at,[Vector2(-30,3),Vector2(-25,-10),Vector2(34,-16),Vector2(49,-5),Vector2(36,9)],Color("#2c2b26"))
	for i in range(7):
		draw_line(at+Vector2(-26+float(i)*9,-11),at+Vector2(-20+float(i)*9,3),Color("#534639"),2,true)
	draw_arc(at+Vector2(13,8),13.0,0,TAU,26,Color("#73624e"),2,true)
	draw_line(at+Vector2(19,7),at+Vector2(49,24),Color("#514237"),3,true)

func _sign(at: Vector2) -> void:
	_stamp(BANK_STONE,at+Vector2(0,4),39.0,Color(.64,.67,.57))
	_stamp(WALL,at+Vector2(-1,4),42.0,Color(.48,.56,.48))
	_shape(at,[Vector2(-10,-14),Vector2(-10,-24),Vector2(9,-27),Vector2(13,-17)],Color(.37,.27,.17,.79))
	_shape(at,[Vector2(-8,-15),Vector2(-8,-22),Vector2(8,-24),Vector2(11,-18)],Color(.64,.53,.33,.83))
	for row in range(2):
		var y := -21.0+float(row)*3.0
		draw_line(at+Vector2(-5,y),at+Vector2(5,y-1.0),Color(.19,.16,.10,.65),.8,true)

func _fence(at: Vector2) -> void:
	for i in range(6):
		var p := at+Vector2((i-3)*18,4+sin(float(i))*5.0)
		draw_line(p,p+Vector2(-2,-26+float(i%3)*5),Color("#535449"),4,true)
	draw_line(at+Vector2(-59,-12),at+Vector2(10,-18),Color("#565747"),3,true)
	draw_line(at+Vector2(11,-18),at+Vector2(43,-1),Color("#5c5949"),3,true)
