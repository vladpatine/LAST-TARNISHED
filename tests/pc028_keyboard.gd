extends SceneTree
var fail := 0
func _initialize() -> void:
	call_deferred("_test")
func check(ok: bool, label: String) -> void:
	if not ok:
		fail += 1
		push_error(label)
func key(k: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func ticks(n: int) -> void:
	for i in n:
		await physics_frame
func _test() -> void:
	var player := (load("res://scenes/player/Player.tscn") as PackedScene).instantiate() as CharacterBody2D
	root.add_child(player)
	await ticks(3)
	key(KEY_D,true)
	await ticks(12)
	key(KEY_D,false)
	check(player.position.x > 12, "WASD via physical key events must move")
	var east := player.position
	key(KEY_UP,true)
	key(KEY_LEFT,true)
	await ticks(20)
	key(KEY_UP,false)
	key(KEY_LEFT,false)
	check(player.position.y < east.y - 13 and player.position.x < east.x - 13, "Arrow keys must support diagonal movement")
	var stop := player.position
	await ticks(7)
	check(stop.is_equal_approx(player.position), "Released keys must stop motion")
	var visual := player.get_node("Marker")
	check(visual.get("draw_view") == 4 and visual.get("_mirrored"), "northwest heading drives the back-quarter animation")
	if fail == 0:
		print("PASS PC028: real keyboard input, stopped keys and northwest directional animation.")
	player.queue_free()
	await process_frame
	quit(fail)

