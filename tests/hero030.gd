extends SceneTree
const HERO := preload("res://scenes/player/swordsman_visual.gd")
const DT := 1.0/60.0
var contacts := 0
var errors := 0
func _initialize() -> void: call_deferred("_test")
func _check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)
func _test() -> void:
	var rig := HERO.new()
	root.add_child(rig)
	rig.footstep.connect(func(_at: Vector2):contacts+=1)
	var used := {}
	var low := 999
	var high := 0
	for j in 8:
		var heading := Vector2.from_angle(float(j)*TAU/8.0)
		var start := contacts
		var poses := {}
		for i in 360:
			rig.position += heading*160.0*DT
			rig.update_motion(heading*160.0*DT,DT)
			poses[rig.draw_frame]=true
			if i==359: used[Vector2i(rig.draw_view,int(rig._pose.flip_h))]=true
			if rig._pose.texture != HERO.GAIT or rig._pose.scale != Vector2.ONE*HERO.CELL_SCALE or absf(rig._pose.rotation)>0.000001:
				_check(false,"walk pose is not a single full-body unscaled sprite")
				break
		_check(poses.size()==8,"all eight stride frames on heading "+str(j))
		low=mini(low,contacts-start)
		high=maxi(high,contacts-start)
		start=contacts
		for i in 15: rig.update_motion(Vector2.ZERO,DT)
		_check(rig.draw_frame==0 and contacts==start,"return to idle without phantom steps")
	_check(used.size()==8,"all eight headings use their corresponding full-body frames")
	_check(low>=21 and high<=28,"measured steady stepping cadence: "+str([low,high]))
	print("GAIT0302 animated headings=",used.size()," contacts/6s=",low,"–",high," errors=",errors)
	rig.queue_free()
	await process_frame
	quit(errors)
