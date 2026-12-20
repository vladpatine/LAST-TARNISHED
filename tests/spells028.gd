extends SceneTree
## Runs through Window input rather than invoking cast handlers for the primary checks.
class Dummy extends Node2D:
	var health := 3
	var max_health := 3
	func _ready() -> void: add_to_group("attack_targets")
	func take_hit(d: int) -> void: health = maxi(0,health-d)

var run: Node
var failures := 0

func _initialize() -> void: call_deferred("_test")

func _see(pass_test: bool, label: String) -> void:
	print("PASS " if pass_test else "FAIL ",label)
	if not pass_test: failures += 1

func _touch(id: int, point: Vector2, down: bool, cancel := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.pressed = down
	e.position = point
	e.canceled = cancel
	root.push_input(e,true)

func _button(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at
	e.pressed = down
	root.push_input(e,true)

func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	root.push_input(e,true)

func _frames(n: int) -> void:
	for i in n: await physics_frame

func _test() -> void:
	run = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://spell028_%s.json" % OS.get_process_id()
	run._start_wave()
	await _frames(3)
	var dial: Control = run.spell_dial
	var q: Vector2 = dial.screen_center(1)
	var e: Vector2 = dial.screen_center(2)
	_see(not dial.visible and q.x > 770.0 and e.x > q.x and e.y > q.y,"locked cluster stays hidden; anchors reserve two separated positions")
	var field := Vector2(405,255)
	_touch(0,field,true)
	_touch(4,q,true)
	_touch(4,q,false)
	_see(run.player.active_finger==0 and run.bell_cooldown==0.0,"touch in an empty skill slot never casts or steals the active joystick")
	run.act.capture("chapel")
	run.act.capture("watch")
	await process_frame
	await process_frame
	run.player.get_node("AutoAttack").set_physics_process(false)
	var p: Vector2 = run.player.global_position
	var weak := Dummy.new()
	weak.health = 1
	weak.position = p+Vector2(8,-12)
	run.world.add_child(weak)
	var ordinary := Dummy.new()
	ordinary.position = p+Vector2(25,-18)
	run.world.add_child(ordinary)
	var stone := StaticBody2D.new()
	stone.collision_layer = 2
	stone.collision_mask = 0
	stone.position = p+Vector2(52,25)
	var coll := CollisionShape2D.new()
	var slab := RectangleShape2D.new()
	slab.size = Vector2(12,27)
	coll.shape = slab
	stone.add_child(coll)
	run.world.add_child(stone)
	var behind := Dummy.new()
	behind.position = p+Vector2(90,44)
	run.world.add_child(behind)
	var far := Dummy.new()
	far.position = p+Vector2(170,-2)
	run.world.add_child(far)
	await _frames(3)
	await process_frame
	_see(dial.slot_at(q)==1 and run.player.active_finger==0,"unlocked dial ready while joystick first finger held")
	_see(dial.ready_glint[1]>0.0 and dial.ready_glint[2]>0.0,"freshly unlocked spells have a short ready glint")
	_touch(1,q,true)
	_see(run.spell_pointer==1 and dial.held==1 and run.player.active_finger==0,"independent second touch holds bell")
	_touch(1,q,false)
	_see(run.bell_cooldown>7.9 and run.chapel.bell.playing and run.player.active_finger==0,"release triggers one bell without affecting movement")
	_see(ordinary.health==3,"wave damage travels instead of instant radius deletion")
	_touch(0,field,false)
	await _frames(33)
	_see(weak.health==1 and ordinary.health==2,"bell only chips one HP; cannot kill a one-HP target")
	_see(weak.has_meta(&"act_bell_fracture") and ordinary.has_meta(&"act_bell_fracture"),"toll marks survivors for next successful melee hit")
	_see(behind.health==3 and far.health==3,"walls and distance protect targets")
	_see(dial.remaining[1]>0.0 and run.bell_cooldown<8.0,"cooldown sweeps forward across frames")
	var weapon: Node2D = run.player.get_node("AutoAttack")
	ordinary.health = 12
	weapon.locked = ordinary
	weapon.aim = weapon.global_position.direction_to(ordinary.global_position)
	weapon._resolve()
	_see(ordinary.health==12-weapon.damage-1 and not ordinary.has_meta(&"act_bell_fracture"),"next clean strike consumes exactly one fracture bonus")
	weapon.locked = ordinary
	weapon._resolve()
	_see(ordinary.health==11-weapon.damage*2,"bonus is not repeatable")
	dial.update_slots(true,true,0.04,0.0)
	dial.update_slots(true,true,0.0,0.0)
	_see(dial.ready_glint[1]>=0.40,"cooldown completion gives a fresh, brief signal")
	run.bell_cooldown = 0.0
	_touch(2,q,true)
	_touch(2,q,false,true)
	_see(run.bell_cooldown==0.0 and dial.held==0,"canceled touch neither casts nor leaves icon pressed")
	_button(q,true)
	_button(q,false)
	_see(run.bell_cooldown>7.9,"PC click uses same button hit test")
	run.bell_cooldown = 0.0
	_key(KEY_Q)
	_see(run.bell_cooldown>7.9,"PC Q still casts")
	_touch(3,e,true)
	await _frames(3)
	_see(run.spell_fx.preview.size()==2,"hold previews travel")
	_touch(3,e+Vector2(-162,0),false)
	_see(run.dash_cd==0.0 and run.spell_fx.preview.is_empty(),"long drag cancels step and clears preview")
	_touch(3,e,true)
	run.get_node("ActPolishUI")._open_settings()
	_touch(3,e,false)
	run.get_node("ActPolishUI")._close_settings()
	_see(run.dash_cd==0.0 and run.spell_pointer==-1,"settings release cannot cast")
	await _frames(3)
	var before: Vector2 = run.player.global_position
	var on_dash := Dummy.new()
	on_dash.position = before+Vector2(-30,-10)
	run.world.add_child(on_dash)
	_touch(3,e,true)
	_touch(3,e+Vector2(-37,-13),false)
	_see(run.dash_cd==6.0 and run.player.global_position.x<before.x-20.0,"drag release aims collision-safe dash")
	_see(run.spell_fx.dash_sound.playing,"dash has distinct cast sound")
	_see(on_dash.health==1,"dash hits the enemy along the actual movement segment")
	run.inventory.set_open(true)
	run.dash_cd = 0.0
	_key(KEY_E)
	_see(run.dash_cd==0.0,"inventory blocks spell input")
	run.inventory.set_open(false)
	_key(KEY_E)
	_see(run.dash_cd==6.0,"PC E still casts")
	run.queue_free()
	await process_frame
	quit(1 if failures else 0)
