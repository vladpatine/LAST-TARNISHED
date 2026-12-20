extends SceneTree
const RIVER := preload("res://scenes/run/river026.gd")
const MAP := preload("res://scenes/run/act_map.gd")
const ARCH := preload("res://scenes/run/architecture025.gd")
const CHAPEL := preload("res://scenes/run/flooded_chapel.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_go")

func _check(ok: bool, label: String) -> void:
	if ok:
		print("PASS terrain027 ",label)
	else:
		failures+=1
		push_error("FAIL terrain027 "+label)

func _go() -> void:
	var scene := Node2D.new()
	root.add_child(scene)
	var river := RIVER.new()
	scene.add_child(river)
	var edge := MAP.new()
	scene.add_child(edge)
	var watch := ARCH.new()
	watch.position = Vector2(4800,280)
	scene.add_child(watch)
	var gate := ARCH.new()
	gate.kind = &"gate"
	gate.position = Vector2(9100,-50)
	scene.add_child(gate)
	var chapel := CHAPEL.new()
	chapel.position = Vector2(3520,80)
	scene.add_child(chapel)
	var actor := CharacterBody2D.new()
	actor.collision_mask = 2
	var outline := CircleShape2D.new()
	outline.radius = 12.0
	var collider := CollisionShape2D.new()
	collider.shape = outline
	actor.add_child(collider)
	scene.add_child(actor)
	await physics_frame
	await physics_frame
	var bridge := RIVER.crossing_point()
	for d: float in [-584.0,-275.0,-65.0,65.0,235.0,414.0]:
		var y := clampf(bridge.y+d,-503.0,512.0)
		actor.position = Vector2(bridge.x-155.0,y)
		var hit := actor.move_and_collide(Vector2(310,0))
		_check(hit!=null and actor.position.x<bridge.x,"west shore stops walking or sweeping dash y="+str(y))
		actor.position = Vector2(bridge.x+155.0,y)
		hit = actor.move_and_collide(Vector2(-310,0))
		_check(hit!=null and actor.position.x>bridge.x,"east shore stops sweeping dash y="+str(y))
	actor.position = bridge+Vector2(-145,-14.5)
	var deck_hit := actor.move_and_collide(Vector2(290,29))
	_check(deck_hit==null and actor.position.x>bridge.x+140,"bridge remains passable diagonally")
	actor.position = Vector2(1400,-430)
	var cliff_hit := actor.move_and_collide(Vector2(0,-180))
	_check(cliff_hit!=null and actor.position.y>-548.0,"north cliff visibly bounds player")
	actor.position = Vector2(1490,430)
	cliff_hit = actor.move_and_collide(Vector2(0,180))
	_check(cliff_hit!=null and actor.position.y<548.0,"south cliff visibly bounds player")
	for f: Array in [
		[watch.position+Vector2(-36,-35),Vector2(0,-110),"watch tower"],
		[watch.position+Vector2(143,-55),Vector2(-100,0),"watch east wall"],
		[chapel.position+Vector2(-167,-85),Vector2(85,0),"chapel west wall"],
		[chapel.position+Vector2(157,-58),Vector2(-95,0),"chapel east wall"],
		[gate.position+Vector2(-95,65),Vector2(190,0),"grave gate pier"]
	]:
		actor.position = f[0]
		_check(actor.move_and_collide(f[1])!=null,"stone body blocks "+str(f[2]))
	actor.position = gate.position + Vector2(-100,0)
	_check(actor.move_and_collide(Vector2(200,0))==null,"grave arch center remains passable")
	actor.position = chapel.position + Vector2(0,113)
	_check(actor.move_and_collide(Vector2(0,-140))==null,"chapel aisle access to altar")
	scene.queue_free()
	await process_frame
	print("TERRAIN027 failures=",failures)
	quit(0 if failures==0 else 1)
