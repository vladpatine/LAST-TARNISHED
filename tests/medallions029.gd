extends SceneTree

var run: Node
var errors := 0

func _initialize() -> void: call_deferred("_exercise")

func _see(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors += 1

func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	root.push_input(e,true)

func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	root.push_input(move,true)
	for did_press in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if did_press else 0
		e.position = at
		e.pressed = did_press
		root.push_input(e,true)

func _button_center(button: Button) -> Vector2:
	return button.get_global_transform_with_canvas() * (button.size*.5)

func _flush() -> void:
	for i in 6: await process_frame

func _exercise() -> void:
	run = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://medallions029_%s.json" % OS.get_process_id()
	run._start_wave()
	await _flush()
	var dial: Control = run.spell_dial
	var q: Vector2 = dial.screen_center(1)
	var e: Vector2 = dial.screen_center(2)
	_see(not dial.visible and dial.slot_at(q)==0 and dial.slot_at(e)==0,"new game has no spell art, empty slots or hitboxes")
	_click(q)
	_key(KEY_Q)
	_see(run.bell_cooldown==0.0,"no ghost casting through old spell location or hotkey")
	run.act.capture("chapel")
	await _flush()
	_see(dial.visible and dial.slot_at(q)==1 and dial.slot_at(e)==0,"chapel reveals only golden bell")
	run.act.capture("watch")
	await _flush()
	_see(dial.visible and dial.slot_at(q)==1 and dial.slot_at(e)==2,"watch reveals pale steel dash")
	var ui: Node = run.get_node("ActPolishUI")
	var atlas: Node = run.journey.atlas
	var bag: Button = run.inventory._open_button
	var allowed := [Vector2(794,148),Vector2(850,148),Vector2(906,148)]
	var icons: Array[Button] = [ui.settings_button,atlas.launcher,bag]
	for i in 3:
		var b := icons[i]
		_see(b.visible and b.size == Vector2(46,46) and _button_center(b).is_equal_approx(allowed[i]),"medallion %d takes its distinct 46px circular target"%i)
		_see(b.text == "" and not b.tooltip_text.is_empty() and b.accessibility_name==b.tooltip_text and not b._has_point(Vector2.ONE),"medallion %d has no face caption, has an accessible hint, and ignores corners"%i)
	_click(_button_center(ui.settings_button))
	_see(ui.settings.visible and not dial.visible,"gear icon opens settings and suppresses battle HUD")
	_key(KEY_F10)
	await _flush()
	_see(not ui.settings.visible and dial.visible,"F10 closes settings safely")
	_key(KEY_F10)
	_see(ui.settings.visible,"F10 opens settings without a mouse")
	_key(KEY_ESCAPE)
	await _flush()
	_click(_button_center(atlas.launcher))
	_see(atlas.window.visible,"map medallion opens the real atlas")
	_key(KEY_M)
	await _flush()
	_see(not atlas.window.visible,"M closes atlas")
	_click(_button_center(bag))
	_see(run.inventory.is_open,"satchel medallion opens inventory")
	await _flush()
	_see(not atlas.launcher.visible and not dial.visible,"modal inventory hides spell wheel and map")
	_key(KEY_I)
	await _flush()
	_see(not run.inventory.is_open and dial.visible,"I returns to combat and restores the wheel")
	run.queue_free()
	await process_frame
	quit(1 if errors else 0)
