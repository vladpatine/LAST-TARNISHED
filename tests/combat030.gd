extends SceneTree
## Live Run scene, real enemies and real physics clock. Uses a controlled lane for assertions.
const STUN := preload("res://scripts/combat/bell_stagger030.gd")
var failed := 0
func checks(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: failed+=1
func _initialize() -> void: call_deferred("_test")
func _frames(count: int) -> void:
	for i in count: await physics_frame
func _test() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://qa_combat030_%d.json"%OS.get_process_id()
	run._start_wave()
	run.set_process(false)
	run.waves.reset_active()
	run.act.capture("chapel")
	var player: Node2D = run.player
	var sword: Node2D = player.get_node("AutoAttack")
	sword.set_physics_process(false)
	var p := player.global_position
	await _frames(2)
	var enemy: Node2D = run.waves.spawn_unit("skeleton",p+Vector2(51,0),false)
	enemy.health=10
	enemy.swing_wind=0.21
	var press := InputEventKey.new()
	press.keycode=KEY_Q
	press.physical_keycode=KEY_Q
	press.pressed=true
	root.push_input(press,true)
	var count := 0
	while count < 48 and not enemy.has_meta(STUN.KEY):
		await physics_frame
		count+=1
	checks(count < 48 and enemy.health==9,"real Q reaches a skeleton and applies exactly 1 damage")
	var old_position := enemy.global_position
	var old_wind: float = enemy.swing_wind
	var old_hp: int = player.health
	enemy.swing_wind=0.24
	await _frames(87)
	checks(enemy.has_meta(STUN.KEY) and is_equal_approx(enemy.swing_wind,0.24) and enemy.global_position.is_equal_approx(old_position) and player.health==old_hp,"stunned foe cannot move or advance attack during first 1.45 seconds")
	await _frames(5)
	checks(not enemy.has_meta(STUN.KEY) and enemy.swing_wind < 0.24,"foe recovers just after 1.5 seconds of gameplay time")
	enemy.free()
	var primary: Node2D = run.waves.spawn_unit("skeleton",p+Vector2(45,0),false)
	var secondary: Node2D = run.waves.spawn_unit("skeleton",p+Vector2(54,11),false)
	var far_side: Node2D = run.waves.spawn_unit("skeleton",p+Vector2(-42,6),false)
	var behind_wall: Node2D = run.waves.spawn_unit("skeleton",p+Vector2(54,-21),false)
	for target in [primary,secondary,far_side,behind_wall]:
		target.set_physics_process(false)
		target.health=20
	var wall := StaticBody2D.new()
	wall.collision_layer=2
	wall.collision_mask=0
	wall.position=p+Vector2(29,-13)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size=Vector2(8,10)
	shape.shape=rect
	wall.add_child(shape)
	run.world.add_child(wall)
	await _frames(2)
	sword.active_style=3
	sword.aim=Vector2.RIGHT
	sword.damage=5
	sword.locked=primary
	sword._resolve()
	checks(primary.health==15 and secondary.health==18 and far_side.health==20 and behind_wall.health==20,"heavy cut hits the near flank, not the rear or through a wall")
	sword.active_style=0
	sword.locked=primary
	sword._resolve()
	checks(secondary.health==18,"ordinary swing remains single-target")
	run.queue_free()
	await process_frame
	quit(1 if failed else 0)
