extends CharacterBody2D

signal health_changed(current: int)
signal joystick_changed(center: Vector2, offset: Vector2, active: bool)

var terrain_surface: Callable
var terrain_pace: Callable
var move_intent := Vector2.ZERO
var last_motion := Vector2.ZERO

const MAX_HEALTH: = 100
const MOVE_SPEED: = 160.0
const STICK_RADIUS: = 54.0
const STICK_DEAD_ZONE: = 7.0

var active_finger: = -1
var health: = MAX_HEALTH
var invulnerability: = 0.0
var stick_origin: = Vector2.ZERO
var stick_direction: = Vector2.ZERO
var dash_heading := Vector2.RIGHT
var last_dash_distance := 0.0
var last_knockback_distance := 0.0
var equipped_guard := 0
var equipped_stride := 0.0
var strike_plant := 0.0

func _ready() -> void :
	$AutoAttack.styled_swing.connect($Marker.show_strike)
	$AutoAttack.impact.connect($Marker.show_impact)
	$AutoAttack.edge_connected.connect($Marker.confirm_contact)
	$AutoAttack.cancelled.connect($Marker.stop_strike)

func set_weapon_equipped(equipped: bool) -> void :
	$AutoAttack.weapon_equipped = equipped
	$Marker.set_sword_visible(equipped)

func _physics_process(delta: float) -> void :
	var before: = global_position
	var direction := stick_direction
	if direction.is_zero_approx() and not OS.has_feature("mobile"):
		var east := Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
		var west := Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
		var south := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
		var north := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
		direction = Vector2(float(east) - float(west), float(south) - float(north)).limit_length(1.0)
	if not direction.is_zero_approx():
		dash_heading = direction.normalized()
	move_intent = direction
	var pace: float = float(terrain_pace.call(global_position)) if terrain_pace.is_valid() else 1.0
	if Input.is_physical_key_pressed(KEY_SHIFT):
		pace *= 0.66
	strike_plant = maxf(0.0,strike_plant-delta)
	velocity = direction * MOVE_SPEED * pace * (0.10 if strike_plant > 0.0 else 1.0)
	if not velocity.is_zero_approx():
		move_and_slide()
	last_motion = global_position - before
	$Marker.update_motion(last_motion, delta)
	invulnerability = maxf(0.0, invulnerability - delta)
	$Marker.modulate = Color(1.0, 0.62, 0.52) if invulnerability > 0.81 and not get_meta("reduce_flashes", false) else Color.WHITE

func ground_speed_at(at: Vector2) -> float:
	return float(terrain_pace.call(at)) if terrain_pace.is_valid() else 1.0

func step_into_strike(heading: Vector2, distance: float) -> void:
	if move_intent.length_squared() > 0.2 and move_intent.dot(heading) < -0.16:
		return
	move_and_collide(heading*distance)

func brace_strike(blocked: bool, weight: float) -> void:
	strike_plant = maxf(strike_plant,0.032 if blocked else lerpf(0.040,0.054,weight))

func act_dash() -> void:
	var before := global_position
	strike_plant = 0.0
	$AutoAttack.cancel_pending()
	var collision := move_and_collide(dash_heading * (107.0 + equipped_stride))
	last_dash_distance = before.distance_to(global_position)
	$Marker.show_dash(before - global_position, collision != null)
	if last_dash_distance > 3.0:
		invulnerability = maxf(invulnerability, 0.28)

func take_damage(amount: int, source: String = "", direction: Vector2 = Vector2.ZERO, displacement: float = 0.0) -> void :
	if invulnerability > 0.0 or health == 0:
		return
	set_meta("last_damage_source", source)
	$Marker.show_hurt(direction, amount >= 16)
	if amount >= 16:
		$AutoAttack.cancel_pending()
	invulnerability = 0.9
	health = maxi(0,health - maxi(1,amount-equipped_guard))
	# Direct collision-safe impulse, not a control stun. Protected or lethal hits never shift.
	last_knockback_distance = 0.0
	if health > 0 and displacement > 0.0 and not direction.is_zero_approx():
		var before := global_position
		move_and_collide(direction.normalized() * clampf(displacement, 0.0, 32.0))
		last_knockback_distance = before.distance_to(global_position)
	health_changed.emit(health)

func heal(amount: int) -> void :
	health = mini(MAX_HEALTH, health + amount)
	health_changed.emit(health)

func cancel_joystick() -> void :
	active_finger = -1
	stick_direction = Vector2.ZERO
	velocity = Vector2.ZERO
	joystick_changed.emit(stick_origin, Vector2.ZERO, false)

func _input(event: InputEvent) -> void :
	if active_finger < 0:
		return


	if event is InputEventScreenTouch and event.index == active_finger and ( not event.pressed or event.canceled):
		cancel_joystick()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == active_finger:
		_aim_joystick(event.position)
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void :
	if event is InputEventScreenTouch and active_finger == -1 and event.pressed and not event.canceled:
		active_finger = event.index
		stick_origin = event.position
		_aim_joystick(event.position)
		get_viewport().set_input_as_handled()

func _aim_joystick(screen_point: Vector2) -> void :
	var offset: = screen_point - stick_origin
	var strength: = clampf((offset.length() - STICK_DEAD_ZONE) / (STICK_RADIUS - STICK_DEAD_ZONE), 0.0, 1.0)
	stick_direction = offset.normalized() * strength
	joystick_changed.emit(stick_origin, offset.limit_length(STICK_RADIUS), true)

func _notification(what: int) -> void :
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_joystick()