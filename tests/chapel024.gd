extends SceneTree
var bad := 0
func _initialize() -> void:
	call_deferred("_go")
func _check(ok: bool, detail: String) -> void:
	if not ok:
		bad += 1
		push_error(detail)
func _go() -> void:
	var run = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	run._start_wave()
	await physics_frame
	await physics_frame
	var chapel = run.chapel
	var center: Vector2 = chapel.global_position
	_check(chapel.surface_at(center) == &"water","central nave should be wading depth")
	_check(chapel.surface_at(center+Vector2(350,0)) == &"","surface zone leaked")
	_check(chapel.walk_multiplier(center) < 1.0, "water should reduce the step")
	_check(chapel.interior_amount(center) >= 0.99 and chapel.interior_amount(center+Vector2(165,0)) == 0,"interior acoustic range")
	_check(chapel.capture_point().distance_to(run.J.chapel_entry()) < 30.0,"capture target close to open south court")
	var state: PhysicsDirectSpaceState2D = chapel.get_world_2d().direct_space_state
	for px in [Vector2(-10,86),Vector2(-10,107),Vector2(-40,113),Vector2(0,52),Vector2(35,104)]:
		var query := PhysicsPointQueryParameters2D.new()
		query.position = center + px
		query.collision_mask = 2
		_check(state.intersect_point(query).is_empty(),"walkable/open geometry blocked at "+str(px))
	for px in [Vector2(0,0),Vector2(40,0),Vector2(-129,-13),Vector2(3,-39),Vector2(101,-25),Vector2(-10,65),Vector2(74,53),Vector2(-73,-40),Vector2(68,-48),Vector2(0,-56)]:
		var query := PhysicsPointQueryParameters2D.new()
		query.position = center + px
		query.collision_mask = 2
		_check(not state.intersect_point(query).is_empty(),"no blocking geometry at "+str(px))
	chapel.foot_contact(center)
	_check(chapel.ripple_data.size() == 1,"wade-foot splash")
	chapel.foot_contact(center+Vector2(350,0))
	_check(chapel.ripple_data.size() == 1,"dry step must not splash")
	chapel.enter_capture()
	_check(chapel.held and not chapel.struck,"capture starts without immediate strike")
	chapel._process(0.43)
	_check(chapel.struck and chapel.pulse_time > 0.0,"delayed bell strike and capture pulse")
	chapel.ring(center)
	_check(chapel.bell.playing,"Q still plays normal act bell")
	if bad == 0:
		print("PASS 0.24 CHAPEL: courtyard, sealed foundation, altar approach, altar, depth collider, terrain, acoustic bounds, capture chain and strike")
	run.queue_free()
	await process_frame
	await process_frame
	quit(0 if bad == 0 else 1)
