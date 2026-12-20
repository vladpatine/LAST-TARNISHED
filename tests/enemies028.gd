extends SceneTree
const WARDEN := preload("res://scripts/combat/barrow_warden.gd")
const SKELETON := preload("res://scenes/enemies/TestEnemy.tscn")
const WOLF := preload("res://scenes/enemies/ForestWolf026.tscn")
const BOAR := preload("res://scenes/enemies/ForestBoar027.tscn")
var issues: Array[String] = []

class Dummy extends Node2D:
	var hits := 0
	var total := 0
	func take_damage(amount: int,_reason: String,_dir: Vector2,_force: float=0.0) -> void:
		hits += 1
		total += amount

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		issues.append(message)

func _tick_boss(boss: Node, sec: float) -> void:
	for _i in range(ceili(sec*120.0)):
		boss._physics_process(1.0/120.0)

func _run() -> void:
	var a := Dummy.new()
	root.add_child(a)
	var boss := WARDEN.new()
	boss.arena_center = Vector2.ZERO
	boss.target = a
	root.add_child(boss)
	boss.set_physics_process(false)
	_check(boss.vitality.is_inside_tree() and boss.vitality.ratio == 1.0 and boss.vitality.mouse_filter == Control.MOUSE_FILTER_IGNORE,"screen HUD attaches and never consumes input")
	boss.take_hit(17)
	_check(is_equal_approx(boss.vitality.ratio,61.0/78.0),"boss bar tracks actual damage")
	boss.cycle = 4
	boss.facing = Vector2.RIGHT
	a.position = Vector2(105,0)
	boss._begin_attack()
	_check(boss.strike == "shards" and boss.mode == 1,"fourth pattern prepares new magic")
	_tick_boss(boss,0.9)
	_check(a.hits == 0 and boss.shards.is_empty(),"charge is harmless")
	_tick_boss(boss,0.14)
	_check(boss.shards.size() == 3,"first fan")
	a.position = Vector2(75,-11)
	_tick_boss(boss,.30)
	_check(a.hits == 1 and a.total == 16,"projectile makes one proper contact")
	a.position = Vector2(-90,0)
	_tick_boss(boss,.14)
	_check(boss.shard_count == 0 and boss.shards.size() == 5,"second fan launches and destroyed bolt does not recur")
	var hits := a.hits
	_tick_boss(boss,.32)
	_check(a.hits == hits,"behind caster remains safe")
	boss.take_hit(999)
	_check(boss.shards.is_empty() and boss.vitality.ratio == 0.0,"death clears projectiles and HUD")
	boss.queue_free()

	for scene in [SKELETON,BOAR,WOLF]:
		var mob: Node2D = scene.instantiate()
		mob.target = a
		mob.health = 8
		mob.position = Vector2(-270,0)
		root.add_child(mob)
		mob.set_physics_process(false)
		_check(mob.vitality.capacity == 8 and mob.vitality.visible,"mob capacity is spawn health")
		mob.take_hit(2)
		_check(is_equal_approx(mob.vitality.target_ratio,.75),"mob gauge tracks health")
		mob.take_hit(999)
		_check(not mob.vitality.visible,"corpse has no health bar")
		mob.queue_free()
	await physics_frame

	var skeleton: Node2D = SKELETON.instantiate()
	skeleton.target = a
	root.add_child(skeleton)
	skeleton.set_physics_process(false)
	skeleton._pick_gait_view(Vector2.RIGHT)
	skeleton._pick_gait_view(Vector2.LEFT,.10)
	_check(skeleton.facing > 0 and skeleton.gait_view==1,"single frame of movement reversal does not abruptly flip")
	for i in range(30):
		skeleton._pick_gait_view(Vector2.UP,.18)
	_check(skeleton.gait_view==2,"sustained north movement shows back")
	skeleton.queue_free()

	a.position = Vector2.ZERO
	var wolves: Array[Node2D] = []
	for i in range(2):
		var wolf: Node2D = WOLF.instantiate()
		wolf.variant = &"wolf_black" if i==0 else &"wolf_white"
		wolf.target = a
		wolf.position = Vector2(-145,22.0*float(i))
		root.add_child(wolf)
		wolf.set_physics_process(false)
		wolves.append(wolf)
	var first := wolves[0]
	var second := wolves[1]
	first._physics_process(1.0/60.0)
	second._physics_process(1.0/60.0)
	_check(first.howl_count == 1 and first.voice.playing and first.voice.stream == first.HOWL_BLACK and second.howl_count==0,"wolf howls audibly without immediately stacking the pack")
	var frames := {}
	for i in range(170):
		first._physics_process(1.0/60.0)
		frames[first.gait_frame]=true
	_check(first.howl_count==1,"wolf does not spam howl")
	_check(frames.size()>=15 and frames.has(24) and frames.has(8),"distinct howl, movement and combat frames are sampled")
	for wolf in wolves:
		var im: Image = wolf.sprite.texture.get_image()
		if im.is_compressed(): im.decompress()
		var poses := {}
		for i in range(25):
			var piece := im.get_region(Rect2i((i%8)*210,int(float(i)/8.0)*128,210,128))
			poses[hash(piece.get_data())]=i
		_check(poses.size()==25,"twenty-five unique raster poses for each coat")
		wolf.voice.stop()
		wolf.steps.stop()
		wolf.queue_free()
	await process_frame
	print("ENEMIES 0.28 ", "PASS (boss gauge and magical contact/evasion; mob gauges; directions; 25 frames per wolf coat and one-shot howl)" if issues.is_empty() else issues)
	quit(0 if issues.is_empty() else 1)
