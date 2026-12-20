extends SceneTree

const HERO := preload("res://scenes/player/swordsman_visual.gd")
var feet := 0
var fails := 0
var last_step := -100
var frame := 0
var closest := 100

func _initialize() -> void:
	call_deferred("_go")

func verify(ok: bool, name: String) -> void:
	if not ok:
		push_error("FAIL HERO028: " + name)
		fails += 1

func _foot(_at: Vector2) -> void:
	feet += 1
	if last_step >= 0:
		closest = mini(closest, frame-last_step)
	last_step = frame

func _go() -> void:
	var h := HERO.new()
	root.add_child(h)
	h.footstep.connect(_foot)
	var seen := {}
	for i in range(360):
		frame = i
		var old := feet
		h.update_motion(Vector2(184.0/60.0,0),1.0/60.0)
		seen[h.draw_frame] = true
		if feet != old:
			verify(h.draw_frame in [1,5], "one footfall, exactly on a planted pose")
	verify(feet >= 14 and feet <= 17 and closest >= 20, "full-speed contacts stay below 2.86/s")
	verify(seen.size() == 8 and h.draw_view == 1, "all eight walking poses, even at full speed")
	var cadence := feet
	for i in range(30):
		h.update_motion(Vector2.ZERO,1.0/60.0)
	verify(h.draw_frame == 0 and feet == cadence, "no phantom footfalls while stationary")
	for d in [Vector2.DOWN,Vector2.UP,Vector2.LEFT]:
		for i in range(31):
			h.update_motion(d*3.0,1.0/60.0)
		verify(h.draw_view == (0 if d == Vector2.DOWN else (2 if d == Vector2.UP else 1)), "front/back/left stance")
		if d == Vector2.LEFT:
			verify(h._pose.flip_h and h._weapon.position.x < 0.0,"mirrored weapon and sprite align")
	for d in [Vector2(1,1), Vector2(1,-1), Vector2(-1,1), Vector2(-1,-1)]:
		var prev_phase := h.locomotion_phase
		var diagonal_frames := {}
		for i in range(75):
			h.update_motion(d.normalized()*3.0,1.0/60.0)
			if i > 15:
				diagonal_frames[h.draw_frame] = true
		verify(h.draw_view == (3 if d.y > 0 else 4), "uses a separate diagonal atlas row")
		verify(h._pose.flip_h == (d.x < 0), "left / right facing is unambiguous")
		verify(h.locomotion_phase > prev_phase and diagonal_frames.size() == 8, "eight contacts and no phase reset when rotating")
	verify(not h._turn_from.visible, "transition has no persistent ghost")
	h.set_equipment("greatsword","","")
	var neutral: Vector2 = h._weapon.position
	h.set_equipment("sword_4_4","","")
	verify(h._weapon_kind == 0 and h._weapon_rarity == 4 and h._weapon.position == neutral, "same canonical sword silhouette with a different rarity")
	h.set_equipment("mace_2_3","","")
	verify(h._weapon_kind == 1 and h._weapon_rarity == 2 and h._weapon.visible, "mace has separate canonical geometry")
	h.show_strike(Vector2.RIGHT,0,120)
	h.update_motion(Vector2.ZERO,0.12)
	verify(h._weapon.visible and h._forearm.visible and h._weapon.position.distance_to(h._hand_target) < 0.015, "strike keeps grip attached to the arm")
	h.stop_strike()
	verify(h._pose.region_enabled and h._weapon.visible, "held mace resumes walk pose")
	h.set_sword_visible(false)
	verify(not h._weapon.visible, "empty hand hides the weapon")
	h.queue_free()
	await process_frame
	if fails == 0:
		print("PASS HERO028: eight grounded poses, ",cadence," contacts / 6 s at full speed, grip and two canonical weapons, rarity and empty hand")
	quit(fails)

