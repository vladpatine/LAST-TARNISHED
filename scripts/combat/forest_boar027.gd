extends Node2D

var blade_recoil := Vector2.ZERO
const VITALITY := preload("res://scripts/combat/enemy_vitality028.gd")
var vitality: VITALITY
## All seven boar poses come from the approved forest sheet; its charge commits direction.
signal defeated
signal footstep(at: Vector2, variant: StringName)

const BLACK := preload("res://assets/art/boar027/forest_boar.png")

const GROWL := preload("res://assets/audio/boar027/snort.wav")
const SNAP := preload("res://assets/audio/boar027/charge.wav")
const WHIMPER := preload("res://assets/audio/boar027/fall.wav")
const PAWS := [preload("res://assets/audio/wolves026/paw_a.wav"),preload("res://assets/audio/wolves026/paw_b.wav")]
const FRAME := Vector2(224,140)
const WINDUP := 0.67
const LEAP := 0.35
const RECOVER := 1.04
const REACH := 112.0
const BITE_RADIUS := 25.0

@export var target: Node2D
@onready var sprite: Sprite2D = $Sprite
@onready var voice: AudioStreamPlayer2D = $Voice
@onready var steps: AudioStreamPlayer2D = $Steps
var variant := &"boar_forest"
var health := 5
var move_speed := 86.0
var contact_damage := 13
var gait_frame := 0
var bite_hits := 0
var state := &"stalk"
var timer := 0.0
var hurt := 0.0
var gait := 0.0
var paw := 0
var hit_in_leap := false
var facing := 1.0
var heading := Vector2.RIGHT
var locked_aim := Vector2.RIGHT
var death_direction := Vector2.ZERO
var steering := Vector2.RIGHT
var steering_time := 0.0
var steering_side := 1.0
var solid_step := preload("res://scripts/input/act_solid_step.gd").new(10.0)

const BellStagger := preload("res://scripts/combat/bell_stagger030.gd")

func _ready() -> void:
	vitality = VITALITY.new()
	vitality.mount(self,-46)
	sprite.texture = BLACK
	steering_side = -1.0 if get_instance_id() % 2 == 0 else 1.0
	if is_instance_valid(target):
		_face(global_position.direction_to(target.global_position))
	if AudioServer.get_bus_index(&"ActEffects") >= 0:
		voice.bus = &"ActEffects"
		steps.bus = &"ActEffects"
	_pose(0)

func take_hit(amount: int) -> void:
	if health <= 0 or amount <= 0:
		return
	health -= amount
	vitality.sync(health)
	if health > 0:
		hurt = 0.12
		return
	health = 0
	state = &"death"
	remove_from_group("attack_targets")
	steps.stop()
	_sound(voice, WHIMPER,-12.5)
	if death_direction.is_zero_approx():
		death_direction = -heading
	_pose(5)
	var collapse := create_tween()
	collapse.tween_method(_collapse,0.0,1.0,0.40)
	collapse.tween_callback(_rest)
	defeated.emit()

func set_hit_direction(direction: Vector2) -> void:
	if not direction.is_zero_approx():
		death_direction = direction.normalized()

func _collapse(progress: float) -> void:
	_pose(5 if progress < 0.26 else 6)
	sprite.position = Vector2.ZERO + death_direction * progress * 8.0
	sprite.rotation = lerpf(0.18 * facing, 0.0, progress)
	sprite.scale.y = 0.53 * lerpf(1.08,1.0,progress)

func _rest() -> void:
	state = &"remains"
	z_index = 1
	queue_redraw()
	set_physics_process(false)

func _physics_process(delta: float) -> void:
	if health <= 0 or not is_instance_valid(target):
		return
	if BellStagger.tick(self,delta):
		steps.stop()
		return
	hurt = maxf(0.0,hurt-delta)
	blade_recoil = blade_recoil.move_toward(Vector2.ZERO,delta*44.0)
	timer = maxf(0.0,timer-delta)
	var at := target.global_position
	var toward := global_position.direction_to(at)
	var distance := global_position.distance_to(at)
	match state:
		&"wind":
			_pose(4)
			sprite.position = -locked_aim * 3.5 * sin((1.0-timer/WINDUP)*PI)
			if timer <= 0.0:
				state = &"leap"
				timer = LEAP
				hit_in_leap = false
				_sound(voice,SNAP,-10.0)
		&"leap":
			var from := global_position
			_move(locked_aim * 390.0 * delta)
			_pose(3)
			sprite.position.y = -2.0 * sin((1.0-timer/LEAP)*PI)
			var nearest := Geometry2D.get_closest_point_to_segment(at,from,global_position) if not from.is_equal_approx(global_position) else from
			if not hit_in_leap and nearest.distance_to(at) < BITE_RADIUS and _clear_to(at):
				hit_in_leap = true
				bite_hits += 1
				target.take_damage(contact_damage,"Лесной вепрь",locked_aim)
			if timer <= 0.0:
				state = &"recover"
				timer = RECOVER
		&"recover":
			_face(toward)
			var lateral := toward.orthogonal()*steering_side
			var recoil := (lateral*0.55-toward*0.82).normalized()
			var moved := _move(recoil * move_speed * 0.55 * delta) if distance < 89.0 else Vector2.ZERO
			_gait_pose(moved)
			if timer <= 0.0:
				state = &"stalk"
		_:
			if distance <= REACH and _clear_to(at):
				_face(toward)
				locked_aim = toward if not toward.is_zero_approx() else heading
				timer = WINDUP
				state = &"wind"
				_sound(voice,GROWL,-15.0)
				_pose(4)
			else:
				_follow(toward,distance,delta)
	queue_redraw()

func _follow(toward: Vector2,distance: float,delta: float) -> void:
	steering_time -= delta
	var space := get_world_2d().direct_space_state
	if steering_time <= 0.0:
		steering_time = 0.17
		var aim := toward
		var avoid := Vector2.ZERO
		for peer in get_tree().get_nodes_in_group("attack_targets"):
			if peer == self or not is_instance_valid(peer) or not peer is Node2D:
				continue
			var diff: Vector2 = global_position - peer.global_position
			var gap := diff.length()
			if gap > 0.1 and gap < 39.0:
				avoid += diff / gap * (1.0-gap/39.0)
		var try_heading := (aim + avoid.limit_length(0.63)).normalized()
		steering = try_heading
		if solid_step.move(space,global_position,try_heading*34.0).length_squared()<770.0:
			for a: float in [0.62,1.06,1.52,1.90,2.38]:
				var got := false
				for s: float in [steering_side,-steering_side]:
					try_heading = aim.rotated(a*s)
					if solid_step.move(space,global_position,try_heading*42.0).length_squared()>=1296.0:
						steering = try_heading
						steering_side = s
						got = true
						break
				if got:
					break
	var speed := move_speed * (1.12 if distance > 135.0 else 0.91)
	var pace := float(target.call("ground_speed_at",global_position)) if target.has_method("ground_speed_at") else 1.0
	var moved := _move(steering * minf(speed*pace*delta,maxf(2.0,distance-25.0)))
	_face(moved.normalized() if moved.length_squared() > 0.0009 else toward)
	_gait_pose(moved)

func _move(motion: Vector2) -> Vector2:
	var moved := solid_step.move(get_world_2d().direct_space_state,global_position,motion)
	global_position += moved
	return moved

func _clear_to(at: Vector2) -> bool:
	if at.distance_squared_to(global_position)<0.01:
		return true
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position,at,2)).is_empty()

func _face(dir: Vector2) -> void:
	if dir.is_zero_approx():
		return
	heading = Vector2.from_angle(lerp_angle(heading.angle(),dir.angle(),0.19))
	if absf(heading.x)>0.22:
		facing = signf(heading.x)

func _gait_pose(actual: Vector2) -> void:
	if actual.length_squared()<0.012:
		_pose(0)
		return
	gait += actual.length()/57.0
	const SEQUENCE := [1,2,0,0,2,1,0,0]
	_pose(SEQUENCE[floori(fposmod(gait,1.0)*SEQUENCE.size())])
	var new_paw := floori(gait*2.0)
	if new_paw != paw:
		paw = new_paw
		_sound(steps,PAWS[posmod(paw,2)],-30.0)
		var travel := actual.normalized()
		footstep.emit(global_position+travel*4.0+travel.orthogonal()*(3.0 if new_paw%2==0 else -3.0),variant)
	sprite.position.y -= 0.50 * absf(sin(gait * TAU))
func _pose(frame: int) -> void:
	gait_frame = frame
	sprite.region_rect = Rect2(Vector2(frame * FRAME.x,0),FRAME)
	sprite.flip_h = facing < 0.0
	sprite.scale = Vector2(0.53-0.081*absf(heading.y),0.53)
	sprite.rotation = 0.08 * heading.y * facing
	sprite.position = blade_recoil
	var flash := hurt/0.12 if is_instance_valid(target) and not target.get_meta("reduce_flashes",false) else 0.0
	sprite.self_modulate = Color(1.0 + flash * .20,1.0-flash*.15,1.0-flash*.15)

func _sound(player: AudioStreamPlayer2D,stream: AudioStream,level: float) -> void:
	player.stream = stream
	player.volume_db = level
	player.pitch_scale = (0.77 if player == steps else 0.97) * (0.95+0.025*float((paw+get_instance_id()) % 5))
	player.play()

func _draw() -> void:
	draw_set_transform(Vector2(0,1),0.0,Vector2(1.0,0.37))
	draw_circle(Vector2.ZERO,30.0 if health > 0 else 26.0,Color(0.025,0.023,0.022,0.34),true,-1.0,true)
	draw_set_transform(Vector2.ZERO)
func react_blade_029(direction: Vector2, force: float) -> void:
	if health > 0 and not direction.is_zero_approx():
		blade_recoil = direction.normalized()*lerpf(1.0,3.9,force) * (0.60 if variant == &"boar_ember" else 1.0)