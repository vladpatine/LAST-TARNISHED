extends SceneTree
var run: Node
var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func _see(pass_test: bool, label: String) -> void:
	print("PASS " if pass_test else "FAIL ",label)
	if not pass_test:
		failures += 1

func _touch(id: int, point: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.pressed = down
	e.position = point
	root.push_input(e,true)

func _test() -> void:
	run = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://touch027_%s.json" % OS.get_process_id()
	run._start_wave()
	run.act.wave = 1 # 0.29 unlocks this drop after the first wave.
	run.loot.activate("starter")
	run.player.global_position = run.loot.at.starter
	await process_frame
	await process_frame
	var field := Vector2(446,276)
	var b: Button = run.action
	var target := b.get_global_transform_with_canvas()* (b.size*.5)
	var transitions := [0]
	b.visibility_changed.connect(func(): transitions[0]+=1)
	_touch(0,field,true)
	_see(run.player.active_finger==0,"primary finger holds joystick")
	_touch(1,target,true)
	await process_frame
	await process_frame
	await process_frame
	_see(b.visible and transitions[0]==0 and run.touch_buttons.has(1),"action stays clickable during held press")
	_touch(1,target,false)
	_see(run.act.drops_taken.has("starter"),"second finger picks up real starter loot")
	_see(run.player.active_finger==0,"picking up loot retains joystick finger")
	_touch(0,field,false)
	run.act.capture("chapel")
	await process_frame
	await process_frame
	var dial: Control = run.spell_dial
	var q: Vector2 = dial.screen_center(1)
	for i in range(8):
		await process_frame
	_see(dial.visible and dial.available[1] and dial.screen_center(1)==q,"bell icon and tap target stable")
	_touch(2,q,true)
	await process_frame
	await process_frame
	_touch(2,q,false)
	_see(run.bell_cooldown>0.0,"native touch casts bell")
	_see(run.health_label.get_parent().get_theme_stylebox("panel").bg_color.a<.5,"upper HUD glass")
	run.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
