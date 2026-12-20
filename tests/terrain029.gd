extends SceneTree

const MAP := preload("res://scenes/run/act_map.gd")
const J := preload("res://scenes/run/journey025.gd")
const SCENERY := preload("res://scenes/run/journey_scenery025.gd")
const RIVER := preload("res://scenes/run/river026.gd")
var failure := 0

func _initialize() -> void:
	call_deferred("_go")

func ok(check: bool, detail: String) -> void:
	if check:
		print("PASS terrain029 ", detail)
	else:
		failure += 1
		push_error("FAIL terrain029 "+detail)

func route(probe: CharacterBody2D, points: Array[Vector2], text: String) -> void:
	probe.position = points[0]
	for next in points.slice(1):
		var hit := probe.move_and_collide(next-probe.position)
		if hit != null:
			ok(false,text+" collisions "+str(probe.position)+" to "+str(next)+" with "+str(hit.get_collider()))
			return
	ok(true,text)

func blocked(probe: CharacterBody2D, at: Vector2, slide: Vector2, text: String) -> void:
	probe.position = at
	ok(probe.move_and_collide(slide)!=null,text)

func _go() -> void:
	var run := preload("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	# This test simulates feet without changing the real player or save slot.
	run._start_wave()
	run.set_process(false)
	var actor := CharacterBody2D.new()
	actor.collision_layer = 0
	actor.collision_mask = 2
	var disk := CircleShape2D.new()
	disk.radius = 12.0
	var feet := CollisionShape2D.new()
	feet.shape = disk
	actor.add_child(feet)
	root.add_child(actor)
	await physics_frame
	await physics_frame
	var chapel := J.site(&"chapel")
	var watch := J.site(&"watch")
	var c: Vector2 = run.chapel.capture_point()
	ok(c.distance_to(run.journey.pos("chapel"))<45.0,"continue spawn is in the court near the altar")
	ok(absf(chapel.y-J.trail(chapel.x))>305.0,"sanctuary is not on the road")
	ok(absf(watch.y-J.trail(watch.x))>405.0,"watch house is a detached destination")
	route(actor,[Vector2(3210,J.trail(3210)),Vector2(3295,-38),Vector2(3370,-109),Vector2(3450,-127),J.chapel_entry(),c],"sanctuary forecourt accessible from the west road")
	route(actor,[c,J.chapel_entry(),Vector2(3610,-104),Vector2(3690,-86),Vector2(3740,-62),Vector2(3810,J.trail(3810))],"sanctuary forecourt reconnects to the east road")
	blocked(actor,chapel+Vector2(-24,47),Vector2(0,-120),"front of flooded crypt cannot be walked through")
	blocked(actor,chapel+Vector2(230,-16),Vector2(-150,0),"hard masonry on sanctuary's east facade")
	blocked(actor,chapel+Vector2(27,-220),Vector2(0,145),"hard masonry on sanctuary's rear")
	route(actor,[Vector2(4565,215),Vector2(4670,423),Vector2(4820,452),Vector2(4914,366),run.journey.pos("watch")],"watch house is accessible through front palisade opening")
	route(actor,[run.journey.pos("watch"),Vector2(4914,366),Vector2(4945,459),Vector2(5055,449),Vector2(5125,405),Vector2(5170,286)],"watch house excursion can leave east")
	blocked(actor,watch+Vector2(-123,34),Vector2(51,-88),"cellar's masonry front stops movement")
	blocked(actor,watch+Vector2(147,-52),Vector2(-110,0),"side palisade wall stops movement")
	blocked(actor,Vector2(2998,-88),Vector2(0,-119),"flooded ruins retain physical walls")
	blocked(actor,Vector2(3435,338),Vector2(0,-60),"Bell crypt wing stops movement")
	blocked(actor,Vector2(6119,334),Vector2(0,-70),"Grave crypt wing stops movement")
	var br := RIVER.crossing_point()
	route(actor,[br+Vector2(-147,0),br,br+Vector2(148,0)],"boardwalk remains open")
	blocked(actor,br+Vector2(-140,-146),Vector2(260,0),"river remains impassable away from boardwalk")
	ok(not run.journey.can_enter_graves(),"boss still requires the story before exploration")
	for gate in [["chapel",3900.0],["ash",6350.0]]:
		var x: float = gate[1]
		var y := J.trail(x)
		for offset: float in [-118.0,0.0,118.0]:
			route(actor,[Vector2(x-69,y+offset),Vector2(x+69,y+offset)],"old "+str(gate[0])+" gate no longer blocks open terrain y-offset="+str(offset))
	route(actor,[Vector2(3330,292),Vector2(3405,292)],"crypt does not leave a detached blocking door")
	route(actor,[Vector2(3100,-42),Vector2(3210,-42)],"sluice quest does not leave a detached blocking door")
	ok(not run.journey.can_enter_graves(),"physical passages did not grant boss progression")
	run.act.claimed["ash"]=true
	run.act.claimed["lighting"]=true
	ok(run.journey.can_enter_graves(),"normal quest flags unlock boss")
	var at := Vector2(J.GATE_X,J.trail(J.GATE_X))
	route(actor,[at+Vector2(-169,0),at,at+Vector2(163,0)],"deep burial entrance must leave a clear center line")
	blocked(actor,at+Vector2(-191,-105),Vector2(210,0),"burial mound north stone is physically solid")
	blocked(actor,at+Vector2(-141,66),Vector2(190,0),"south pier masonry blocks walking across the texture")
	var exit_x := SCENERY.BEDROCK_X
	var y := J.trail(exit_x)
	route(actor,[Vector2(exit_x-110,y),Vector2(exit_x+110,y)],"exit road stays open through the bedrock cut")
	blocked(actor,Vector2(exit_x-142,y-135),Vector2(290,0),"cliff shoulder north of exit cut has real masonry")
	blocked(actor,Vector2(exit_x-142,y+140),Vector2(290,0),"cliff shoulder south of exit cut has real masonry")
	route(actor,[Vector2(1515,54),Vector2(1450,185),Vector2(1320,272)],"ember boar clearing accessible from den fork")
	var base := SCENERY.scenery_samples(-440,1760)
	var shifted := SCENERY.scenery_samples(0,2200)
	var overlap := 0
	for x in base:
		if x>=0 and x<=1760 and shifted.has(x):
			overlap += 1
	ok(overlap == 68,"procedural scenery is anchored on the same 26px world grid across redraw windows")
	ok(posmod(MAP.cliff_key(-90.0,-1.0),4)==1 and MAP.cliff_key(1440,1.0)==32,"cliff prop selection is based on absolute world index on either bank")
	actor.queue_free()
	run.queue_free()
	await process_frame
	print("TERRAIN029 failures=",failure)
	quit(0 if failure==0 else 1)

