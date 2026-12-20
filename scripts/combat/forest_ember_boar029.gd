extends "res://scripts/combat/forest_boar027.gd"
## Optional, leashed lair guardian. Trajectories lock at wind-up, not impact.
const BODY_SCALE := 1.30
const AWAKE := 167.0
const LEASH := 200.0
const RETURN_FROM := 284.0
const STOMP_TELL := 0.85
const CHARGE_TELL := 0.74
const CHARGE_TIME := 0.46
const WAVE_SPEED := 255.0
const WAVE_RADIUS := 86.0
const RED_SHADE := preload("res://assets/art/boar027/ember_coat029.gdshader")
const STOMP := preload("res://assets/audio/boar027/stomp029.wav")

var home := Vector2.ZERO
var engage_count := 0
var casts := 0
var last_cast := &""
var wave_age := 1.0
var wave_origin := Vector2.ZERO
var wave_hit := false
var wake_distance := 0.0
var embers: Array[Dictionary] = []
var visual_time := 0.0
var have_home := false

func _ready() -> void:
	solid_step = preload("res://scripts/input/act_solid_step.gd").new(13.5)
	super._ready()
	home = global_position
	have_home = true
	vitality.position.y = -91.0
	vitality.scale = Vector2(1.35,1.22)
	var coat := ShaderMaterial.new()
	coat.shader = RED_SHADE
	sprite.material = coat

func take_hit(amount: int) -> void:
	# Braced hide keeps early crit/relic chains from erasing the encounter.
	var exposed := state == &"ember_recover" or state == &"stomp_impact" or has_meta(BellStagger.KEY)
	var adjusted := amount
	if amount > 1:
		adjusted = mini(roundi(float(amount)*1.55),18) if exposed else mini(maxi(1,amount-1),8)
	super.take_hit(adjusted)
	if health <= 0:
		wave_age = 1.0
		embers.clear()
		queue_redraw()

func _physics_process(delta: float) -> void:
	if health <= 0 or not is_instance_valid(target):
		return
	visual_time += delta
	if BellStagger.tick(self,delta):
		steps.stop()
		queue_redraw()
		return
	wake_distance = home.distance_to(target.global_position)
	hurt = maxf(0.0,hurt-delta)
	blade_recoil = blade_recoil.move_toward(Vector2.ZERO,delta*58.0)
	timer = maxf(0.0,timer-delta)
	var at := target.global_position
	var towards := global_position.direction_to(at)
	var distance := global_position.distance_to(at)
	_tick_magic(delta,at)
	if home.distance_to(at) > RETURN_FROM and state != &"ember_charge" and state != &"stomp_impact":
		state = &"return"
	if state == &"return":
		var heading_home := global_position.direction_to(home)
		_face(heading_home)
		_gait_pose(_move(heading_home*minf(move_speed*delta,global_position.distance_to(home))))
		if global_position.distance_to(home)<8.0:
			state = &"stalk"
			_pose(0)
		queue_redraw()
		return
	match state:
		&"stomp_tell":
			var phase := 1.0-timer/STOMP_TELL
			_pose(4 if phase<0.36 else 2)
			sprite.position.y -= 11.0*sin(clampf(phase,0.0,1.0)*PI)
			if timer <= 0.0:
				state = &"stomp_impact"
				timer = 0.95
				wave_origin = global_position
				wave_age = 0.0
				wave_hit = false
				_sound(voice,STOMP,-7.0)
				_cinders(21,wave_origin,Vector2.ZERO,75.0,true)
		&"stomp_impact":
			_pose(3 if timer>0.69 else 0)
			if timer <= 0.0:
				state = &"stalk"
		&"ember_tell":
			var phase := 1.0-timer/CHARGE_TELL
			_pose(4)
			sprite.position -= locked_aim*(sin(phase*PI)*3.8)
			if timer <= 0.0:
				state = &"ember_charge"
				timer = CHARGE_TIME
				hit_in_leap = false
				_sound(voice,SNAP,-7.0)
				_cinders(15,global_position,-locked_aim,85.0,false)
		&"ember_charge":
			var from := global_position
			var moved := _move_in_lair(locked_aim*415.0*delta)
			_pose(3)
			sprite.position.y -= 3.5*sin(clampf(1.0-timer/CHARGE_TIME,0.0,1.0)*PI)
			if moved.length_squared()>0.01 and posmod(int(visual_time*120.0),4)<2:
				_cinders(2,from,-locked_aim,45.0,false)
			var nearest := Geometry2D.get_closest_point_to_segment(at,from,global_position) if not from.is_equal_approx(global_position) else from
			if not hit_in_leap and nearest.distance_to(at)<26.0 and _clear_to(at):
				hit_in_leap = true
				bite_hits += 1
				_damage(23,"огненный разбег",locked_aim)
			if timer<=0.0 or moved.length_squared()<0.025:
				state = &"ember_recover"
				timer = 0.96
				_cinders(10,global_position,locked_aim,51.0,true)
		&"ember_recover":
			_pose(2 if timer>0.58 else 0)
			if timer <= 0.0:
				state = &"stalk"
		_:
			if distance <= AWAKE and _clear_to(at):
				if engage_count == 0:
					engage_count += 1
				var ground := casts%2==0
				if distance <= (70.0 if ground else 154.0):
					_begin_cast(ground,towards)
				else:
					_follow(towards,distance,delta)
			else:
				_pose(0)
	queue_redraw()

func _move(motion: Vector2) -> Vector2:
	if not have_home:
		return super._move(motion)
	return _move_in_lair(motion)

func _move_in_lair(motion: Vector2) -> Vector2:
	var from := global_position
	var dest := home+((from+motion)-home).limit_length(LEASH)
	return super._move(dest-from)

func _begin_cast(ground: bool, toward: Vector2) -> void:
	casts += 1
	locked_aim = toward if not toward.is_zero_approx() else heading
	heading = locked_aim
	if absf(heading.x)>0.2:
		facing = signf(heading.x)
	last_cast = &"stomp" if ground else &"ember"
	state = &"stomp_tell" if ground else &"ember_tell"
	timer = STOMP_TELL if ground else CHARGE_TELL
	steps.stop()
	_sound(voice,GROWL,-10.0)
	_pose(4)


func _tick_magic(delta: float, at: Vector2) -> void:
	if wave_age < 0.62:
		var old_radius := minf(wave_age*WAVE_SPEED,WAVE_RADIUS)
		wave_age += delta
		var radius := minf(wave_age*WAVE_SPEED,WAVE_RADIUS)
		var distance := wave_origin.distance_to(at)
		if not wave_hit and old_radius < WAVE_RADIUS and distance <= radius+10.0 and distance >= maxf(0.0,old_radius-10.0) and _clear_to(at):
			wave_hit = true
			_damage(19,"удар земли",wave_origin.direction_to(at))
	for i in range(embers.size()-1,-1,-1):
		var bit := embers[i]
		bit.t += delta
		if bit.t >= bit.life:
			embers.remove_at(i)
		else:
			bit.p += bit.v*delta
			bit.v *= 1.0-delta*2.0

func _damage(amount: int, label: String, aim: Vector2) -> void:
	if target.has_method("take_damage"):
		target.call("take_damage",amount,"Багровый вепрь: "+label,aim)

func _cinders(count: int, at: Vector2, trailing: Vector2, speed: float, ash: bool) -> void:
	for i in range(count):
		if embers.size()>=64:
			break
		var a := float(i)*2.399+visual_time*1.7
		var f := 0.39+0.61*fposmod(float(i)*0.331,1.0)
		var v := (Vector2.from_angle(a)*f+trailing*0.59)*speed
		embers.append({"p":at,"v":v,"t":0.0,"life":0.24+f*0.47,"height":13.0+f*24.0,"ash":ash})

func _pose(frame: int) -> void:
	super._pose(frame)
	sprite.scale *= BODY_SCALE

func _collapse(progress: float) -> void:
	super._collapse(progress)
	sprite.scale.y *= BODY_SCALE

func _draw() -> void:
	super._draw()
	if health <= 0:
		return
	if engage_count>0 and wake_distance<RETURN_FROM:
		var font := ThemeDB.fallback_font
		const TITLE := "БАГРОВЫЙ ВЕПРЬ"
		var width := font.get_string_size(TITLE,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		var p := Vector2(-width*0.5,-98.0)
		draw_string_outline(font,p,TITLE,HORIZONTAL_ALIGNMENT_LEFT,-1,10,2,Color("#1a1412cc"))
		draw_string(font,p,TITLE,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#f4c28ce0") if state in [&"stomp_impact",&"ember_recover"] else Color("#d2ac85e0"))
	if state in [&"stomp_tell",&"ember_tell"]:
		var charge := state == &"ember_tell"
		var f := 1.0-timer/(CHARGE_TELL if charge else STOMP_TELL)
		var tip := Vector2(30*facing,-23) if charge else Vector2(0,0)
		for i in range(8):
			var n := float(i)
			var a := n*2.4+f*5.0
			var p := tip+Vector2(cos(a)*17.0,sin(a)*5.0-13.0*f)*(1.0-f*0.45)
			draw_line(p,p+Vector2.from_angle(a)*(-4.0-f*2.0),Color("#ffa35c",0.18+f*0.62),1.25,true)
	if wave_age<0.60:
		var center := to_local(wave_origin)
		var ring_r := minf(wave_age*WAVE_SPEED,WAVE_RADIUS)
		var fade := 1.0-smoothstep(0.25,0.6,wave_age)
		for segment in range(12):
			var theta := float(segment)*TAU/12.0+sin(float(segment)*9.3)*0.13
			var line := PackedVector2Array()
			for j in range(6):
				var n := float(j)
				var noise := sin(n*2.7+theta*4.0)*2.1+cos(theta*7.0)*4.0
				var p := Vector2.from_angle(theta+n*0.055)*(ring_r+noise)
				line.append(center+p-Vector2(0,5.5*fade))
			draw_polyline(line,Color("#652d1d",fade*0.70),5.4,true)
			draw_polyline(line,Color("#f3a265",fade*0.76),1.3,true)
	if state == &"ember_charge":
		var muzzle := Vector2(38.0*facing,-32.0)
		for plume in range(7):
			var n := float(plume)
			var a := visual_time*14.0+n*2.1
			var base := muzzle-locked_aim*(6.0*n)
			var head := base+Vector2(4.0*sin(a),-13.0-4.0*cos(a))
			var root := base+Vector2(0,3.0)
			draw_colored_polygon(PackedVector2Array([root+Vector2(-4,0),head,root+Vector2(4,0)]),Color("#ae4e2c",0.68-n*0.07))
			draw_line(root,head.lerp(root,0.4),Color("#ffc384",0.77-n*0.08),1.25,true)
	for bit in embers:
		var f := float(bit.t)/float(bit.life)
		var p := to_local(bit.p)-Vector2(0,sin(f*PI)*float(bit.height))
		var ink := Color("#908271") if bit.ash else Color("#ffc374")
		draw_line(p,p-Vector2(bit.v)*0.054,Color(ink,1.0-f),1.4,true)
