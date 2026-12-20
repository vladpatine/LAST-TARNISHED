extends Node2D
const J := preload("res://scenes/run/journey025.gd")
const CRYPT := preload("res://assets/art/world026/broken_arch.png")
const WALL := preload("res://assets/art/world026/wall_fragment.png")
const G := preload("res://scenes/run/landmark_ground027.gd")
const ROCK := preload("res://assets/art/world026/shore_stone.png")
const ROOT := preload("res://assets/art/world026/dead_root.png")
const FIRE := preload("res://assets/art/world026/watchfire.png")
@onready var route: Node = get_parent()
var lit := false
var embers: Node2D

func _ready() -> void:
	position = Vector2.ZERO
	var chain := J.site(&"chain")
	var pyre := J.site(&"pyre")
	var den := J.site(&"den")
	_place(CRYPT,chain+Vector2(-17,-47),.55)
	_place(WALL,chain+Vector2(65,-47),.42)
	_place(FIRE,pyre+Vector2(0,-34),.55)
	_place(WALL,den+Vector2(-37,-29),.37)
	G.masonry(self,[chain+Vector2(-61,-32),chain+Vector2(-51,-62),chain+Vector2(-23,-67),chain+Vector2(-8,-23),chain+Vector2(-34,-15)],"ChainArchWestPier")
	G.masonry(self,[chain+Vector2(17,-58),chain+Vector2(77,-53),chain+Vector2(85,-30),chain+Vector2(25,-20)],"ChainArchEastPier")
	G.masonry(self,[pyre+Vector2(-46,-23),pyre+Vector2(-26,-44),pyre+Vector2(35,-43),pyre+Vector2(52,-24),pyre+Vector2(24,-6),pyre+Vector2(-28,-7)],"SignalBrazier")
	G.masonry(self,[den+Vector2(-64,-20),den+Vector2(-60,-41),den+Vector2(-18,-44),den+Vector2(-8,-28),den+Vector2(-25,-14)],"DenCrumblingWall")
	embers = preload("res://scenes/run/act_embers.gd").new()
	var points: Array[Vector2] = [J.site(&"pyre")+Vector2(2,-10)]
	embers.positions = points
	embers.hide()
	add_child(embers)

func _process(_dt: float) -> void:
	var ready: bool = route.run.act.claimed.has("lighting")
	if ready != lit:
		lit = ready
		embers.visible = lit
		queue_redraw()

func _place(tex: Texture2D, at: Vector2, factor: float) -> void:
	var art := Sprite2D.new()
	art.texture = tex
	art.position = at
	art.scale = Vector2.ONE*(135.0/float(tex.get_width()))*factor*1.7
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.z_index = 3
	add_child(art)

func _draw() -> void:
	var den := J.site(&"den")
	var chain := J.site(&"chain")
	var pyre := J.site(&"pyre")
	G.footbed(self,den+Vector2(-11,13),Vector2(125,82),Color("#65614d"),1780)
	G.court(self,chain+Vector2(0,-8),Vector2(114,75),Color("#74736b"),6075)
	G.court(self,pyre+Vector2(3,10),Vector2(118,76),Color("#766751"),6265,false)
	for i in range(8):
		var at := den+Vector2.from_angle(float(i)*2.39)*Vector2(86.0+float(i%3)*8.0,61.0)
		G.wall_stamp(self,ROOT if i%2==0 else ROCK,at,32.0+float(i%4)*4.0,Color(.60,.62,.51,.83),i%2==0)
	if lit:
		for i in range(5):
			draw_circle(pyre+Vector2(0,-12),16.0+float(i)*5.0,Color(.76,.39,.13,.028))

func _ground_ellipse(at: Vector2, radii: Vector2) -> void:
	draw_set_transform(at,.1,Vector2(1,radii.y/radii.x))
	draw_circle(Vector2.ZERO,radii.x,Color(.06,.075,.068,.55))
	draw_set_transform(Vector2.ZERO)
