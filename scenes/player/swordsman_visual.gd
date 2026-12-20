extends Node2D

signal footstep(at: Vector2)

const GAIT: Texture2D = preload("res://assets/art/motion024/hero028.png")
const CELL := Vector2(160,170)
const CELL_SCALE := 0.329
const SETTLE_TIME := 0.095

const FRONT: = preload("res://assets/art/hero/body_front.png")
const QUARTER: = preload("res://assets/art/hero/body_threequarter.png")
const SIDE: = preload("res://assets/art/hero/body_side.png")
const BACK_QUARTER: = preload("res://assets/art/hero/body_backquarter.png")
const BACK: = preload("res://assets/art/hero/body_back.png")
const WIND: = preload("res://assets/art/hero/pose_wind.png")
const CUT: = preload("res://assets/art/hero/pose_cut.png")
const CLEAVE: = preload("res://assets/art/hero/pose_cleave.png")
const GEAR_ART := preload("res://scripts/ui/loot_art.gd")
const GEAR := preload("res://scripts/progression/act_items.gd")
const FALL: = [
	preload("res://assets/art/hero/fallen_stagger.png"), 
	preload("res://assets/art/hero/fallen_kneel.png"), 
	preload("res://assets/art/hero/fallen_drop.png"), 
	preload("res://assets/art/hero/fallen_side.png"), 
	preload("res://assets/art/hero/fallen_cloak.png"), 
]
const DEATH_POSES: = [[0, 1, 2, 4], [0, 3, 3], [0, 2, 4], [0, 1, 1, 4]]
const DEATH_DURATIONS: = [0.83, 0.69, 0.72, 1.05]
const SWING_DURATIONS: = [0.24, 0.29, 0.38, 0.34]
const ATTACK := preload("res://scripts/combat/player_auto_attack.gd")

func _contact_time() -> float:
	return ATTACK.MACE_TIMINGS[swing] if _weapon_kind == 1 else ATTACK.TIMINGS[swing]

func _swing_duration() -> float:
	return SWING_DURATIONS[swing] + (0.13 if _weapon_kind == 1 else 0.0)
const ZONES := [0.79, 0.64, 0.56, 0.44]
const TRAIL_COLORS: = [Color("#cabda3"), Color("#9ea7b0"), Color("#9f5949"), Color("#b68a60")]

var facing: = Vector2(0.75, 0.65).normalized()
var has_sword: = true
var pace: = 0.0
var stride: = 0.0
var swing: = 0
var swing_time: = 0.0
var attack_reach: = 66.0
var death: = -1
var death_progress: = 0.0
var hit_hold := 0.0
var hurt_time := 0.0
var hurt_dir := Vector2.ZERO
var dash_time := 0.0
var dash_offset := Vector2.ZERO
var dash_blocked := false
var _mirrored: = false
var _body: = FRONT
var _pose: Sprite2D
var step_span := 38.0
var foot_planted_world := Vector2.ZERO
var _hit_time := 0.0
var _hit_point := Vector2.ZERO
var _hit_direction := Vector2.RIGHT
var _hit_blocked := false
var _hit_weight := 0.0
var _heal_time := 0.0
var _contact_axis := Vector2.ZERO

var _weapon: Node2D
var _weapon_kind := 0
var _weapon_rarity := 0
var _weapon_glow_time := 0.0
var _armor: Sprite2D
var _cloak: Sprite2D
var _forearm: Node2D
var _hand_from := Vector2.ZERO
var _hand_target := Vector2.ZERO
var _motion_atlas: Dictionary = {}
var _weapon_id := "greatsword"
var _armor_id := ""
var _cloak_id := ""
var locomotion_phase := 0.0
var locomotion_speed := 0.0
var step_contact := -1
var movement_clock := 0.0
var settle_clock := 0.0
var draw_view := 0
var draw_frame := 0
var last_view := 0

func _ready() -> void :

	_pose = Sprite2D.new()
	_pose.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_pose)
	_weapon = Node2D.new()
	_weapon.draw.connect(_draw_held_weapon)
	add_child(_weapon)
	_forearm = Node2D.new()
	_forearm.z_index = 4
	_forearm.draw.connect(_draw_forearm)
	add_child(_forearm)
	_armor = Sprite2D.new()
	_cloak = Sprite2D.new()
	for garment in [_cloak,_armor]:
		garment.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(garment)
	_update_figure()

func update_motion(actual: Vector2, delta: float) -> void :
	if death >= 0:
		return

	var distance := actual.length()
	var effect_was_active := _hit_time > 0.0 or _heal_time > 0.0
	_hit_time = maxf(0.0,_hit_time-delta)
	_heal_time = maxf(0.0,_heal_time-delta)
	if effect_was_active or _hit_time > 0.0 or _heal_time > 0.0:
		queue_redraw()
	elif _hit_weight > 0.0:
		_hit_weight = 0.0
		queue_redraw()
	var moving := distance > 0.025
	var effects := dash_time > 0.0 or hurt_time > 0.0 or hit_hold > 0.0
	if has_sword and _weapon_rarity > 1 and is_instance_valid(_weapon):
		_weapon_glow_time = fposmod(_weapon_glow_time + delta, 128.0)
		_weapon.queue_redraw()
	dash_time = maxf(0.0, dash_time - delta)
	hurt_time = maxf(0.0, hurt_time - delta)
	hit_hold = maxf(0.0, hit_hold - delta)
	var was_active := movement_clock > 0.0 or settle_clock > 0.0 or swing_time > 0.0
	if hit_hold <= 0.0:
		swing_time = maxf(0.0, swing_time - delta)
		if swing_time <= 0.0:
			_contact_axis = Vector2.ZERO
	if moving and swing_time <= 0.0:
		var angle_error := facing.angle_to(actual)
		var turn_rate := 18.5 if absf(angle_error) > 1.7 else 13.5
		facing = facing.rotated(clampf(angle_error, -delta * turn_rate, delta * turn_rate))
	if moving:
		locomotion_speed = move_toward(locomotion_speed, distance / maxf(delta, 0.001), delta * 1100.0)
		if movement_clock <= 0.0:
			locomotion_phase = float(roundi(locomotion_phase * 2.0)) * 0.5
			step_contact = floori(locomotion_phase * 2.0)
		movement_clock += delta
		settle_clock = SETTLE_TIME
		# A planted foot travels backwards through local space at exactly the
		# measured ground speed. No time cap, no step ticks when blocked.
		var target_span := lerpf(24.0,43.0,smoothstep(42.0,160.0,locomotion_speed))
		target_span *= lerpf(1.0,0.89,pow(absf(actual.normalized().y),1.4))
		step_span = move_toward(step_span,target_span,delta*72.0)
		locomotion_phase += distance / (2.0 * step_span)
		var contact := floori(locomotion_phase * 2.0)
		if contact != step_contact:
			step_contact = contact
			if swing_time <= 0.0:
				var plant := 1.0 if posmod(contact,2) == 0 else -1.0
				foot_planted_world = global_position + _foot_at(plant).get("tip",Vector2.ZERO)
				footstep.emit(foot_planted_world)
	else:
		locomotion_speed = move_toward(locomotion_speed,0.0,delta * 1300.0)
		movement_clock = 0.0
		settle_clock = maxf(0.0, settle_clock - delta)
		if settle_clock <= 0.0:
			step_contact = -1
	if moving or was_active or effects:
		_update_figure()
		queue_redraw()

func set_sword_visible(equipped: bool) -> void :
	has_sword = equipped
	_update_figure()

func set_equipment(sword_id: String, armor_id: String, cloak_id: String) -> void:
	_weapon_id = sword_id
	_armor_id = armor_id
	_cloak_id = cloak_id
	if not is_instance_valid(_weapon):
		return
	var equipped := GEAR.materialize(sword_id)
	_weapon_kind = int(equipped.get("kind","") == "mace")
	_weapon_rarity = clampi(int(equipped.get("rarity",0)),0,4)
	_weapon.queue_redraw()
	_armor.texture = GEAR_ART.texture(armor_id)
	_cloak.texture = GEAR_ART.texture(cloak_id)
	_update_figure()

func show_strike(direction: Vector2, style: int, reach: float) -> void :
	if direction.length_squared() > 0.001:
		facing = direction.normalized()
	_contact_axis = Vector2.ZERO
	swing = clampi(style, 0, 3)
	attack_reach = reach
	swing_time = _swing_duration()
	_update_figure()
	queue_redraw()

func stop_strike() -> void:
	swing_time = 0.0
	_contact_axis = Vector2.ZERO
	_update_figure()
	queue_redraw()

func show_impact(_target: Node, blocked: bool) -> void:
	hit_hold = maxf(hit_hold,0.034 if blocked else 0.047)

func confirm_contact(point: Vector2, heading: Vector2, blocked: bool, weight: float) -> void:
	_hit_point = point
	_hit_direction = heading
	_hit_blocked = blocked
	_hit_weight = weight
	_hit_time = 0.23 if blocked else 0.27
	if swing_time > 0.0:
		# Put the edge on the exact contact pose, then decay into follow-through.
		swing_time = _swing_duration() - _contact_time()
		hit_hold = 0.029 if blocked else (0.062 if weight>0.7 else 0.047)
		var local := to_local(point)
		var hilt := Vector2(heading.x*9,-17+heading.y*8)
		_contact_axis = (local-hilt).normalized()
		facing = heading
		_update_figure()
	queue_redraw()

func show_healing() -> void:
	_heal_time = 0.65
	queue_redraw()

func show_hurt(direction: Vector2, heavy: bool) -> void:
	hurt_time = 0.25 if heavy else 0.12
	hurt_dir = direction

func show_dash(offset: Vector2, blocked: bool) -> void:
	dash_offset = offset
	dash_blocked = blocked
	dash_time = 0.24
	queue_redraw()

func play_death(style: int) -> void :
	death = clampi(style, 0, 3)
	death_progress = 0.0
	swing_time = 0.0
	modulate = Color.WHITE
	var anim: = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	anim.tween_method(_animate_death, 0.0, 1.0, DEATH_DURATIONS[death])
	await anim.finished
	_animate_death(1.0)

func _animate_death(progress: float) -> void :
	death_progress = progress
	_update_figure()
	queue_redraw()

func _place(texture: Texture2D, width: float, height: float, anchor: Vector2, at: Vector2, mirrored: bool) -> void :
	_pose.region_enabled = false
	_pose.texture = texture
	_pose.scale = Vector2(width, height) / texture.get_size()
	_pose.flip_h = mirrored
	_pose.offset = Vector2((0.5 - anchor.x) * (-1.0 if mirrored else 1.0), 0.5 - anchor.y) * texture.get_size()
	_pose.position = at

func _update_figure() -> void :
	if not is_instance_valid(_pose):
		return
	_mirrored = facing.x < -0.035
	_pose.rotation = 0.0
	_weapon.hide()
	_armor.hide()
	_cloak.hide()
	_forearm.hide()

	if death >= 0:

		_pose.self_modulate.a = 1.0
		var poses: Array = DEATH_POSES[death]
		var frame: = int(poses[mini(int(death_progress * poses.size()), poses.size() - 1)])
		var widths: = [32.0, 36.0, 44.0, 48.0, 51.0]
		var heights: = [48.0, 33.0, 25.0, 25.0, 23.0]
		var shift: = facing * (9.0 if death == 1 else 4.0) * death_progress
		_place(FALL[frame], widths[frame], heights[frame], Vector2(0.51, 0.72), Vector2(0, 7) + shift, _mirrored)
		_pose.rotation = -0.09 * death_progress if death == 1 else 0.0
		return

	# Eight headings: five rows, mirrored across the vertical axis. Keep a
	# small dead band at sector boundaries and carry step phase through turns.
	var angle := atan2(facing.y, absf(facing.x))
	var sector := clampi(roundi(angle / (PI / 4.0)), -2, 2)
	var prior: int = [2, 0, -2, 1, -1][last_view]
	if absf(angle - prior * PI / 4.0) < PI / 8.0 + 0.068:
		sector = prior
	draw_view = [2, 4, 1, 3, 0][sector + 2]
	_body = [FRONT, SIDE, BACK, QUARTER, BACK_QUARTER][draw_view]
	var new_flip := _mirrored and draw_view not in [0, 2]
	last_view = draw_view
	var index := floori(fposmod(locomotion_phase,1.0) * 8.0)
	if movement_clock > 0.0:
		draw_frame = 1 + index
	elif settle_clock > 0.041:
		draw_frame = 3 if index < 4 else 7
	else:
		draw_frame = 0
	# Full-body frames keep the pelvis tied to chest and boots.
	_pose.texture = GAIT
	_pose.region_enabled = true
	_pose.region_rect = Rect2(Vector2(draw_frame * CELL.x,draw_view * CELL.y),CELL)
	_pose.scale = Vector2.ONE * CELL_SCALE
	_pose.offset = Vector2(0,-66)
	_pose.flip_h = new_flip
	_pose.position = Vector2(0,10) + hurt_dir * hurt_time * 15.0
	_pose.self_modulate.a = 1.0
	var side_sign := -1.0 if _mirrored else 1.0
	if has_sword and swing_time > 0.0:
		var t := 1.0 - swing_time / _swing_duration()
		var contact := float(_contact_time()) / _swing_duration()
		var eased := 0.36*smoothstep(0.,contact,t) + 0.64*smoothstep(contact,1.0,t)
		var attack_from: float = [-1.47,1.42,-0.19,-1.98][swing]
		var attack_to: float = [1.09,-1.03,0.25,1.42][swing]
		var carry := facing.rotated(lerpf(attack_from,attack_to,eased))
		if _weapon_kind == 1:
			var lift := smoothstep(0.0,contact,t)
			carry = facing.rotated(lerpf(-1.92,0.0,lift) + 1.12*smoothstep(contact,1.0,t))
		if _contact_axis != Vector2.ZERO:
			carry = carry.lerp(_contact_axis,1.0-smoothstep(contact,0.84,t)).normalized()
		var lunge := facing * (10.0 if _weapon_kind == 1 else 8.0) * smoothstep(0.0,contact,t) * (1.0-smoothstep(contact,1.0,t))
		var attack_frame := 1 if t < contact else 5 if t < 0.84 else 0
		var key := draw_view*17+attack_frame
		if not _motion_atlas.has(key):
			var clean_pose := AtlasTexture.new()
			clean_pose.atlas = GAIT
			clean_pose.region = Rect2(Vector2(attack_frame*CELL.x,draw_view*CELL.y),CELL)
			clean_pose.filter_clip = true
			_motion_atlas[key] = clean_pose
		_pose.region_enabled = false
		_pose.texture = _motion_atlas[key]
		_pose.position += lunge
		_pose.rotation = sin(t*PI)*lerpf(-0.2,0.26,t)*side_sign

		# Weapon root is the same hand joint in every loadout. The inventory icon
		# never touches this rig; only two silhouettes are authored for the hero.
		var shoulder := Vector2(side_sign * (3.4 if draw_view == 1 else 7.4), -25.0).rotated(_pose.rotation) + (_pose.position-Vector2(0,10))
		var reach := sin(PI*clampf(t/maxf(contact,0.1)*0.53,0.0,1.0))
		var arm_axis := (Vector2(0,0.56) + carry*(0.64 + reach*0.4)).normalized()
		var grip := shoulder + arm_axis * (12.0 + reach*3.3)
		if _contact_axis != Vector2.ZERO:
			var toward := to_local(_hit_point) - shoulder
			grip = grip.lerp(shoulder + toward.normalized()*clampf(toward.length()-26.0,8.0,20.0),1.0-smoothstep(contact,0.86,t))
		var behind := draw_view in [2, 4] and carry.y < -0.19
		_place_weapon(grip,carry,behind)
		if _contact_axis != Vector2.ZERO:
			var align := 1.0-smoothstep(contact,0.88,t)
			var edge := to_local(_hit_point)-grip
			if edge.length_squared() > 9.0:
				_weapon.rotation = lerp_angle(_weapon.rotation,edge.angle(),align)

		_hand_from = shoulder
		_hand_target = grip
		_forearm.z_index = -2 if behind else 4
		_forearm.show()
		_forearm.queue_redraw()
		_place_outfit(lunge,reach)
		return
	if has_sword:
		var hand_bob := sin(locomotion_phase*TAU - 0.6) * 0.35 if draw_frame != 0 else 0.0
		var carry_grip := Vector2(side_sign * 9.0, -12.2 + hand_bob)
		var carry := Vector2(side_sign*0.76,0.65).normalized()
		match draw_view:
			1:
				carry_grip = Vector2(side_sign * 2.5, -7.6 + hand_bob)
				carry = Vector2(side_sign * 0.87, 0.49).normalized()
			3:
				carry_grip = Vector2(side_sign * 7.1, -11.3 + hand_bob)
				carry = Vector2(side_sign * 0.79, 0.61).normalized()
			4:
				carry_grip = Vector2(side_sign * 7.1, -10.8 + hand_bob)
				carry = Vector2(side_sign * 0.93, 0.36).normalized()
			2:
				carry_grip = Vector2(side_sign * 10.5, -10.4 + hand_bob)
				carry = Vector2(side_sign * 0.9, 0.44).normalized()
		if _weapon_kind == 1:
			carry = carry.lerp(Vector2(side_sign*0.62,0.78),0.52).normalized()
		_place_weapon(carry_grip+(_pose.position-Vector2(0,10)),carry,draw_view in [2, 4])
	_place_outfit(_pose.position-Vector2(0,10),0.0)

func _foot_at(side: float) -> Dictionary:
	var track := facing
	var across := Vector2(track.y,-track.x)
	var cycle := fposmod(locomotion_phase + (0.0 if side > 0.0 else 0.50),1.0)
	var stance := cycle < 0.50
	var swing_t := (cycle-0.5)*2.0
	var along := step_span*(0.5-cycle*2.0) if stance else step_span*(-0.5+smoothstep(0.0,1.0,swing_t))
	var rise := 0.0 if stance else sin(swing_t*PI)*5.2
	var tip := Vector2(0,7)+track*along+across*side*5.1
	tip.y -= rise
	# On stopping, let the trailing foot settle underneath the figure instead
	# of swapping from a full-stride frame directly to the idle sprite.
	if movement_clock <= 0.0:
		var weight := smoothstep(0.0, SETTLE_TIME, settle_clock)
		var idle := Vector2(0,7)+across*side*5.1+track*side*1.7
		tip = idle.lerp(tip,weight)
		rise *= weight
	return {"tip":tip,"lift":rise,"planted":stance and movement_clock>0.0}

func _draw_forearm() -> void:
	var axis := _hand_target - _hand_from
	var bend := _hand_from.lerp(_hand_target,0.50) + Vector2(-axis.y,axis.x).normalized()*1.8
	var cuff := bend.lerp(_hand_target,0.72)
	_forearm.draw_line(_hand_from,bend,Color("#171613"),4.9,true)
	_forearm.draw_line(bend,_hand_target,Color("#161410"),3.9,true)
	_forearm.draw_line(_hand_from,bend,Color("#4e4540"),3.5,true)
	_forearm.draw_line(bend,cuff,Color("#726250"),2.7,true)
	_forearm.draw_line(cuff,_hand_target,Color("#534437"),2.9,true)

func _place_weapon(grip: Vector2, blade: Vector2, behind: bool) -> void:
	_weapon.rotation = blade.angle()
	_weapon.scale = Vector2(1.32,1.0)
	_weapon.position = grip
	_weapon.z_index = -1 if behind else 5
	_weapon.show()
	_weapon.queue_redraw()

func _draw_held_weapon() -> void:
	# The blade/shaft is authored around the gripping hand, not the item icon.
	var w := _weapon
	if _weapon_kind == 0:
		w.draw_colored_polygon(PackedVector2Array([Vector2(1.1,-2.3),Vector2(17.7,-1.8),Vector2(23.8,-0.2),Vector2(17.9,1.7),Vector2(1.1,2.35)]),Color("#211f1c"))
		w.draw_colored_polygon(PackedVector2Array([Vector2(2.3,-1.75),Vector2(17.8,-1.43),Vector2(22.8,-0.25),Vector2(17.8,0.33),Vector2(2.3,0.55)]),Color("#a69a82"))
		w.draw_colored_polygon(PackedVector2Array([Vector2(2.3,0.35),Vector2(18.0,-0.3),Vector2(23.0,-0.25),Vector2(17.6,1.35),Vector2(2.3,1.77)]),Color("#625e56"))
		w.draw_line(Vector2(2.1,-1.75),Vector2(17.7,-1.45),Color("#c7c0ab"),0.84,true)
		w.draw_line(Vector2(1.4,-3.6),Vector2(2.07,3.47),Color("#43392b"),2.12,true)
		w.draw_line(Vector2(1.4,-3.46),Vector2(1.94,1.83),Color("#928063"),0.8,true)
	else:
		w.draw_line(Vector2(-4.5,0),Vector2(15.8,0),Color("#1b1814"),2.8,true)
		w.draw_line(Vector2(-3.1,-0.32),Vector2(15.8,-0.26),Color("#7b6650"),1.05,true)
		w.draw_colored_polygon(PackedVector2Array([Vector2(10.9,-2.4),Vector2(13.5,-4.5),Vector2(17.7,-4.0),Vector2(20.0,-1.9),Vector2(20.2,1.75),Vector2(17.3,4.32),Vector2(13.9,4.14),Vector2(10.9,2.37)]),Color("#292a26"))
		w.draw_colored_polygon(PackedVector2Array([Vector2(11.5,-2.1),Vector2(13.8,-3.8),Vector2(17.0,-3.6),Vector2(19.4,-1.92),Vector2(15.1,0.20),Vector2(12.6,-0.50)]),Color("#9a9583"))
		w.draw_colored_polygon(PackedVector2Array([Vector2(15.1,0.20),Vector2(19.4,-1.92),Vector2(19.18,1.44),Vector2(17.1,3.6),Vector2(14.9,2.9)]),Color("#5e5e54"))
		w.draw_line(Vector2(11.6,-2.0),Vector2(11.6,1.6),Color("#8e7960"),1.12,true)
	if _weapon_rarity > 0:
		_draw_weapon_glow()
	# Paint the leather grip and the knuckles last, wrapping OVER the shaft.
	w.draw_line(Vector2(-4.55,0),Vector2(0.6,0),Color("#2c221c"),2.45,true)
	w.draw_line(Vector2(-3.7,-0.42),Vector2(-0.66,-0.46),Color("#775f49"),0.87,true)
	w.draw_colored_polygon(PackedVector2Array([Vector2(-2.1,-1.4),Vector2(0.18,-1.37),Vector2(0.96,-0.4),Vector2(0.52,1.18),Vector2(-1.52,1.45)]),Color("#7a624b"))
	w.draw_line(Vector2(-1.67,-0.68),Vector2(0.34,-0.7),Color("#a08467"),0.59,true)

func _draw_weapon_glow() -> void:
	var w := _weapon
	var tint: Color = GEAR.COLORS[_weapon_rarity]
	var reduced := bool(get_parent().get_meta("reduce_flashes",false))
	var beat := 0.85 if reduced else 0.82 + 0.15*sin(_weapon_glow_time*6.0)
	var start := Vector2(5.0,-1.35) if _weapon_kind == 0 else Vector2(13.8,-3.6)
	var end := Vector2(21.7,-0.22) if _weapon_kind == 0 else Vector2(19.0,-1.4)
	if _weapon_rarity >= 2:
		w.draw_line(start,end,Color(tint,(0.08+0.027*_weapon_rarity)*beat),3.2,true)
	w.draw_line(start,end,Color(tint,(0.25+0.10*_weapon_rarity)*beat),0.78,true)
	if _weapon_rarity == 4 and not reduced:
		for i in range(3):
			var phase := fposmod(_weapon_glow_time*(1.14+0.19*i)+i*0.32,1.0)
			var base := start.lerp(end,0.43+0.23*i)
			var rise := Vector2(-2.1*phase,-4.1*phase)
			w.draw_line(base+rise,base+rise+Vector2(0.9,-1.35),Color(tint,0.47*sin(phase*PI)),1.0,true)

func _place_outfit(offset: Vector2, surge: float) -> void:
	var m := -1.0 if _mirrored else 1.0
	var sway := sin(locomotion_phase*TAU)*0.07 if movement_clock > 0.0 else 0.0
	if _cloak.texture != null:
		var trail := (-facing * 2.4*surge).limit_length(5.0)
		_cloak.position = offset + trail + Vector2(-m*5.5 if draw_view==1 else 0.0,-12.7)
		_cloak.scale = Vector2(0.75 if draw_view != 1 else 0.54,0.63)
		_cloak.rotation = sway + _pose.rotation*0.7
		_cloak.flip_h = _mirrored
		_cloak.z_index = 2 if draw_view in [2, 4] else (-1 if draw_view == 0 else 1)
		_cloak.show()
	if _armor.texture != null:
		_armor.position = offset + Vector2(m*1.0,-15.2)
		_armor.scale = Vector2(0.53 if draw_view != 1 else 0.38,0.40)
		_armor.rotation = _pose.rotation
		_armor.flip_h = _mirrored
		_armor.z_index = 1 if draw_view in [2, 4] else 2
		_armor.show()

func _draw() -> void :
	if _hit_time > 0.0:
		var origin := to_local(_hit_point)
		var t := clampf(_hit_time/(0.23 if _hit_blocked else 0.27),0.0,1.0)
		var quiet := bool(get_parent().get_meta("reduce_flashes",false))
		var dust := Color("#ecc084") if _hit_blocked else Color("#d3bd9b")
		var shadow := Color("#75594d") if _hit_blocked else Color("#928476")
		var count := 5 if quiet else (8 if _hit_weight > 0.6 else 6)
		for i in range(count):
			var ray := _hit_direction.rotated((i-count*.5)*.34)
			var spread := 5.5+float((i*17)%8) + _hit_weight*4
			var scatter := origin + ray*spread*(1.0-t) + Vector2(0,-4*(1.0-t*t))
			draw_line(scatter,scatter+ray*(1.8+3.4*t),Color(dust,t*.78),1.25 if i%2==0 else .84,true)
			draw_circle(scatter+Vector2(-2,3),1.4+1.2*(1-t),Color(shadow,.21*t),true,-1.0,true)
		if t>.72 and not quiet:
			draw_line(origin-Vector2(3,0),origin+Vector2(3,-1.5),Color(dust,.60*t),1.3,true)
	if _heal_time > 0.0:
		var k := _heal_time/.65
		for i in range(7):
			var x := (i-3)*4.1
			var y := -17.0-22.0*(1-k)+sin(i*.91)*5.0
			draw_circle(Vector2(x,y),1.5,Color(0.60,0.88,0.56,.62*k),true,-1.0,true)
	if dash_time > 0.0:
		var alpha := dash_time / 0.24
		var path_color := Color("#cea06d" if dash_blocked else "#829a9e", alpha * 0.7)
		draw_line(dash_offset, Vector2.ZERO, path_color, 2.4, true)
		if dash_blocked:
			draw_arc(Vector2.ZERO, 16.0 + 8.0 * (1.0 - alpha), 0, TAU, 20, path_color, 2.0, true)
