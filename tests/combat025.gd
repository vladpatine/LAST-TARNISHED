extends SceneTree

const PLAYER := preload("res://scenes/player/Player.tscn")
const ENEMY := preload("res://scripts/combat/test_enemy.gd")
var fail := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		fail += 1
		push_error("FAIL " + label)

func _enemy(variant: StringName, at: Vector2, target: Node2D) -> Node2D:
	var e := Node2D.new()
	e.set_script(ENEMY)
	e.variant = variant
	e.health = 12
	e.target = target
	e.position = at
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	e.add_child(sprite)
	e.add_to_group("attack_targets")
	root.add_child(e)
	e.set_physics_process(false)
	return e

func _run() -> void:
	var p: CharacterBody2D = PLAYER.instantiate()
	root.add_child(p)
	p.set_physics_process(false)
	var a: Node2D = p.get_node("AutoAttack")
	a.set_physics_process(false)
	var e := _enemy(&"bone_warrior",Vector2(45,0),p)
	e._physics_process(0.016)
	_check(e.guard_left > 0.0 and e.swing_wind == 0.0, "warrior guards before striking")
	_check(e.blocks_basic_strike(p.position,0) and not e.blocks_basic_strike(Vector2(100,0),0) and not e.blocks_basic_strike(p.position,3),"guard front only, cleave penetrates")
	e._physics_process(0.43)
	_check(e.swing_wind > 0.0 and not e.blocks_basic_strike(p.position,0),"opener after guard")
	p.position = Vector2(-88,0)
	e._physics_process(0.50)
	_check(e.swing_recover > 0.95 and p.health == 100,"step out then punish recovery")
	e.queue_free()
	await process_frame

	p.position = Vector2.ZERO
	var k := _enemy(&"armored_knight",Vector2(45,0),p)
	k._physics_process(0.016)
	_check(k.swing_wind > 0.7 and p.health == 100,"knight gives long shove windup")
	k._physics_process(0.76)
	_check(p.health < 100 and p.position.x < -20.0 and p.last_knockback_distance <= 26.1,"telegraphed knight displaces")
	var before := p.position
	p.take_damage(10,"test",Vector2.LEFT,28.0)
	_check(p.position == before,"invulnerability prevents displacement chain")
	k.queue_free()
	await process_frame
	p.position = Vector2.ZERO
	p.invulnerability = 0.0
	var wall := StaticBody2D.new()
	wall.position = Vector2(-24, 0)
	wall.collision_layer = 2
	var blocker := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(10, 90)
	blocker.shape = rectangle
	wall.add_child(blocker)
	root.add_child(wall)
	await physics_frame
	await physics_frame
	p.take_damage(6, "test wall", Vector2.LEFT, 30.0)
	_check(p.position.x < -2.0 and p.position.x > -17.0, "shove is swept and stops at wall")
	wall.queue_free()
	await process_frame
	p.position = Vector2.ZERO
	var primary := _enemy(&"skeleton",Vector2(58,0),p)
	a._physics_process(0.016)
	a._physics_process(0.13)
	var peer := _enemy(&"skeleton",Vector2(54,0),p)
	a._physics_process(1.0)
	_check(a.locked == primary,"similar-distance threats do not flicker auto-target")
	a._physics_process(0.13)
	peer.position = Vector2(30,0)
	a._physics_process(1.0)
	_check(a.locked == peer,"much nearer enemy can become next target")
	root.remove_child(p)
	p.free()
	primary.queue_free()
	peer.queue_free()
	await process_frame
	if fail == 0:
		print("PASS COMBAT 0.25: frontal guard/flank/heavy, recovery, knight displacement and immunity, steady target choice")
	quit(fail)
