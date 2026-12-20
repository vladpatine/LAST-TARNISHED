extends SceneTree
const RED := preload("res://scenes/enemies/ForestEmberBoar029.tscn")
const WAVES := preload("res://scripts/spawning/forest_waves.gd")
const J := preload("res://scenes/run/journey025.gd")
var issues: Array[String] = []
var death_count := 0

class Dummy extends Node2D:
	var hits := 0
	var damage := 0
	func take_damage(amount: int,_source: String,_aim: Vector2,_impulse: float=0.0) -> void:
		hits+=1
		damage+=amount

func _initialize() -> void:
	call_deferred("_verify")

func check(ok: bool, note: String) -> void:
	if not ok:
		issues.append(note)

func drive(boar: Node, seconds: float) -> void:
	for i in range(ceili(seconds*120)):
		boar._physics_process(1.0/120.0)

func _verify() -> void:
	var actor := Dummy.new()
	root.add_child(actor)
	var boar := RED.instantiate()
	boar.target=actor
	boar.health=96
	boar.variant=&"boar_ember"
	root.add_child(boar)
	boar.set_physics_process(false)
	await physics_frame
	boar.defeated.connect(func():death_count+=1)
	actor.position = Vector2(55,0)
	drive(boar,.33)
	check(boar.state==&"stomp_tell" and actor.hits==0,"first cast has a harmless tell")
	drive(boar,.70)
	check(boar.state==&"stomp_impact" and actor.damage==0,"blast travels before first contact")
	drive(boar,.20)
	check(boar.wave_hit and actor.damage==19,"stomp damage follows advancing wave only once")
	actor.position=Vector2(115,0)
	drive(boar,.86)
	check(boar.state==&"ember_tell","next cast alternates to directional fire charge")
	actor.position=Vector2(95,70)
	drive(boar,1.28)
	check(actor.hits==1 and boar.bite_hits==0,"sidestep after locked tell avoids charge")
	boar.global_position=Vector2.ZERO
	actor.position=Vector2(68,0)
	boar._begin_cast(false,Vector2.RIGHT)
	drive(boar,1.13)
	check(actor.damage==42 and boar.bite_hits==1,"fire charge hits once over swept contact")
	actor.position=boar.global_position+Vector2(103,0)
	boar._begin_cast(true,Vector2.RIGHT)
	drive(boar,1.34)
	check(actor.hits==2,"stomp remains safely out of range")
	actor.position=Vector2(600,0)
	drive(boar,4.0)
	check(boar.home.distance_to(boar.global_position)<12.0,"retreat returns to lair")
	for i in 13: boar.take_hit(999)
	check(death_count==1 and not boar.vitality.visible and boar.embers.is_empty(),"single permanent drop hook and cleaned combat FX")
	boar.voice.stop()
	boar.steps.stop()
	boar.queue_free()
	actor.queue_free()
	await process_frame

	if "--isolated" in OS.get_cmdline_user_args():
		print("EMBER 0.29 ISOLATED ", "PASS" if issues.is_empty() else issues)
		quit(0 if issues.is_empty() else 1)
		return
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.set_process(false)
	run.act.path="user://qa_ember029_%d.json"%OS.get_process_id()
	run._start_wave()
	run.act.wave=1
	run.player.global_position=J.site(&"boar_ember")+Vector2(94,-45)
	await physics_frame
	var prior_remaining: int=run.waves.remaining
	run.journey.tick(0.05)
	var saved_boar: Node2D=run.journey.ember_boar
	check(is_instance_valid(saved_boar) and saved_boar.variant==&"boar_ember" and saved_boar.health==96,"actual route activates 96HP red boar")
	check(run.encounter=="" and run.waves.remaining == prior_remaining,"lair is independent of main quest")
	run.journey.tick(0.05)
	check(saved_boar==run.journey.ember_boar,"cannot spawn duplicates")
	run.waves.reset_active()
	check(not saved_boar.is_queued_for_deletion(),"reset main encounter does not delete lair guardian")
	var ordinary: Node2D=run.waves.spawn_unit("boar_forest",J.site(&"boar_ember")+Vector2(130,-80),false)
	check(ordinary.health==5 and not ordinary.has_method("_begin_cast"),"ordinary forest boar stays ordinary")
	var death_at: Vector2=saved_boar.global_position
	saved_boar.take_hit(999)
	saved_boar.take_hit(999)
	check(saved_boar.health==80,"full hide withstands two oversized strikes")
	saved_boar.state=&"ember_recover"
	saved_boar.take_hit(6)
	check(saved_boar.health==71,"same hit bites deeper in the exposed recovery window")
	for i in 13: saved_boar.take_hit(999)
	await process_frame
	check(run.act.claimed.has("boar_ember"),"actual death wired to the persistent optional claim")
	var healing := 0
	for record: Dictionary in run.act.bonus_drops.values():
		if String(record.id)=="ember_potion":
			healing+=1
			check(Vector2(float(record.at[0]),float(record.at[1])).is_equal_approx(death_at) and not record.taken,"healing pickup is exactly at corpse")
	check(healing==1,"only one genuine ember_potion is created")
	run.queue_free()
	await process_frame
	print("EMBER 0.29 ", "PASS (lair hook, distinct regular boar, two fair spells, one death, retreat; no mandatory quest impact)" if issues.is_empty() else issues)
	quit(0 if issues.is_empty() else 1)
