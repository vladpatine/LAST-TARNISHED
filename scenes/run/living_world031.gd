extends Node2D
## Local decoration only. All coordinates are in world space.
const J := preload("res://scenes/run/journey025.gd")
const R := preload("res://scenes/run/river026.gd")
const FERN := preload("res://assets/art/gloaming/bracken.svg")
const RYE := preload("res://assets/art/gloaming/rye.svg")
const RUSH := preload("res://assets/art/gloaming/rush.svg")
const LAMP := preload("res://assets/art/gloaming/lantern.svg")
const LANTERNS := [245.0, 932.0, 2059.0, 2315.0, 3190.0, 3880.0, 4575.0, 5670.0, 6620.0, 7800.0, 8670.0, 9360.0, 9720.0]
var run: Node
var clock := 0.0
var focus := Vector2.ZERO
var glow := GradientTexture2D.new()
var lamps: Array[Vector2] = []
var wildlife: Array[Dictionary] = []
var local_lights: Array[Vector2] = []
var light_layer := Node2D.new()
var sky := Node2D.new()
var relief := 0.0
var low := false
var mobile := preload("res://scripts/mobile0311.gd").enabled()
var decor_elapsed := 0.0

func _ready() -> void:
	z_index = 1
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1.0,0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0,0.18,0.48,1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.56), Color(1,1,1,0.17), Color(1,1,1,0)])
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light_layer.material = additive
	light_layer.z_index = 5
	light_layer.draw.connect(_light)
	add_child(light_layer)
	sky.z_index = 4
	sky.draw.connect(_air)
	add_child(sky)
	for x: float in LANTERNS:
		lamps.append(Vector2(x,J.trail(x)-50.0))
	lamps.append(J.chapel_entry()+Vector2(-46,13))
	lamps.append(J.site(&"watch")+Vector2(54,8))
	for x: float in [174,503,848,1420,1840,2500,2810,3660,4170,4710,5380,5790,6870,7580,8140,9020,9410]:
		var bird := x > 2700 or int(x)%3 == 0
		var home := Vector2(x,J.trail(x)+(-37 if int(x)%4 == 0 else 41))
		wildlife.append({"home":home,"bird":bird,"age":-1.0,"side":signf(home.y-J.trail(x))})
	_process(0.0)

func _process(delta: float) -> void:
	clock += delta
	focus = run.player.global_position
	low = Engine.max_fps == 30
	relief = move_toward(relief,1.0 if run.boss_won else 0.0,delta*0.45)
	local_lights.clear()
	for p in lamps:
		if absf(p.x-focus.x)<730.0: local_lights.append(p+Vector2(14,-32))
	for p: Vector2 in [J.site(&"start")+Vector2(-66,-75),J.site(&"approach")+Vector2(-48,-76),J.site(&"watch")+Vector2(85,36)]:
		if absf(p.x-focus.x)<730.0: local_lights.append(p)
	for creature in wildlife:
		if creature.age < 0.0 and focus.distance_squared_to(creature.home)<115.0*115.0:
			creature.age = 0.0
		if creature.age >= 0.0:
			creature.age += delta
			if creature.age > 16.0 and absf(creature.home.x-focus.x)>830.0: creature.age = -1.0
	queue_redraw()
	decor_elapsed += delta
	if not mobile or decor_elapsed >= 0.05 or delta == 0:
		decor_elapsed = 0
		light_layer.queue_redraw()
		sky.queue_redraw()

func _halo(at: Vector2, radius: Vector2, tint: Color) -> void:
	light_layer.draw_texture_rect(glow,Rect2(at-radius,2.0*radius),false,tint)

func _light() -> void:
	var flicker := 1.0 if run.get_meta("reduce_flashes",false) else 1.0+0.056*sin(clock*11.1)+0.045*sin(clock*19.2)
	for p in local_lights:
		var fire := p.x<0 or absf(p.x-9072)<3 or absf(p.x-4965)<3
		var k := 1.55 if fire else 1.0
		_halo(p+Vector2(0,31),Vector2(136,78)*k,Color(1.0,0.46,0.13,0.24*flicker))
		_halo(p,Vector2(39,42)*k,Color(1.0,0.48,0.13,0.44*flicker))
		_halo(p,Vector2(10,15)*k,Color(1,0.78,0.39,0.79*flicker))
	if run.act.chapel: _halo(J.chapel_entry(),Vector2(128,88),Color(0.92,0.72,0.35,0.22))
	var court := J.site(&"boss")
	if focus.distance_squared_to(court) < 820.0 * 820.0:
		# A constant color key, not a combat telegraph or a flashing effect.
		var lit := 0.10 if run.encounter == "boss" else 0.053
		_halo(court+Vector2(0,-112),Vector2(222,125),Color(.89,.54,.28,lit*(1.0-relief)))
		_halo(court+Vector2(-178,67),Vector2(110,73),Color(.79,.47,.21,lit*.47*(1.0-relief)))
		_halo(court+Vector2(176,69),Vector2(110,73),Color(.79,.47,.21,lit*.47*(1.0-relief)))
	if relief>0.0: _halo(court,Vector2(480,325),Color(0.93,0.78,0.5,0.19*relief))
	# Broad pools of moonlight, broken up by drifting canopy shadows.
	for i in range(floori(focus.x/274)-3,floori(focus.x/274)+4):
		var x := i*274.0
		var zone := J.zone(x)
		var tone: Color = [Color("#ffce7e"),Color("#99bbad"),Color("#80b6cf"),Color("#cf8050"),Color("#ae9bcc")][zone]
		var center := Vector2(x+19*sin(clock*.26+i),J.trail(x)+89*sin(i*17.6))
		var size := Vector2(206,121)*(1.0+0.10*sin(clock*.33+i))
		_halo(center,size,Color(tone,0.078 if zone!=2 else 0.115))
		if not low:
			_halo(center+Vector2(44,-75),size*.58,Color(tone,0.049))
	if low: return
	for i in range(floori(focus.x/52)-12,floori(focus.x/52)+13):
		var x := i*52.0
		var wet := x>2000 and x<4270
		if x>4300: continue
		var t := clock*0.89+i*4.2
		var p := Vector2(x+19*sin(t),J.trail(x)+sin(i*31.7)*125.0-25+11*sin(t*1.72))
		var power := pow(maxf(0.0,sin(t*1.37)),2.0)
		var ink := Color("#83c4ba") if wet else Color("#d8bc66")
		_halo(p,Vector2.ONE*10,Color(ink,power*0.43))
		light_layer.draw_circle(p,1.15,Color(ink,power*0.87),true,-1,true)

func _shadow(at: Vector2, height: float) -> void:
	var light := at+Vector2(-145,-218)
	var power := 0.0
	for lamp in local_lights:
		var strength := 1.0-smoothstep(10.0,171.0,lamp.distance_to(at))
		if strength > power:
			power = strength
			light = lamp+Vector2(sin(clock*6.0),0)
	var axis := Vector2(0.56,0.83).lerp(light.direction_to(at),power)
	var tail := axis*height*(0.45+0.42*power)
	draw_set_transform(at+tail*0.46,axis.angle(),Vector2(1,0.43))
	draw_texture_rect(glow,Rect2(-tail.length(),-height*0.48,tail.length()*2,height*0.96),false,Color(0.009,0.006,0.011,0.68+power*0.28))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var start := floori(focus.x/33.0)
	for i in range(start-19,start+20):
		var x := i*33.0+12*sin(i*38.7)
		var zone := J.zone(x)
		var y := J.trail(x)+(52+136*pow(absf(sin(i*17.13)),1.7))*(-1 if i%2 else 1)
		if absf(y-focus.y)>360 or x>9910 or x< -180: continue
		if absf(x-2190)<120 or sin(i*73.12) > 0.62: continue
		_tuft(Vector2(x,y),zone,i)
	if absf(focus.x-2190)<720:
		for i in range(-19,20):
			var y := i*28.0
			if absf(y-focus.y)>320 or absf(y-R.crossing_point().y)<49: continue
			var mid := 2190+R.bend_y(y)
			_tuft(Vector2(mid+R.half_width(y)*(1 if i%2 else -1),y),2,i)
			var p := Vector2(mid+sin(i*13.4)*31,y+sin(clock*1.8+i)*3)
			if mobile:
				for j in 3:
					var t := fposmod(clock*0.34+i*0.77+j*0.31,1.0)
					var crest := Vector2(mid+sin(i*17.4+j*4.35)*R.half_width(y)*0.67,y+24.0*t)
					if absf(crest.y-R.crossing_point().y)<47: continue
					draw_line(crest,crest+Vector2(3+j*2,0.8),Color(.59,.69,.66,.22*sin(t*PI)),1.0,true)
			draw_line(p,p+Vector2(7,1),Color(.65,.79,.75,.18+.13*sin(clock*2.4+i)),1.2,true)
	for p in lamps:
		if absf(p.x-focus.x)>590: continue
		_lantern(p)
	_shadow(focus,46)
	for foe in get_tree().get_nodes_in_group("attack_targets"):
		if foe.global_position.distance_squared_to(focus)<320000:
			_shadow(foe.global_position,95.0 if foe.has_signal("summon_requested") else 33.0)
	for c in wildlife:
		if absf(c.home.x-focus.x)<650 and c.age<2.1: _animal(c)

func _tuft(p: Vector2, zone: int, seed_id: int) -> void:
	var gust := sin(clock*1.65+0.022*p.x)+0.42*sin(clock*3.2+seed_id)
	var push := (1.0-smoothstep(3.0,29.0,p.distance_to(focus)))*signf(p.x-focus.x)
	var plant := RUSH if zone==2 else (RYE if zone>=3 or seed_id%3==0 else FERN)
	var size := (0.23+sin(seed_id*41.1)*0.085)*(1.17 if zone==2 else 1.0)
	var shade := 0.72+sin(seed_id*9.7)*0.2
	draw_texture_rect(glow,Rect2(p-Vector2(30,11),Vector2(60,22)),false,Color(0.01,0.01,0.01,0.81))
	draw_set_transform(p,0.06*gust+push*0.46+sin(seed_id)*0.1,Vector2(size if seed_id%3 else -size,size))
	draw_texture(plant,Vector2(-96,-132),Color(shade,shade,shade,0.91))
	draw_set_transform(Vector2.ZERO)

func _lantern(p: Vector2) -> void:
	draw_texture_rect(glow,Rect2(p-Vector2(24,9),Vector2(48,18)),false,Color(.02,.01,.01,.91))
	draw_line(p,p+Vector2(20,11),Color("#0c0a0972"),3,true)
	draw_texture_rect(LAMP,Rect2(p-Vector2(10,58),Vector2(34,62)),false)

func _animal(c: Dictionary) -> void:
	var t := maxf(c.age,0.0)
	var ground: Vector2 = c.home+Vector2(t*110,c.side*t*99)
	var hop := 0.0 if t==0 else absf(sin(t*10.0))
	var rise := t*90 if c.bird else hop*8
	var fade := 1.0-smoothstep(1.35,2.1,t)
	draw_set_transform(ground,0,Vector2(1,.29))
	draw_circle(Vector2.ZERO,10,Color(.02,.01,.01,.47*fade))
	draw_set_transform(ground-Vector2(0,5+rise),0,Vector2.ONE)
	if c.bird:
		var wing := sin(t*19.0)*14.0
		var black := Color(.06,.055,.069,fade)
		draw_colored_polygon(PackedVector2Array([Vector2(-12,3),Vector2(-3,-4),Vector2(5,-4),Vector2(6,0),Vector2(-2,3)]),black)
		draw_circle(Vector2(5,-5),3.1,black)
		draw_line(Vector2(6,-5),Vector2(11,-4),black,1.7)
		if t>0:
			for side in [-1,1]:
				draw_polyline(PackedVector2Array([Vector2(0,-2),Vector2(-9*side,wing*.4-4),Vector2(-18*side,wing)]),Color(.095,.09,.11,fade),3.5,true)
		draw_line(Vector2(-6,0),Vector2(1,-3),Color(.36,.36,.39,fade),1.1)
	else:
		var fur := Color(.40,.32,.23,fade)
		draw_circle(Vector2(-3,0),5.6,fur)
		draw_line(Vector2(-3,0),Vector2(6+hop*3,-2),fur,7,true)
		draw_circle(Vector2(-9,-1),2.0,Color(.74,.69,.58,fade))
		var head := Vector2(6+hop*3,-5+sin(clock*2.2))
		draw_circle(head,3.7,fur)
		for j in 2:
			draw_line(head,head+Vector2(-1-j*4-hop*5,-10+j*2),fur,2.4,true)
			draw_line(Vector2(-4+j*9,1),Vector2(-1+j*8+(j*2-1)*hop*6,5),fur,2.2,true)
		draw_circle(head+Vector2(1,-1),1,Color(.06,.04,.03,fade))
	draw_set_transform(Vector2.ZERO)

func _air() -> void:
	for i in range(floori(focus.x/27)-24,floori(focus.x/27)+25,2 if low else 1):
		var x := 27.0*i
		var ash := x>4300
		var t := clock*(0.55+0.24*sin(i*74.0))
		var f := fposmod(t*.24+i*.373,1.0)
		var p := Vector2(x+f*92+18*sin(t*3+i),J.trail(x)+sin(i*27.3)*165+(f-.5)*243)
		var alpha := sin(f*PI)*(.41 if ash else .53)
		var hue := Color("#bfb4a1") if ash else Color("#ad8147")
		if ash and i%4==0 and x<8750: hue = Color("#ef8f40")
		sky.draw_line(p,p+Vector2(2.2*cos(t*5+i),1.7),Color(hue,alpha),1.6,true)

