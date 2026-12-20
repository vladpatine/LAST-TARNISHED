extends Node2D
## Queue visual events and temporary hit marks in the actual playfield, never HUD.
const BellStagger := preload("res://scripts/combat/bell_stagger030.gd")
const REACH := 155.0
const TRAVEL := 0.37
const PULSE_LIFE := 0.67
const DASH_LIFE := 0.37
const DAMAGE_MARK := &"act_bell_fracture"
const WALL_LAYER := 2
var runs: Node2D
var effects: Array[Dictionary] = []
var glows: Array[Dictionary] = []
var dash_sound: AudioStreamPlayer2D

func _ready() -> void:
	z_index = 7
	dash_sound = AudioStreamPlayer2D.new()
	dash_sound.bus = &"ActEffects"
	dash_sound.volume_db = -14.0
	dash_sound.max_distance = 500.0
	dash_sound.stream = _make_dash_sound()
	add_child(dash_sound)

func toll(from: Vector2) -> void:
	effects.append({"kind":1,"from":from,"age":0.0,"hit":{}})
	queue_redraw()

func sever(from: Vector2, to: Vector2) -> void:
	if from.distance_squared_to(to) <= 9.0:
		return
	effects.append({"kind":2,"from":from,"to":to,"age":0.0})
	dash_sound.global_position = to
	dash_sound.play()
	for foe in get_tree().get_nodes_in_group("attack_targets"):
		if foe.is_queued_for_deletion(): continue
		var nearest := Geometry2D.get_closest_point_to_segment(foe.global_position,from,to)
		if nearest.distance_squared_to(foe.global_position) > 23.0*23.0 or _wall(nearest,foe.global_position):
			continue
		if foe.has_method("set_hit_direction"):
			foe.set_hit_direction(from.direction_to(to))
		foe.take_hit(2)
		_mark(foe,2)
	queue_redraw()

func _physics_process(dt: float) -> void:
	if effects.is_empty() and glows.is_empty(): return
	for i in range(effects.size()-1,-1,-1):
		var fx := effects[i]
		var prev: float = fx.age
		fx.age += dt
		if fx.kind == 1 and prev < TRAVEL:
			_expand(fx,_radius(fx.age))
		if fx.age >= (PULSE_LIFE if fx.kind == 1 else DASH_LIFE):
			effects.remove_at(i)
	for i in range(glows.size()-1,-1,-1):
		glows[i].age += dt
		var marked = glows[i].foe
		if is_instance_valid(marked) and glows[i].kind == 1 and marked.has_meta(DAMAGE_MARK):
			if glows[i].age >= 3.0:
				marked.remove_meta(DAMAGE_MARK)
			else:
				marked.set_meta(DAMAGE_MARK,3.0-glows[i].age)
		if glows[i].age >= (3.0 if glows[i].kind == 1 else 0.22) or not is_instance_valid(glows[i].foe):
			glows.remove_at(i)
	queue_redraw()

func _radius(age: float) -> float:
	return lerpf(8.0,REACH,pow(clampf(age/TRAVEL,0.0,1.0),0.78))

func _expand(fx: Dictionary, radius: float) -> void:
	for foe in get_tree().get_nodes_in_group("attack_targets"):
		if foe.is_queued_for_deletion(): continue
		var id: int = foe.get_instance_id()
		var distance: float = fx.from.distance_to(foe.global_position)
		if distance > radius or fx.hit.has(id) or _wall(fx.from,foe.global_position): continue
		fx.hit[id] = true
		var hp: int = int(foe.get("health"))
		if hp <= 0: continue
		# The toll opens a target; even a one-HP foe needs a finishing attack.
		var chip := mini(hp-1,1)
		BellStagger.apply(foe)
		if chip > 0:
			foe.take_hit(chip)
		foe.set_meta(DAMAGE_MARK,3.0)
		_mark(foe,1)

func _mark(foe: Node2D, kind: int) -> void:
	if glows.size() >= 48: glows.pop_front()
	glows.append({"foe":foe,"kind":kind,"age":0.0})

func _wall(at: Vector2, end: Vector2) -> bool:
	if at.distance_squared_to(end) < 1.0: return false
	return not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at,end,WALL_LAYER)).is_empty()

var preview := PackedVector2Array()
var obstructed := false

func aim_step(hero: CharacterBody2D, direction: Vector2) -> void:
	var travel: Vector2 = direction * (107.0 + hero.equipped_stride)
	var hit := hero.move_and_collide(travel,true)
	obstructed = hit != null
	var end: Vector2 = hero.global_position + (hit.get_travel() if hit else travel)
	preview = PackedVector2Array([to_local(hero.global_position),to_local(end)])
	queue_redraw()

func clear_step() -> void:
	preview.clear()
	queue_redraw()

func _draw() -> void:
	if preview.size() == 2:
		var ink := Color("#e5a06e") if obstructed else Color("#adcdd1")
		var a := preview[0]
		var b := preview[1]
		var axis := a.direction_to(b)
		var cross := axis.orthogonal()*5.0
		if a.distance_to(b) > 14.0:
			draw_dashed_line(a+axis*12.0,b,Color(ink,0.72),1.6,5.0)
			draw_polyline(PackedVector2Array([b-axis*8.0+cross,b,b-axis*8.0-cross]),ink,2.0,true)
		if obstructed:
			draw_line(b-cross,b+cross,ink,3.0,true)
	var reduce := runs.get_meta("reduce_flashes",false) as bool if is_instance_valid(runs) else false
	var gain := 0.54 if reduce else 1.0
	for fx: Dictionary in effects:
		if fx.kind == 1: _bell_fx(fx,gain)
		else: _dash_fx(fx,gain)
	for m: Dictionary in glows:
		if not is_instance_valid(m.foe): continue
		if m.kind == 1 and (not m.foe.is_in_group("attack_targets") or not m.foe.has_meta(DAMAGE_MARK)): continue
		var c: Vector2 = to_local(m.foe.global_position)
		var life: float = m.age
		if m.kind == 1 and m.foe.has_meta(BellStagger.KEY):
			_stagger_crown(c,m.foe,life,gain)
		var tint := Color(0.87,0.71,0.38,gain*0.7) if m.kind == 1 else Color(0.77,0.92,0.94,gain*(1.0-life/.22))
		if m.kind == 1 and life > 0.21:
			var a := c+Vector2(0,-7)
			draw_polyline(PackedVector2Array([a+Vector2(-6,0),a+Vector2(-2,3),a+Vector2(2,0),a+Vector2(6,3)]),Color(tint,0.38*gain),1.3,true)
		else:
			for i in 6:
				var dir := Vector2.from_angle(i*TAU/6.0+0.34)
				draw_line(c+dir*(5.0+life*30.0),c+dir*(11.0+life*33.0),tint,1.25,true)

func _stagger_crown(c: Vector2, foe: Node2D, age: float, gain: float) -> void:
	var height := 71.0 if foe.has_signal("summon_requested") else (51.0 if foe.has_meta("optional_lair") else 40.0)
	var dot := c-Vector2(0,height)
	var time_left: float = float(foe.get_meta(BellStagger.KEY,0.0))
	var ink := Color(0.98,0.78,0.44,smoothstep(0.0,0.28,time_left)*0.8*gain)
	for i in 3:
		var phase := TAU*i/3.0+age*4.8
		var pos := dot+Vector2(cos(phase)*10.0,sin(phase)*3.5)
		draw_line(pos-Vector2(2,0),pos+Vector2(2,0),ink,1.2,true)
		draw_line(pos-Vector2(0,2),pos+Vector2(0,2),ink,1.2,true)

func _bell_fx(fx: Dictionary, gain: float) -> void:
	var age: float = fx.age
	var p: Vector2 = to_local(fx.from)
	var t := clampf(age/PULSE_LIFE,0.0,1.0)
	var wave := _radius(age)
	var decay := pow(1.0-t,1.3)*gain
	var brass := Color(0.83,0.65,0.35,decay*0.53)
	var smoke := Color(0.42,0.36,0.25,decay*0.33)
	if age < TRAVEL+0.09:
		for j in range(3):
			var r := maxf(2.0,wave-j*10.0)
			var shift: float = 0.21*j
			for i in range(9):
				var angle: float = TAU*i/9.0+shift+0.13*sin(i*2.137+j)
				var span := 0.40+0.25*fmod(i*0.361+j*0.37,1.0)
				var fragment := PackedVector2Array()
				for k in range(13):
					var f := float(k)/12.0
					var bearing := angle+f*span
					var scatter := sin(bearing*14.0+0.8*j)*1.38+cos(bearing*5.0-3.0*t)*2.2
					fragment.append(p+Vector2.from_angle(bearing)*maxf(1.0,r+scatter))
				var light := 0.43+0.57*fmod(i*0.612+0.4,1.0)
				draw_polyline(fragment,Color(smoke,smoke.a*light*0.58),6.4+j*1.3,true)
				draw_polyline(fragment,Color(brass,brass.a*light/(1.0+j*.9)),1.34 if j==0 else 1.0,true)
	for i in range(27):
		var q := fmod(i*.6217+0.31,1.0)
		var a: float = i*2.39996+0.4
		var dir := Vector2.from_angle(a)
		var dist := wave*(.39+.56*q)
		var c := p+dir*dist-Vector2(0,(9.0+q*32.0)*t)
		var spark := Vector2(sin(i*0.72)*4.0,-2.5-5.0*q)
		draw_line(c+spark*.22,c+spark,Color(0.95,0.77,0.47,decay*(0.21+q*0.52)),0.9,true)
	if age < .29:
		var lift := age/.29
		var c := p+Vector2(0,-11-lift*21.0)
		var ink := Color(.91,.79,.49,(1.0-lift)*gain*.86)
		var outline := PackedVector2Array([Vector2(-15,8),Vector2(-11,4),Vector2(-9,-5),Vector2(-5,-11),Vector2(0,-13),Vector2(5,-11),Vector2(9,-5),Vector2(11,4),Vector2(15,8),Vector2(-15,8)])
		for i in outline.size(): outline[i] += c
		draw_polyline(outline,ink,1.7,true)
		draw_circle(c+Vector2(0,11),2.4,ink,true,-1.0,true)

func _dash_fx(fx: Dictionary, gain: float) -> void:
	var a: Vector2 = to_local(fx.from)
	var b: Vector2 = to_local(fx.to)
	var dir := a.direction_to(b)
	var cross := dir.orthogonal()
	var u: float = fx.age/DASH_LIFE
	var dim := pow(1.0-u,2)*gain
	for j in range(3):
		var side := cross*(j-1)*5.0
		draw_polyline(PackedVector2Array([a.lerp(b,u*.44)+side*.3,a.lerp(b,.36)+side*.74,a.lerp(b,.76)+side,b+side*.15]),Color(.49,.68,.72,dim*(.43 if j==1 else .20)),3.2 if j==1 else 1.4,true)
	draw_line(a.lerp(b,.38+u*.35),b,Color(.86,.94,.95,dim*.84),1.5,true)
	for i in range(13):
		var side := cross*float(i%2*2-1)
		var c := a.lerp(b,.10+.81*fmod(i*.618,1.0))+side*(4.0+15.0*u)+dir*(5.0+17.0*u)
		draw_line(c,c+dir*(3.0+float(i%5)),Color(.70,.84,.85,dim*.55),1.0,true)

func _make_dash_sound() -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate*0.29)
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 28401
	var smooth := 0.0
	for i in frames:
		var t := float(i)/rate
		var noise := rng.randf_range(-1.0,1.0)
		smooth = lerpf(smooth,noise,0.075)
		var swell := smoothstep(0.0,0.075,t)*pow(1.0-t/0.29,1.9)
		var transient := exp(-42.0*absf(t-0.10))*(sin(TAU*(148.0*t-112.0*t*t))*0.30+noise*0.06)
		var v := (smooth*0.85+noise*.09)*swell+transient
		pcm.encode_s16(i*2,roundi(clampf(v,-1.0,1.0)*32760.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = pcm
	return stream

