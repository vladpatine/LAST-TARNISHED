extends SceneTree
const WOLF := preload("res://scenes/enemies/ForestWolf026.tscn")
const BOAR := preload("res://scenes/enemies/ForestBoar027.tscn")
const SKEL := preload("res://scenes/enemies/TestEnemy.tscn")
var issues: Array[String] = []
var steps: Array[int] = []

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, note: String) -> void:
	if not ok:
		issues.append(note)

func _run() -> void:
	for scene in [WOLF,BOAR,SKEL]:
		var e: Node2D = scene.instantiate()
		root.add_child(e)
		e.set_physics_process(false)
		steps.clear()
		e.footstep.connect(func(_at: Vector2,_variant: StringName) -> void:
			steps.append(e.gait_frame))
		for i in range(130):
			if scene == SKEL:
				e._update_gait(Vector2(1.7,0),1.0/60.0,85.0)
				e._pose_sprite()
			else:
				e._gait_pose(Vector2(1.7,0))
		var expected := [1,4,7,10] if scene == SKEL else [1,2]
		check(steps.size() in [7,8,9,10],str(e.name)+": planted frequency "+str(steps.size()))
		for frame in steps:
			check(frame in expected,str(e.name)+": foot sound on lifted frame "+str(frame))
		var prior := steps.size()
		for i in range(60):
			if scene == SKEL:
				e._update_gait(Vector2.ZERO,1.0/60.0,85.0)
				e._pose_sprite()
			else:
				e._gait_pose(Vector2.ZERO)
		check(steps.size()==prior,str(e.name)+": no sounds while blocked/stationary")
		if scene != SKEL:
			e.steps.stop()
		e.queue_free()
		await process_frame
	print("FEET 0.29 ", "PASS: planted frames at travel-derived cadence and silent when stopped" if issues.is_empty() else issues)
	quit(0 if issues.is_empty() else 1)
