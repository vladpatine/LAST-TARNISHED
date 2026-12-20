extends SceneTree

const PLAYER := preload("res://scenes/player/Player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/combat/test_enemy.gd")
const BOSS := preload("res://scripts/combat/barrow_warden.gd")
var failures := 0
var impacts := 0
var summons := 0
var cues: Array[StringName] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL " + label)

func _enemy(at: Vector2, variant: StringName) -> Node2D:
	var node := Node2D.new()
	node.set_script(ENEMY_SCRIPT)
	node.variant = variant
	node.health = 5
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	node.add_child(sprite)
	node.add_to_group("attack_targets")
	root.add_child(node)
	node.set_physics_process(false)
	node.position = at
	return node

func _run() -> void:
	var player := PLAYER.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var attack: Node2D = player.get_node("AutoAttack")
	attack.set_physics_process(false)
	attack.impact.connect(func(_target: Node, _blocked: bool): impacts += 1)
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.position = Vector2(34, 0)
	var collider := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 100)
	collider.shape = rect
	wall.add_child(collider)
	root.add_child(wall)
	var a := _enemy(Vector2(60, 0), &"skeleton")
	await physics_frame
	await physics_frame
	attack._physics_process(0.016)
	_check(attack.windup == 0.0, "wall prevents acquiring target")
	player.act_dash()
	_check(player.last_dash_distance > 0.0 and player.last_dash_distance < 34.0, "dash stops before wall")
	wall.queue_free()
	player.position = Vector2.ZERO
	await physics_frame
	await physics_frame
	attack._physics_process(0.016)
	_check(attack.windup > 0.0 and attack.locked == a and a.health == 5, "windup does not apply immediate damage")
	var neighbor := _enemy(Vector2(22, 0), &"skeleton")
	attack._physics_process(0.18)
	_check(a.health == 4 and neighbor.health == 5 and impacts == 1, "existing target retained through strike")
	attack._physics_process(1.0)
	neighbor.position = Vector2(0, 150)
	attack._physics_process(0.2)
	_check(neighbor.health == 5 and impacts == 1, "out-of-range target produces no impact")
	a.queue_free()
	neighbor.queue_free()
	var boss := BOSS.new()
	boss.target = player
	boss.max_health = 20
	root.add_child(boss)
	boss.set_physics_process(false)
	boss.combat_cue.connect(func(kind: StringName, _at: Vector2): cues.append(kind))
	boss.summon_requested.connect(func(spots: Array[Vector2]): summons += spots.size())
	boss.mode = 1
	boss.timer = 0.01
	boss.danger_radius = 100.0
	player.invulnerability = 0.0
	boss.take_hit(10)
	boss._physics_process(0.3)
	_check(boss.mode == 4 and player.health == 100 and summons == 0 and cues.has(&"boss_summon"), "phase safely interrupts old attack, announces delayed summon")
	boss._physics_process(1.0)
	_check(boss.mode == 2 and summons == 3, "summon resolves after warning")
	boss.position = Vector2(10, 0)
	boss.mode = 0
	boss.cycle = 1
	boss.timer = 0.0
	boss._physics_process(0.01)
	_check(cues.has(&"boss_radial"), "radial warning has distinct signal")
	boss._physics_process(1.0)
	_check(player.health == 78 and not (str(player.get_meta("last_damage_source", ""))).is_empty(), "radial records factual damage source")
	boss.queue_free()
	player.queue_free()
	await process_frame
	if failures == 0:
		print("PASS 0.23 COMBAT: wall, dash, windup, retained target, miss, safe delayed summon, radial cue and damage attribution")
	quit(failures)
