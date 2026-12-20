extends RefCounted
## Shared low-contrast contact shading ties atlas paintings to this world.
const TERRAIN := preload("res://assets/art/forest/ground_v2.png")
const SHALE := preload("res://assets/art/world026/shore_stone.png")
const ROOT := preload("res://assets/art/world026/dead_root.png")
const PATH := preload("res://assets/art/forest/path_v2.png")

static func masonry(owner: Node2D, loop: Array[Vector2], label := "StoneFootprint") -> StaticBody2D:
	var footprint := StaticBody2D.new()
	footprint.name = label
	footprint.collision_layer = 2
	footprint.collision_mask = 0
	var poly := CollisionPolygon2D.new()
	poly.polygon = PackedVector2Array(loop)
	footprint.add_child(poly)
	owner.add_child(footprint)
	return footprint

static func footbed(layer: Node2D, at: Vector2, r: Vector2, palette: Color, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var middle := Color(palette,.66)
	var washed := Color(palette,0.0)
	var bank := PackedVector2Array()
	for i in range(25):
		var aim := TAU*float(i)/24.0
		var q := Vector2.from_angle(aim)*r*(.84+.12*sin(aim*3.0)+.08*cos(aim*6.0))
		bank.append(at+q)
	for i in range(24):
		var part := PackedVector2Array([at,bank[i],bank[i+1]])
		var coords := PackedVector2Array()
		for q: Vector2 in part:
			coords.append((q-at+Vector2(142.0,185.0))/450.0)
		layer.draw_polygon(part,PackedColorArray([middle,washed,washed]),coords,TERRAIN)
	for i in range(12):
		var p := at+Vector2.from_angle(rng.randf_range(0.0,TAU))*r*rng.randf_range(.56,1.07)
		var size := rng.randf_range(18.0,35.0)
		var tex: Texture2D = SHALE if i%3!=0 else ROOT
		layer.draw_texture_rect(tex,Rect2(p-Vector2(size*.5,size*.51),Vector2(size,size*.75)),false,Color(.57,.62,.54,.74))

static func apron(layer: Node2D, a: Vector2, b: Vector2, width: float) -> void:
	var axis := a.direction_to(b)
	var side := axis.orthogonal()
	var base := Color("#948065")
	var rows: Array[PackedVector2Array] = []
	var length := a.distance_to(b)
	for i in range(9):
		var t := float(i)/8.0
		var at := a.lerp(b,t)+side*sin(t*PI*1.8)*width*.11
		var w := width*(.42+sin(t*PI)*.1-t*t*.12)
		rows.append(PackedVector2Array([at-side*w,at,at+side*w]))
	for i in range(rows.size()-1):
		var a_t := float(i)/8.0
		var b_t := float(i+1)/8.0
		var a_ink := Color(base,.54*sin(a_t*PI*.94+.09))
		var b_ink := Color(base,.54*sin(b_t*PI*.94+.09))
		var faint := Color(base,0.0)
		for j in range(2):
			var pts := PackedVector2Array([rows[i][j],rows[i+1][j],rows[i+1][j+1],rows[i][j+1]])
			var uv := PackedVector2Array([Vector2(a_t*length/340.0,float(j)*.5),Vector2(b_t*length/340.0,float(j)*.5),Vector2(b_t*length/340.0,float(j+1)*.5),Vector2(a_t*length/340.0,float(j+1)*.5)])
			var ink := PackedColorArray([faint,faint,b_ink,a_ink]) if j==0 else PackedColorArray([a_ink,b_ink,faint,faint])
			layer.draw_polygon(pts,ink,uv,PATH)


## Shadowed earth, damp hollows and moss around the foundation.
## No tile grid or hand-drawn bricks: use the same world art and texture scale
## as the exterior, feathering the ground under the building into the biome.
static func court(layer: Node2D, at: Vector2, radius: Vector2, palette: Color, seed: int, wet := true) -> void:
	var tint := palette.lerp(Color("#343632") if wet else Color("#493d2d"),.62)
	soft_patch(layer,TERRAIN,at,radius,tint,.52,seed,385.0)
	if wet:
		soft_patch(layer,TERRAIN,at+Vector2(-radius.x*.24,-radius.y*.33),radius*Vector2(.66,.71),Color("#303b34"),.47,seed+41,270.0)
		soft_patch(layer,TERRAIN,at+Vector2(radius.x*.35,-radius.y*.10),radius*Vector2(.48,.56),Color("#3f4331"),.38,seed+26,240.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 451*seed
	for i in range(14):
		var angular := float(i)*2.39996+rng.randf_range(-.20,.20)
		var rim := Vector2.from_angle(angular)*radius
		var q := at+rim*rng.randf_range(.57,1.02)
		var tex: Texture2D = ROOT if i%8==2 else SHALE
		var w := rng.randf_range(10.0,27.0) if tex==ROOT else rng.randf_range(6.0,19.0)
		var shade := Color(.48,.52,.43,rng.randf_range(.52,.80)) if wet else Color(.52,.49,.37,rng.randf_range(.48,.74))
		wall_stamp(layer,tex,q,w,shade,i%2==0)

static func soft_patch(layer: Node2D, tex: Texture2D, at: Vector2, radius: Vector2, tone: Color, alpha: float, seed: int, tex_size: float) -> void:
	var hue := Color(tone,alpha)
	var shade := Color(tone,0.0)
	var offset := Vector2(float(posmod(seed,61)),float(posmod(seed,113)))
	var edge := PackedVector2Array()
	for i in range(24):
		var theta := TAU*float(i)/24.0
		var r := .93+.13*sin(theta*3.0+float(seed))+.08*cos(theta*5.0-float(seed)*.23)
		edge.append(at+Vector2.from_angle(theta)*radius*r)
	for i in range(edge.size()):
		var poly := PackedVector2Array([at,edge[i],edge[(i+1)%edge.size()]])
		var uv := PackedVector2Array()
		for p: Vector2 in poly:
			uv.append((p-at+offset+Vector2(160,135))/tex_size)
		layer.draw_polygon(poly,PackedColorArray([hue,shade,shade]),uv,tex)

static func wall_stamp(layer: Node2D, art: Texture2D, base: Vector2, w: float, dye: Color, flipped := false) -> void:
	var h := w*float(art.get_height())/float(art.get_width())
	layer.draw_set_transform(base,0.0,Vector2(-1 if flipped else 1,1))
	for fade in range(5):
		layer.draw_texture_rect(SHALE,Rect2(-w*.6+float(fade),-8,w*1.2-2*float(fade),15),false,Color(.15,.17,.15,.08))
	layer.draw_texture_rect(art,Rect2(-w*.5,-h*.8,w,h),false,dye)
	layer.draw_set_transform(Vector2.ZERO)
