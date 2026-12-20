extends SceneTree
## 0.24 regression: acting in the real scene, swept spawn and endpoint, grip and surface.
var fails := 0
var run: Node

func _initialize() -> void:
	call_deferred("_go")

func check(value: bool, title: String) -> void:
	if not value:
		fails += 1
		push_error("FAIL: "+title)
	else:
		print("PASS: "+title)

func _go() -> void:
	run = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	run.act.path = "user://qa_024_physics.json"
	run._start_wave()
	var player: CharacterBody2D = run.player
	var chapel: Node2D = run.chapel
	var center: Vector2 = chapel.global_position
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	wall.position = Vector2(-72,72)
	var block := RectangleShape2D.new()
	block.size = Vector2(26,90)
	var shape := CollisionShape2D.new()
	shape.shape = block
	wall.add_child(shape)
	run.world.add_child(wall)
	await physics_frame
	await physics_frame
	var clear := preload("res://scripts/input/act_solid_step.gd").new(9.0)
	var space := player.get_world_2d().direct_space_state
	check(not clear.open(space,wall.position),"solid layer shape intersects wall center")
	check(clear.open(space,clear.nearest_spawn(space,wall.position)),"spawn clearance relocates out of solid geometry")
	var cast_start := wall.position+Vector2(43,0)
	var sweep := clear.move(space,cast_start,Vector2(-100,0))
	check(sweep.length() > 4.0 and sweep.length() < 29.0,"actor sweep stops at torso clearance")
	player.global_position = cast_start
	player.dash_heading = Vector2.LEFT
	player.act_dash()
	check(player.last_dash_distance > 4.0 and player.last_dash_distance < 29.0,"hero dash stops where wall and displayed endpoint meet")
	player.stick_direction = Vector2(-1,0.53).normalized()
	var old := player.global_position
	for _i in range(16):
		await physics_frame
	check(player.global_position.x > wall.position.x+20.0 and player.global_position.y > old.y+12.0,"diagonal sliding along wall preserves tangential movement")
	player.cancel_joystick()
	var water := Vector2.INF
	var wet_stone := Vector2.INF
	var stone := Vector2.INF
	for y in range(-250,220,8):
		for x in range(-160,161,8):
			var at := center + Vector2(x,y)
			if not clear.open(space,at):
				continue
			match String(run.surface_at(at)):
				"water": water = at
				"wet_stone": wet_stone = at
				"stone": stone = at
	check(water.is_finite() and wet_stone.is_finite() and stone.is_finite(),"sanctuary offers three physically accessible surfaces")
	if water.is_finite():
		check(run.surface_speed_at(water) < run.surface_speed_at(stone),"water has reduced gait without blocking shallow passage")
	check(run.surface_at(Vector2(50,-40)) == &"leaves", "dry forest classified separately")
	check(run.surface_at(Vector2(78,run.get_node("Forest")._trail_y(78))) == &"mud","forest path classified separately")
	run.queue_free()
	await process_frame
	await process_frame
	print("PHYS024 ",fails)
	quit(mini(fails,100))
