extends Node2D
## Warden's pose atlas is cut from the approved wolf/boar/warden animation sheet.
## Attack footprints are never drawn: tells belong to the axe, cape, braziers and spell itself.
const POSES := preload("res://assets/art/boss026/warden_poses.png")
const GRAVES := [Vector2(-112,-65),Vector2(92,-89),Vector2(124,42),Vector2(-103,68)]
const SECTOR_HALF := 1.03
const SUMMON_TIME := 1.48
const PATTERNS := ["sweep","fire","lunge","summon","shards","fire","lunge","shards","summon"]
const FIRE_SPEED := 207.0

signal combat_cue(kind: StringName, at: Vector2)
signal defeated
signal summon_requested(positions: Array[Vector2])
signal court_fractured(positions: Array[Vector2])

@export var max_health: int = 78
@export var arena_radius: float = 211.0
var target: Node2D
var arena_center := Vector2.ZERO
var health := 0
var facing := Vector2.LEFT
var angle := PI
var mode := 0 # stalk, windup, recovery, death, invocation, committed swing
var timer := 1.06
var cycle := 0
var flash := 0.0
var blade_recoil := Vector2.ZERO
var windup := 1.0
var strike := ""
var stroke_origin := Vector2.ZERO
var lunge_final := Vector2.ZERO
var had_contact := false
var strike_clock := 0.0
var walk_clock := 0.0
var moved := false
var age := 0.0
var death_clock := 0.0
var summoning: Array[Vector2] = []
var soil: Array[Dictionary] = []
var cinders: Array[Dictionary] = []
var flames: Array[Dictionary] = []
var next_flame := -1.0
var fire_pass := 0
var fire_contact := 0.0
var summon_cursor := 0
var attack_log: Array[String] = []
var vitality := preload("res://scripts/combat/warden_vitality028.gd").new()
var shards: Array[Dictionary] = []
var shard_delay := 0.0
var shard_count := 0

func _ready() -> void:
	health = max_health
	add_to_group("attack_targets")
	z_index = 5
	var hud := CanvasLayer.new()
	hud.name = "WardenHealthOverlay"
	hud.layer = 8
	vitality.capacity = max_health
	add_child(hud)
	hud.add_child(vitality)

func take_hit(amount: int) -> void:
	if health <= 0 or amount <= 0:
		return
	health = maxi(0, health-amount)
	vitality.sync(health)
	flash = 0.095
	if health == 0:
		mode = 3
		remove_from_group("attack_targets")
		flames.clear()
		shards.clear()
		shard_count = 0
		next_flame = -1
		summoning.clear()
		_scatter(global_position,Vector2.UP,19,Color("#835d42"))
		defeated.emit()

const BellStagger := preload("res://scripts/combat/bell_stagger030.gd")

func _physics_process(delta: float) -> void:
	age += delta
	flash = maxf(0.0,flash-delta)
	blade_recoil = blade_recoil.move_toward(Vector2.ZERO,delta*37.0)
	_tick_particles(delta)
	if mode == 3:
		death_clock = minf(1.2,death_clock+delta)
		queue_redraw()
		if death_clock >= 1.2:
			set_physics_process(false)
		return
	if not is_instance_valid(target):
		return
	fire_contact = maxf(0.0,fire_contact-delta)
	_tick_fire(delta)
	_tick_shards(delta)
	if BellStagger.tick(self,delta):
		moved = false
		queue_redraw()
		return
	timer -= delta
	if mode == 0:
		var rel := target.global_position-global_position
		if rel.length_squared() > 1.0:
			facing = Vector2.from_angle(lerp_angle(facing.angle(),rel.angle(),1.0-exp(-8.0*delta)))
		var old := global_position
		if rel.length() > 56.0:
			var speed := lerpf(72.0,86.0,1.0-float(health)/float(max_health))
			var step := global_position.move_toward(target.global_position,speed*delta)
			global_position = arena_center+(step-arena_center).limit_length(arena_radius-25.0)
		moved = old.distance_squared_to(global_position) > 0.004
		walk_clock += old.distance_to(global_position)/74.0 if moved else 0.0
		if timer <= 0.0 and rel.length() < 236.0:
			_begin_attack()
	elif mode == 1:
		if timer <= 0.0:
			_release_attack()
	elif mode == 5:
		_update_active(delta)
	elif mode == 4:
		if timer <= 0.0:
			for spot in summoning:
				soil.append({"at":spot,"t":0.0})
				_scatter(spot,Vector2.UP,12,Color("#927f5d"))
			summon_requested.emit(summoning.duplicate())
			court_fractured.emit(summoning.duplicate())
			combat_cue.emit(&"boss_raise",global_position)
			summoning.clear()
			_recover(0.87)
	elif mode == 2 and timer <= 0.0:
		mode = 0
		timer = 0.36
	queue_redraw()

func _begin_attack() -> void:
	strike = PATTERNS[cycle%PATTERNS.size()]
	if strike == "summon" and _living_minions() >= 3:
		strike = "lunge"
	cycle += 1
	if attack_log.size() < 96:
		attack_log.append(strike)
	stroke_origin = global_position
	angle = facing.angle()
	had_contact = false
	strike_clock = 0.0
	if strike == "summon":
		mode = 4
		timer = SUMMON_TIME
		summoning.clear()
		var count := mini(3,4-_living_minions())
		for i in range(count):
			summoning.append(arena_center+GRAVES[(i+summon_cursor)%GRAVES.size()])
		summon_cursor = (summon_cursor+2)%GRAVES.size()
		combat_cue.emit(&"boss_summon",global_position)
		return
	mode = 1
	windup = 0.94 if strike == "sweep" else (1.04 if strike == "lunge" else (1.0 if strike == "shards" else 1.12))
	timer = windup
	if strike == "lunge":
		lunge_final = arena_center+(stroke_origin+facing*132.0-arena_center).limit_length(arena_radius-22.0)
	combat_cue.emit(&"boss_radial" if strike in ["fire","shards"] else &"boss_sector",global_position)

func _living_minions() -> int:
	var count := 0
	for enemy in get_tree().get_nodes_in_group("attack_targets"):
		if enemy != self and enemy is Node2D and enemy.global_position.distance_squared_to(arena_center) < 230.0*230.0:
			count += 1
	return count

func _release_attack() -> void:
	if strike == "shards":
		_launch_shards(Vector2.from_angle(angle).rotated(-0.18),0)
		shard_delay = 0.41
		shard_count = 1
		_recover(0.93)
		return
	if strike == "fire":
		fire_pass = 0
		_launch_fire()
		next_flame = 0.56
		_recover(1.02)
		return
	mode = 5
	strike_clock = 0.0
	combat_cue.emit(&"boss_strike",global_position)
	_scatter(global_position+facing*35.0,facing,12,Color("#be8e58"))

func _update_active(delta: float) -> void:
	strike_clock += delta
	var old := global_position
	if strike == "lunge":
		var f := clampf(strike_clock/0.27,0.0,1.0)
		global_position = stroke_origin.lerp(lunge_final,smoothstep(0.0,1.0,f))
		if not had_contact:
			var end := global_position+facing*28.0
			var nearest := Geometry2D.get_closest_point_to_segment(target.global_position,old-facing*3,end)
			if target.global_position.distance_squared_to(nearest) < 19.0*19.0:
				_damage(27,"рывок Сторожа",global_position)
				had_contact = true
	elif strike_clock > 0.045 and strike_clock < 0.23 and not had_contact:
		var rel := target.global_position-global_position
		if rel.length_squared() < 99.0*99.0 and (rel.length_squared() < 4.0 or absf(wrapf(rel.angle()-angle,-PI,PI)) < SECTOR_HALF):
			_damage(21,"удар секирой",global_position)
			had_contact = true
	if strike_clock > (0.33 if strike == "lunge" else 0.31):
		_recover(0.7 if strike == "sweep" else 0.93)

func _recover(seconds: float) -> void:
	mode = 2
	timer = seconds
	windup = seconds

func _damage(amount: int, reason: String, from: Vector2) -> void:
	if target.has_method("take_damage"):
		target.call("take_damage",amount,"Сторож Кургана: "+reason,from.direction_to(target.global_position))

func _launch_fire() -> void:
	var heading := Vector2.from_angle(angle)
	var across := heading.orthogonal()
	var gap := -1 if cycle%2 == 0 else 1
	if fire_pass > 0:
		gap = -gap
	for lane in range(-3,4):
		# Clear band is two entire lanes; a second surge shifts that opening.
		if lane == gap or lane == gap+1:
			continue
		var p := stroke_origin+heading*28.0+across*(33.0*lane)
		flames.append({"pos":p,"v":heading,"age":0.0,"seed":float(lane+3)*1.41+float(fire_pass),"speed":FIRE_SPEED+float(fire_pass)*16.0})
	combat_cue.emit(&"boss_fire",stroke_origin)
	fire_pass += 1

func _tick_fire(delta: float) -> void:
	if next_flame >= 0.0:
		next_flame -= delta
		if next_flame <= 0.0:
			next_flame = -1.0
			_launch_fire()
	for i in range(flames.size()-1,-1,-1):
		var wave := flames[i]
		var previous: Vector2 = wave.pos
		wave.pos += wave.v*float(wave.speed)*delta
		wave.age += delta
		if wave.age > 1.39 or Vector2(wave.pos).distance_squared_to(arena_center) > (arena_radius+11.0)*(arena_radius+11.0):
			flames.remove_at(i)
			continue
		if fire_contact > 0.0 or wave.age < 0.11:
			continue
		var near := Geometry2D.get_closest_point_to_segment(target.global_position,previous,wave.pos)
		if target.global_position.distance_squared_to(near) < 13.0*13.0:
			fire_contact = 0.60
			_damage(19,"огонь кургана",previous)

func _scatter(at: Vector2, heading: Vector2, count: int, ink: Color) -> void:
	for i in range(count):
		var a := float(i)*2.39
		var v := Vector2.from_angle(a)*(24.0+fmod(float(i)*21.0,73.0))+heading*17.0
		cinders.append({"p":at,"v":v,"t":0.0,"life":0.29+fmod(float(i)*0.067,0.35),"ink":ink,"height":13.0+fmod(float(i)*11.0,25.0)})

func _tick_particles(delta: float) -> void:
	for i in range(cinders.size()-1,-1,-1):
		cinders[i].t += delta
		cinders[i].p += cinders[i].v*delta
		if cinders[i].t >= cinders[i].life:
			cinders.remove_at(i)
	for i in range(soil.size()-1,-1,-1):
		soil[i].t += delta
		if soil[i].t > 0.75:
			soil.remove_at(i)

func tell() -> String:
	return "Смотри на секиру и слушай, как меняется звук."

func _draw() -> void:
	_draw_fire()
	_draw_shards()
	_draw_summoning()
	for ember in cinders:
		var f := float(ember.t)/float(ember.life)
		var p := to_local(ember.p)+Vector2(0.0,-sin(PI*f)*float(ember.height))
		draw_line(p,p-Vector2(ember.v)*0.042,Color(ember.ink,1.0-f),1.8,true)
	var shadow_radius := 32.0 if mode != 3 else lerpf(32.0,49.0,minf(death_clock,1.0))
	draw_set_transform(Vector2(1.0,2.0),0,Vector2(1.0,0.34))
	for i in range(4):
		draw_circle(Vector2.ZERO,shadow_radius-float(i)*5.0,Color(0.025,0.02,0.024,0.135))
	draw_set_transform(Vector2.ZERO)
	_draw_pose()
	if mode != 3:
		_draw_weapon_tell()

func _draw_pose() -> void:
	var row := 0
	var frame := 0
	var shift := Vector2.ZERO
	match mode:
		0:
			if facing.y < -0.64 and moved:
				frame = 4+int(walk_clock*5.5)%2
			elif moved:
				frame = [1,2,3,2][int(walk_clock*8.0)%4]
				shift.y = -absf(sin(walk_clock*18.0))*1.7
			else:
				frame = 0
		1:
			row = 1
			var f := clampf(1.0-timer/windup,0.0,1.0)
			frame = 0 if f < 0.48 else 1
			shift = -facing*f*3.0
		5:
			row = 1
			frame = clampi(2+int(strike_clock*10.0),2,4)
			shift = facing*minf(strike_clock*30.0,4.0)
		2:
			row = 1
			var f := clampf(1.0-timer/windup,0.0,1.0)
			frame = 4 if f < 0.40 else (5 if f < 0.78 else 0)
		4:
			row = 1
			frame = 0 if timer > SUMMON_TIME*0.67 else 1
			shift.y = -sin((SUMMON_TIME-timer)*PI/SUMMON_TIME)*7.0
		3:
			row = 2
			frame = mini(5,int(death_clock*5.7))
	var mirror := 1.0 if facing.x >= 0.0 else -1.0
	draw_set_transform(shift+blade_recoil,0.0,Vector2(mirror,1.0))
	var color := Color.WHITE
	if flash > 0.0 and not (is_instance_valid(target) and target.get_meta("reduce_flashes",false)):
		color = Color(1.15,1.1,1.04)
	var k := 0.66
	draw_texture_rect_region(POSES,Rect2(Vector2(-128.0,-203.0)*k,Vector2(256,220)*k),Rect2(float(frame)*256.0,float(row)*220.0,256,220),color)
	draw_set_transform(Vector2.ZERO)

func _draw_weapon_tell() -> void:
	var tip := Vector2(24.0 if facing.x>=0.0 else -24.0,-105.0)
	if mode == 1 or mode == 4:
		var f := clampf(1.0-timer/(SUMMON_TIME if mode==4 else windup),0.0,1.0)
		var ink := Color("#99bbb2") if mode==4 or strike=="shards" else (Color("#ff9c45") if strike=="fire" else Color("#e2bb80"))
		for i in range(7):
			var a := float(i)*2.39+f*1.9
			var p := tip+Vector2.from_angle(a)*(13.0+float(i)*2.0)*(1.0-f*0.56)
			draw_line(p,p+Vector2.from_angle(a)*(-5.0-f*3.0),Color(ink,f*0.88),1.2,true)
		if strike == "shards" and mode == 1:
			for i in range(3):
				var theta := age*4.7+float(i)*TAU/3.0
				var p := tip+Vector2(cos(theta)*(4.0+17.0*f),sin(theta)*(5.0+11.0*f))
				var tail := Vector2(sin(theta)*5.0,-cos(theta)*7.0)
				draw_line(p+tail,p,Color("#466f62",f*0.8),4.0,true)
				draw_line(p+tail*0.35,p,Color("#c8f0cf",0.28+f*0.71),1.4,true)
		draw_circle(tip,3.6+f*2.0,Color(ink,0.32+0.47*f))
	elif mode == 5:
		var f := clampf(strike_clock/0.33,0.0,1.0)
		if strike == "sweep":
			# This is the moving edge and airborne sparks AFTER release, not a warning sector.
			var now := angle-SECTOR_HALF+2.0*SECTOR_HALF*f
			var points := PackedVector2Array()
			for i in range(12):
				var n := float(i)/11.0
				var v := Vector2.from_angle(now-n*0.76)*89.0
				points.append(Vector2(v.x,v.y*0.79-17.0))
			draw_polyline(points,Color("#a2744e",(1.0-f)*0.57),4.2,true)
			draw_polyline(points,Color("#f6db9b",(1.0-f)*0.92),1.4,true)
		else:
			var tail := -facing*(22.0+f*40.0)
			for i in range(4):
				var p := facing.orthogonal()*(float(i)-1.5)*6.5
				draw_line(p+Vector2(0,-15),tail+p+Vector2(0,-11),Color(0.65,0.50,0.34,(1.0-f)*0.49),1.5,true)

func _draw_summoning() -> void:
	if mode == 4:
		var f := clampf(1.0-timer/SUMMON_TIME,0.0,1.0)
		if f < 0.015:
			return
		var source := Vector2(0,-79)
		for k in range(summoning.size()):
			var end := to_local(summoning[k])
			var arch := Vector2(0,-45.0-float(k%2)*18.0)
			var trail := PackedVector2Array([source])
			for j in range(1,22):
				var t := float(j)/21.0*f
				var bend := sin(t*PI)*arch+Vector2(sin(t*15.0-age*19.0)*5.0,cos(t*19.0-age*13.0)*4.0)*sin(t*PI)
				trail.append(source.lerp(end,t)+bend)
			draw_polyline(trail,Color("#315851",0.54),7.5,true)
			draw_polyline(trail,Color("#8bc4b1",0.79),2.4,true)
			draw_polyline(trail,Color("#cee6c9",0.73),0.8,true)
			var tip := trail[-1]
			draw_circle(tip,5.4,Color("#75b9a2",0.42))
			draw_circle(tip,2.4,Color("#d8f3d6",0.94))
			if f > 0.62:
				_draw_soil(end,(f-0.62)*1.67,0.62+f*0.38)
	for burst in soil:
		var f := float(burst.t)/0.75
		_draw_soil(to_local(burst.at),f,1.0-f)

func _draw_soil(p: Vector2, f: float, strength: float) -> void:
	for i in range(10):
		var n := float(i)
		var x := (n-4.5)*(2.3+11.0*f)
		var y := (13.0+fmod(n*12.3,36.0))*sin(f*PI)
		var color := Color("#a48f65",strength*0.60) if i%2==0 else Color("#8eb6a0",strength*0.65)
		draw_line(p+Vector2(x,-y*0.71),p+Vector2(x+n*0.55-2.8,-y-8.0),color,1.3+fmod(n,2.0),true)


func _launch_shards(heading: Vector2, index: int) -> void:
	var origin := stroke_origin+Vector2(0,-5)
	for wing: float in [-0.39,0.0,0.39]:
		var aim := heading.rotated(wing+float(index)*0.055)
		shards.append({"p":origin+aim*17.0,"v":aim,"t":0.0,"seed":wing*6.0+float(index)})
	_scatter(origin,heading,20,Color("#84cabe"))
	combat_cue.emit(&"boss_fire",origin)

func _tick_shards(delta: float) -> void:
	if shard_count > 0:
		shard_delay -= delta
		if shard_delay <= 0.0:
			_launch_shards(Vector2.from_angle(angle).rotated(0.25),1)
			shard_count = 0
	for i in range(shards.size()-1,-1,-1):
		var bolt := shards[i]
		var old: Vector2 = bolt.p
		bolt.t += delta
		bolt.p = old+Vector2(bolt.v)*190.0*delta
		if bolt.t > 1.72 or Vector2(bolt.p).distance_to(arena_center) > arena_radius+15.0:
			shards.remove_at(i)
			continue
		if fire_contact <= 0.0 and bolt.t > 0.07:
			var near := Geometry2D.get_closest_point_to_segment(target.global_position,old,bolt.p)
			if target.global_position.distance_to(near) < 12.0:
				fire_contact = 0.52
				_damage(16,"осколок морока",old)
				_scatter(bolt.p,bolt.v,9,Color("#b8ead2"))
				shards.remove_at(i)

func _draw_shards() -> void:
	for bolt in shards:
		var aim: Vector2 = bolt.v
		var side := aim.orthogonal()
		var pt := to_local(bolt.p)+Vector2(0,-16)
		var heat := minf(1.0,float(bolt.t)*15.0)*(1.0-smoothstep(1.4,1.72,float(bolt.t)))
		for strand in range(3):
			var trail := PackedVector2Array()
			for i in range(14):
				var t := float(i)/13.0
				var wobble := sin(t*7.0+age*16.0+float(strand)*2.09+float(bolt.seed))*t*6.0
				trail.append(pt-aim*t*43.0+side*wobble+Vector2(0,-t*7.5))
			draw_polyline(trail,Color("#36665f",heat*0.6),4.0,true)
			draw_polyline(trail,Color("#a4dec5",heat*0.76),1.05,true)
		draw_colored_polygon(PackedVector2Array([pt+aim*11.0,pt+side*5.2,pt-aim*9.0,pt-side*5.2]),Color("#cff8d6",heat))
		draw_line(pt-aim*8.0,pt+aim*8.0,Color("#f1ffe1",heat),1.6,true)

func _draw_fire() -> void:
	for wave in flames:
		var p := to_local(wave.pos)
		var heading: Vector2 = wave.v
		var across := heading.orthogonal()
		var life := float(wave.age)
		var seed := float(wave.seed)
		var heat := minf(life*11.0,1.0)*(1.0-smoothstep(1.04,1.39,life))
		if heat < 0.025:
			continue
		var ash := Color("#3b1d15",heat*0.60)
		draw_set_transform(p,heading.angle(),Vector2(1,0.67))
		draw_circle(Vector2.ZERO,17,ash)
		draw_set_transform(Vector2.ZERO)
		for i in range(5):
			var n := float(i)
			var root := p+across*(n-2.0)*6.0-heading*(2.3+n*1.8)
			var h := (15.0+sin(life*28.0+n*1.94+seed)*8.0+n*2.0)*heat
			var sway := sin(life*16.0+n*2.9+seed)*5.0
			var top := root+Vector2(clampf(sway-heading.x*3.4,-5.0,5.0),-h)
			draw_colored_polygon(PackedVector2Array([root+Vector2(-6,1),root+Vector2(-5,-h*.45),top,root+Vector2(6,-h*.27),root+Vector2(5,1)]),Color("#bc3f21",heat*0.91))
			draw_colored_polygon(PackedVector2Array([root+Vector2(-3,0),root+Vector2(-2,-h*.4),top.lerp(root,0.25)+Vector2(2,0),root+Vector2(3,-h*.28),root+Vector2(2,0)]),Color("#f79532",heat*0.95))
			draw_line(root+Vector2(0,-1),root+Vector2(sway*.3,-h*.52),Color("#ffe39f",heat*0.92),1.1,true)
			var ember := top+Vector2(sway*0.9,-3.0-fmod(life*29.0+n*5.3,14.0))
			draw_circle(ember,1.1,Color("#ffc65f",heat*0.77))

func react_blade_029(direction: Vector2, force: float) -> void:
	if health>0 and mode!=5 and not direction.is_zero_approx():
		blade_recoil = direction.normalized()*lerpf(0.8,2.8,force)