extends Node2D

var visual_heading := Vector2.RIGHT
var contact_queued := false
var contact_point := Vector2.ZERO
var blade_recoil := Vector2.ZERO
var vitality := preload("res://scripts/combat/enemy_vitality028.gd").new()

signal defeated
signal footstep(at: Vector2, variant: StringName)

const GAIT_CELL := Vector2(160,170)
const GAITS := {
	&"skeleton": preload("res://assets/art/motion024/skeleton.png"),
	&"bone_warrior": preload("res://assets/art/motion024/bone_warrior.png"),
	&"armored_knight": preload("res://assets/art/motion024/armored_knight.png"),
	&"grave_champion": preload("res://assets/art/motion024/grave_champion.png")
}

# stop radius, reach, windup, recovery
const ATTACKS := {
	&"skeleton": Vector4(24.0, 36.0, 0.30, 0.62),
	&"bone_warrior": Vector4(42.0, 50.0, 0.49, 1.06),
	&"armored_knight": Vector4(47.0, 62.0, 0.75, 1.16),
	&"grave_champion": Vector4(46.0, 62.0, 0.68, 1.12),
}
const DAMAGE_NAMES := {
	&"skeleton": "Скелет",
	&"bone_warrior": "Костяной воин",
	&"armored_knight": "Бронированный рыцарь",
	&"grave_champion": "Могильный чемпион",
}
const FOOT_LINE: = 17.0
const REMAINS_LAYER: = 1
const ART: = {
	&"skeleton": [
		preload("res://assets/art/enemies/skeleton_alive.png"), 
		preload("res://assets/art/enemies/skeleton_remains.png"), 55.0, 27.0, 0.02, 0.62, 0.24, Vector2(3.0, 6.0), Vector2(1.13, 0.63)
	], 
	&"bone_warrior": [
		preload("res://assets/art/enemies/bone_warrior_alive.png"), 
		preload("res://assets/art/enemies/bone_warrior_remains.png"), 58.0, 30.0, 0.02, -1.02, 0.19, Vector2(-7.0, 4.0), Vector2(1.2, 0.73)
	], 
	&"armored_knight": [
		preload("res://assets/art/enemies/armored_knight_alive.png"), 
		preload("res://assets/art/enemies/armored_knight_remains.png"), 61.0, 32.0, 0.01, 0.48, 0.31, Vector2(4.0, 3.0), Vector2(1.06, 0.67)
	], 
	&"grave_champion": [
		preload("res://assets/art/enemies/grave_champion_alive.png"), 
		preload("res://assets/art/enemies/grave_champion_remains.png"), 69.0, 38.0, 0.07, -0.22, 0.4, Vector2(-2.0, 9.0), Vector2(1.0, 0.44)
	], 
}

@export var target: Node2D

@onready var sprite: Sprite2D = $Sprite

var variant: StringName = &"skeleton"
var health: = 3
var move_speed: = 82.0
var contact_damage: = 9
var hit_time: = 0.0
var steering_timer := 0.0
var steering_side := 1.0
var steering := Vector2.ZERO
var stride: = 0.0
var facing: = 1.0
var swing_wind := 0.0
var guard_left := 0.0
var guard_aim := Vector2.RIGHT
var swing_recover := 0.0
var swing_aim := Vector2.RIGHT
var last_heading := Vector2.RIGHT
var anim_rest_scale := Vector2.ONE
var gait_phase := 0.0
var gait_plant := 0
var gait_moving := false
var gait_rush := false
var gait_settle := 0.0
var closing_time := 0.0
var death_direction := Vector2.ZERO
var gait_frame := 0
var gait_view := 0
var peer_cache: Array[Node] = []


var corner_lock := 0.0
var corner_steer := Vector2.ZERO
var solid_step := preload("res://scripts/input/act_solid_step.gd").new(9.0)

func _ready() -> void :
	var art: Array = ART[variant]
	vitality.mount(self,-47.0-(float(art[2])-55.0)*0.55)
	sprite.texture = art[0]
	sprite.scale = Vector2.ONE * (float(art[2]) / sprite.texture.get_height())

	sprite.offset = Vector2(sprite.texture.get_width() * -0.07, sprite.texture.get_height() * (-0.5 + float(art[4])))
	anim_rest_scale = sprite.scale
	steering_side = -1.0 if get_instance_id() % 2 == 0 else 1.0
	gait_phase = float(get_instance_id() % 5) * 0.091
	gait_plant = floori(gait_phase*2.0)
	_pose_sprite()

func set_hit_direction(direction: Vector2) -> void:
	if not direction.is_zero_approx():
		death_direction = direction.normalized()

func _draw() -> void:
	if health <= 0 or has_meta(&"bell_stagger_030"): return
	if guard_left > 0.0 or (variant == &"grave_champion" and swing_wind > 0.0):
		var dir := guard_aim if guard_left>0 else swing_aim
		var p := dir*10.0-Vector2(0,20)
		var rim := PackedVector2Array([p+Vector2(-6,-6),p+Vector2(0,-9),p+Vector2(6,-6),p+Vector2(5,3),p+Vector2(0,9),p+Vector2(-5,3),p+Vector2(-6,-6)])
		draw_colored_polygon(rim.slice(0,6),Color("#362b24"))
		draw_polyline(rim,Color("#b59562"),1.25,true)
		draw_line(p-Vector2(0,7),p+Vector2(0,6),Color("#776850"),1.3,true)
		draw_circle(p,2.4,Color("#988365"))
	elif swing_wind>0 and swing_wind<0.24:
		var p := Vector2(facing*8,-32)-swing_aim*4
		draw_line(p+Vector2(-2,4),p+Vector2(3,-5),Color(.97,.75,.46,.76*sin(PI*swing_wind/.24)),1.8,true)

func blocks_basic_strike(attacker: Vector2, style: int) -> bool:
	if has_meta(&"bell_stagger_030"): return false
	var to_hitter := global_position.direction_to(attacker)
	if style == 3:
		return false
	if variant == &"bone_warrior":
		return guard_left > 0.0 and guard_aim.dot(to_hitter) > 0.58
	return variant == &"grave_champion" and swing_wind > 0.0 and swing_aim.dot(to_hitter) > 0.65

func take_hit(amount: int) -> void :
	if health <= 0:
		return
	health -= amount
	vitality.sync(health)
	if health <= 0:
		_die()
		return
	hit_time = 0.16


func _die() -> void :

	remove_from_group("attack_targets")
	set_physics_process(false)
	swing_wind = 0.0
	guard_left = 0.0
	queue_redraw()
	var art: Array = ART[variant]
	var duration := maxf(0.24,float(art[6]))
	sprite.self_modulate = Color.WHITE
	if death_direction.is_zero_approx():
		death_direction = -global_position.direction_to(target.global_position) if is_instance_valid(target) else Vector2(facing,0)
	if absf(death_direction.x) > 0.12:
		facing = signf(death_direction.x)
	var anim := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	anim.tween_method(_collapse_pose,0.0,1.0,duration)
	anim.tween_callback(_leave_remains)
	defeated.emit()

func _collapse_pose(progress: float) -> void:
	_gait_texture(15+mini(3,floori(progress*4.0)))
	sprite.position = Vector2(0,FOOT_LINE) + death_direction*progress*7.0


func _leave_remains() -> void :
	var art: Array = ART[variant]
	z_index = REMAINS_LAYER
	sprite.position = Vector2(0,FOOT_LINE) + death_direction*7.0
	sprite.rotation = 0.0
	sprite.region_enabled = false
	sprite.texture = art[1]
	sprite.offset = Vector2.ZERO
	sprite.scale = Vector2.ONE * (float(art[3]) / sprite.texture.get_height())


const BellStagger := preload("res://scripts/combat/bell_stagger030.gd")

func _physics_process(delta: float) -> void :
	if BellStagger.tick(self,delta):
		_update_gait(Vector2.ZERO,delta,0.0)
		_pose_sprite()
		queue_redraw()
		return
	hit_time = maxf(0.0, hit_time - delta)
	blade_recoil = blade_recoil.move_toward(Vector2.ZERO,delta*40.0)
	if not is_instance_valid(target):
		_pose_sprite()
		return

	var previous_position := global_position
	var toward: = target.global_position - global_position
	var distance: = toward.length()
	var profile: Vector4 = ATTACKS[variant]
	swing_recover = maxf(0.0, swing_recover - delta)
	if guard_left > 0.0:
		guard_left = maxf(0.0, guard_left - delta)
		if guard_left == 0.0:
			if distance <= profile.y and not _trunk_ahead(toward.normalized(), distance):
				swing_aim = toward.normalized() if distance > 1.0 else guard_aim
				swing_wind = profile.z
			else:
				swing_recover = 0.48
		_update_gait(Vector2.ZERO,delta,distance)
		_pose_sprite()
		queue_redraw()
		return
	if swing_wind > 0.0:
		swing_wind = maxf(0.0, swing_wind - delta)
		if swing_wind == 0.0:
			var in_arc := distance < 1.0 or swing_aim.dot(toward.normalized()) >= _swing_dot()
			if distance <= profile.y and in_arc and not _trunk_ahead(toward.normalized(), distance):
				if variant == &"armored_knight":
					target.take_damage(contact_damage, String(DAMAGE_NAMES[variant]), toward.normalized() if distance > 1.0 else swing_aim, 26.0)
				else:
					target.take_damage(contact_damage, String(DAMAGE_NAMES[variant]), swing_aim)
			swing_recover = profile.w
		_update_gait(Vector2.ZERO,delta,distance)
		_pose_sprite()
		queue_redraw()
		return
	var travel_speed := move_speed * (1.16 if variant == &"skeleton" else (0.78 if variant == &"bone_warrior" and distance < 92.0 else 1.0))
	var step := clampf(distance - profile.x, 0.0, travel_speed * delta)
	if variant == &"bone_warrior" and swing_recover > 0.25 and distance < profile.y + 18.0 and distance >= profile.x:
		step = 0.0
	var target_blocked := _trunk_ahead(toward.normalized(), minf(distance,145.0))
	if target_blocked and distance > 6.0:
		step = travel_speed * delta
	corner_lock = maxf(0.0,corner_lock-delta)
	if step > 0.0:
		var heading := toward.normalized()
		steering_timer -= delta
		if steering_timer <= 0.0:
			steering_timer = 0.16
			peer_cache = get_tree().get_nodes_in_group("attack_targets")
			var spacing := Vector2.ZERO
			for peer in peer_cache:
				if not is_instance_valid(peer) or peer == self or not peer is Node2D:
					continue
				var gap: Vector2 = global_position - peer.global_position
				var gap_length := gap.length()
				if gap_length > 0.01 and gap_length < 28.0:
					spacing += gap / gap_length * (28.0 - gap_length) / 28.0
			steering = (heading + spacing.limit_length(0.53)).normalized()
		if target_blocked:
			if corner_lock <= 0.0:
				corner_steer = _corner_tangent(heading)
				corner_lock = 0.35
			steering = corner_steer
		else:
			corner_lock = 0.0
		var pace: float = float(target.call("ground_speed_at",global_position)) if target.has_method("ground_speed_at") else 1.0
		var travel := solid_step.move(get_world_2d().direct_space_state,global_position,steering * step * pace)
		if travel.length_squared() < step*step*0.25:
			for bias in [0.86*steering_side, -0.86*steering_side, 1.4*steering_side, -1.4*steering_side]:
				var slip := solid_step.move(get_world_2d().direct_space_state,global_position,steering.rotated(bias)*step*pace)
				if slip.length_squared() > travel.length_squared():
					travel = slip
				if travel.length_squared() > step*step*0.55:
					break
		global_position += travel
		stride += travel.length() * 0.16
	else:
		stride = move_toward(stride, roundf(stride / PI) * PI, delta * 12.0)
	if distance <= profile.y and swing_recover == 0.0 and not _trunk_ahead(toward.normalized(), distance):
		swing_aim = toward.normalized() if distance > 1.0 else Vector2(facing, 0.0)
		if variant == &"bone_warrior":
			guard_left = 0.42
			guard_aim = swing_aim
		else:
			swing_wind = profile.z
	_update_gait(global_position - previous_position,delta,distance)
	_pose_sprite()
	queue_redraw()


func _swing_dot() -> float:
	return 0.86 if variant == &"armored_knight" else 0.70

func _corner_tangent(heading: Vector2) -> Vector2:
	var space := get_world_2d().direct_space_state
	for angle in [0.65,1.06,1.55,2.00,2.42]:
		for sign_bias in [steering_side,-steering_side]:
			var trial := heading.rotated(angle*sign_bias)
			var sweep := solid_step.move(space,global_position,trial*26.0)
			if sweep.length_squared() >= 441.0:
				steering_side = sign_bias
				return trial
	return heading.rotated(steering_side * 1.57)

func _trunk_ahead(heading: Vector2, distance: float) -> bool:
	if distance < 0.1:
		return false
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + heading * distance, 2)
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func _update_gait(actual: Vector2, delta: float, distance_to_target: float) -> void:
	var traveled := actual.length()
	if traveled < 0.025:
		gait_moving = false
		gait_settle = maxf(0.0,gait_settle-delta)
		closing_time = 0.0
		return
	var orient_from_rest := not gait_moving and gait_settle <= 0.0
	gait_moving = true
	gait_settle = 0.092
	closing_time += delta
	gait_rush = closing_time > 0.36 and distance_to_target > 85.0
	_pick_gait_view(actual,1.0 if orient_from_rest else 1.0-exp(-12.0*delta))
	var span := 56.0
	match variant:
		&"skeleton": span = 47.0
		&"armored_knight": span = 60.0
		&"grave_champion": span = 66.0
	gait_phase += traveled / (span * (1.25 if gait_rush else 1.0))
	var plant := floori(gait_phase*2.0)
	if plant != gait_plant:
		gait_plant = plant
		var heading := actual.normalized()
		contact_point = global_position+heading*5.1+heading.orthogonal()*(2.6 if posmod(plant,2)==0 else -2.6)
		contact_queued = true

func _pick_gait_view(heading: Vector2, turn: float = 1.0) -> void:
	if heading.is_zero_approx():
		return
	var wanted := heading.angle()
	visual_heading = Vector2.from_angle(lerp_angle(visual_heading.angle(),wanted,turn))
	if absf(visual_heading.x) > 0.23:
		facing = signf(visual_heading.x)
	var cutoff := 0.73 if gait_view == 1 else 0.52
	gait_view = 0 if visual_heading.y >= cutoff else (2 if visual_heading.y <= -cutoff else 1)

func _gait_texture(frame: int) -> void:
	gait_frame = frame
	sprite.texture = GAITS[variant]
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(frame * GAIT_CELL.x, gait_view * GAIT_CELL.y),GAIT_CELL)
	sprite.scale = Vector2.ONE * (float(ART[variant][2]) / 145.0)
	sprite.offset = Vector2(0,-66)
	sprite.flip_h = gait_view == 1 and facing < 0.0

func _pose_sprite() -> void:
	var profile: Vector4 = ATTACKS[variant]
	var wind := 1.0 - swing_wind / profile.z if swing_wind > 0.0 else 0.0
	var recoil := clampf(swing_recover / profile.w, 0.0, 1.0)
	var frame := 0
	if guard_left > 0.0:
		_pick_gait_view(guard_aim)
		frame = 13
	elif swing_wind > 0.0:
		_pick_gait_view(swing_aim)
		frame = 13 if wind < 0.46 else 14
	elif gait_moving:
		frame = (7 if gait_rush else 1) + floori(fposmod(gait_phase,1.0)*6.0)
	elif gait_settle > 0.04 or recoil > 0.85:
		frame = 13
	_gait_texture(frame)
	sprite.rotation = -0.08 * facing * sin(wind * PI)
	# The actual silhouette warns about the blow: a backswing and planted lean,
	# followed by the armored body snapping forward; no painted danger radius.
	var anticipation := sin(wind*PI) if swing_wind > 0.0 else 0.0
	var follow_through := clampf((recoil-.83)/.17,0.0,1.0)
	sprite.position = Vector2(0,FOOT_LINE) - swing_aim*anticipation*3.0 + swing_aim*follow_through*4.2
	sprite.rotation += facing*0.10*follow_through
	var flash := 0.0 if is_instance_valid(target) and target.get_meta("reduce_flashes", false) else hit_time / 0.16
	sprite.self_modulate = Color(1.0 + flash * 0.20, 1.0 - flash * 0.13, 1.0 - flash * 0.19)
	sprite.position += blade_recoil
	if contact_queued:
		contact_queued = false
		if frame in [1,4,7,10]:
			footstep.emit(contact_point,variant)

func react_blade_029(direction: Vector2, force: float) -> void:
	if health <= 0 or direction.is_zero_approx():
		return
	var heavy := variant in [&"armored_knight",&"grave_champion"]
	var roll := direction.normalized()
	blade_recoil = roll * lerpf(1.6,4.7,force) * (0.60 if heavy else 1.0)
	var displacement := roll * lerpf(3.3,9.2,force) * (0.36 if heavy else 1.0)
	global_position += solid_step.move(get_world_2d().direct_space_state,global_position,displacement)
	if swing_wind > 0.11 and force >= (0.80 if heavy else 0.48):
		# The blow interrupts an early windup, never a completed strike.
		swing_wind = 0.0
		swing_recover = maxf(swing_recover,0.29 if heavy else 0.33)
	queue_redraw()