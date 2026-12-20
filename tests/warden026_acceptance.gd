extends SceneTree

const WARDEN := preload("res://scripts/combat/barrow_warden.gd")
const PALETTE := preload("res://assets/art/boss026/warden_poses.png")
var issues: Array[String] = []

class Dummy extends Node2D:
	var hits := 0
	var damage := 0
	func take_damage(amount: int, _reason: String, _dir: Vector2) -> void:
		hits += 1
		damage += amount

func _initialize() -> void:
	call_deferred("_test")

func check(condition: bool, note: String) -> void:
	if not condition:
		issues.append(note)

func tick(b: Node, seconds: float) -> void:
	for i in range(ceili(seconds*120.0)):
		b._physics_process(1.0/120.0)

func _test() -> void:
	var actor := Dummy.new()
	root.add_child(actor)
	var boss := WARDEN.new()
	boss.arena_center = Vector2.ZERO
	boss.target = actor
	root.add_child(boss)
	boss.set_physics_process(false)
	actor.position = Vector2(70,0)
	boss.facing = Vector2.RIGHT
	boss._begin_attack()
	check(boss.strike == "sweep" and boss.mode == 1,"sweep windup")
	tick(boss,0.75)
	check(actor.hits == 0,"telegraph is harmless")
	tick(boss,0.40)
	check(actor.hits == 1 and actor.damage == 21,"committed axe hits once")
	actor.position = Vector2(-70,0)
	boss.cycle = 0
	boss._begin_attack()
	tick(boss,1.25)
	check(actor.hits == 1,"axe cannot hit behind")
	boss.cycle = 2
	actor.position = Vector2(110,0)
	boss._begin_attack()
	tick(boss,1.12)
	check(boss.position.x > 5.0 and boss.position.x < 132.0,"lunge animates, no teleport")
	tick(boss,0.30)
	check(actor.hits == 2 and actor.damage == 48,"lunge sweeps contact")
	boss.position = Vector2.ZERO
	boss.cycle = 1
	boss.facing = Vector2.RIGHT
	boss._begin_attack()
	actor.position = Vector2(85,33)
	tick(boss,1.48)
	check(boss.flames.size() >= 4 and actor.hits == 2,"inferred gap is safe")
	actor.position = Vector2(125,66)
	tick(boss,0.21)
	check(actor.hits == 3 and actor.damage == 67,"moving flame lane deals contact damage")
	tick(boss,0.19)
	check(boss.fire_pass == 2,"second fire surge launches")
	tick(boss,1.2)
	var origins: Array = []
	boss.summon_requested.connect(func(positions: Array[Vector2]) -> void: origins.append_array(positions))
	boss.cycle = 3
	boss.position = Vector2.ZERO
	actor.position = Vector2(-3,-12)
	boss._begin_attack()
	check(boss.summoning.size() == 3 and origins.is_empty(),"three visible invocation streams before emergence")
	tick(boss,1.36)
	check(origins.is_empty(),"summons do not pop in")
	tick(boss,0.18)
	check(origins.size() == 3 and boss.soil.size() == 3,"three tomb positions receive emergence FX")
	check(origins == [boss.GRAVES[0],boss.GRAVES[1],boss.GRAVES[2]],"summons end at physical tomb coordinates")
	var pose := PALETTE.get_image()
	var silhouettes: Array[int] = []
	for j in range(3):
		for i in range(6):
			var cropped := pose.get_region(Rect2i(256*i,220*j,256,220))
			var rect := cropped.get_used_rect()
			check(rect.size.x > 35 and rect.size.y > (80 if j<2 else 25),"missing approved pose %d:%d"%[j,i])
			silhouettes.append(hash(cropped.get_data()))
	check(silhouettes.size()==18,"eighteen poses")
	for i in range(silhouettes.size()):
		check(silhouettes.find(silhouettes[i])==i,"reused pose instead of animated art")
	boss.take_hit(boss.health)
	tick(boss,1.27)
	check(boss.mode == 3 and boss.death_clock > 1.1 and boss.flames.is_empty() and not boss.is_in_group("attack_targets"),"death animation settles with no lingering damage")
	print("WARDEN 0.26 ", "PASS (18 distinct poses, melee, lunge, flame gap/contact/two surges, summons, death)" if issues.is_empty() else issues)
	quit(0 if issues.is_empty() else 1)
