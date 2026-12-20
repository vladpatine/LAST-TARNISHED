extends SceneTree

const HERO := preload("res://scenes/player/swordsman_visual.gd")
const ENEMY := preload("res://scenes/enemies/TestEnemy.tscn")
var footsteps := 0
var foes := 0
var fails := 0

func _initialize() -> void:
	call_deferred("_test")

func done(ok: bool, name: String) -> void:
	if not ok:
		push_error("FAIL 0.24 MOTION: " + name)
		fails += 1

func _test() -> void:
	var h := HERO.new()
	root.add_child(h)
	h.footstep.connect(func(_point): footsteps += 1)
	var frames := {}
	for i in range(87):
		var last := footsteps
		h.update_motion(Vector2(1.9,0),1.0/60.0)
		frames[h.draw_frame] = true
		if last != footsteps:
			done(h.draw_frame == 1 or h.draw_frame == 5,"walk contact belongs to phase 0/4")
	done(frames.size() == 8 and h.draw_view == 1,"all 8 side walk frames")
	done(footsteps > 6,"distance emits footsteps")
	for i in range(30):
		h.update_motion(Vector2.ZERO,1.0/60.0)
	var quiet := footsteps
	for i in range(30):
		h.update_motion(Vector2.ZERO,1.0/60.0)
	done(footsteps == quiet and h.draw_frame == 0,"stationary idle is silent")
	for dir in [Vector2.DOWN,Vector2.UP,Vector2.LEFT]:
		for j in range(31):
			h.update_motion(dir*3.0,1.0/60.0)
		done(h.draw_frame >= 9 and h.draw_frame <= 16,"running selects separate atlas row frames")
		done(h.draw_view == (0 if dir == Vector2.DOWN else (2 if dir == Vector2.UP else 1)), "front/back/profile facing")
		if dir == Vector2.LEFT:
			done(h._pose.flip_h,"left profile flip")
	h.show_strike(Vector2.RIGHT,2,80)
	done(not h._pose.region_enabled,"existing combat art does not sample atlas")
	h.stop_strike()
	done(h._pose.region_enabled,"locomotion resumes after strike")
	for v in [&"skeleton",&"bone_warrior",&"armored_knight"]:
		var enemy := ENEMY.instantiate()
		enemy.variant = v
		root.add_child(enemy)
		enemy.footstep.connect(func(_point,_variant): foes += 1)
		enemy.set_physics_process(false)
		var active := {}
		for i in range(150):
			var before := foes
			enemy._update_gait(Vector2.RIGHT*1.5,1.0/60.0,99.0)
			enemy._pose_sprite()
			active[enemy.gait_frame] = true
			if before != foes:
				done(enemy.gait_frame in [1,4,7,10],"enemy plant exact in walk/rush")
		done(active.size() >= 9,"enemy distinct atlas walk/rush "+str(v))
		var before := foes
		for i in range(30):
			enemy._update_gait(Vector2.ZERO,1.0/60.0,29.0)
			enemy._pose_sprite()
		done(foes == before and enemy.gait_frame==0,"blocked enemy is silent")
		enemy._update_gait(Vector2.UP,1.0/60.0,32.0)
		enemy._pose_sprite()
		done(enemy.gait_view == 2 and enemy.sprite.region_rect.position.y == 340,"rear profile in use")
		enemy.set_hit_direction(Vector2.RIGHT)
		enemy._collapse_pose(0.1)
		done(enemy.gait_frame == 15,"collapse starts from atlas")
		enemy._collapse_pose(0.95)
		done(enemy.gait_frame == 18 and enemy.sprite.position.x > 0.0,"collapse preserves hit direction")
		enemy._leave_remains()
		done(not enemy.sprite.region_enabled,"native remains retain stable ground anchor")
		enemy.queue_free()
	h.queue_free()
	await process_frame
	if fails == 0:
		print("PASS 0.24 MOTION: 8-frame walk/run, 3 hero views, asymmetric skeletal phases, exact contact ticks and silent stationary, combat recovery and directional collapse")
	quit(fails)
