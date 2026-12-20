extends SceneTree

class Walker extends Node2D:
	signal footstep(at: Vector2, variant: StringName)
	func take_hit(_damage: int) -> void:
		pass

var failures := 0
var klass := preload("res://scripts/audio/dungeon_audio.gd")
func _initialize() -> void:
	call_deferred("_test")
func _check(proof: bool, text: String) -> void:
	if not proof:
		failures += 1
		push_error("AUDIO024 "+text)
func _test() -> void:
	var audio := klass.new()
	root.add_child(audio)
	var hero := Node2D.new()
	root.add_child(hero)
	audio._hero = hero
	audio.set_scene(Vector2.ZERO,"chapel","",false)
	audio.set_acoustics(func(p: Vector2) -> StringName: return [&"leaves",&"mud",&"stone",&"wet_stone",&"water"][int(p.x) % 5], func(p: Vector2) -> float: return 1.0 if p.y >= 0.0 else 0.0)
	_check(audio._024_bank.size() == 75, "75 original samples")
	for i in range(5):
		audio._step(Vector2(i,1))
		var key: String = "hero_" + String(audio.last_surface)
		_check(audio.last_surface == [&"leaves",&"mud",&"stone",&"wet_stone",&"water"][i], "surface index "+str(i))
		_check(audio._024_bank.has(audio.FOLEY_ROOT + key + "_3.wav"), "four variants for "+key)
	var walker := Walker.new()
	root.add_child(walker)
	walker.footstep.emit(Vector2(10,14),&"bone_warrior")
	_check(audio.last_foot_variant == &"bone_warrior", "enemy contact auto-wiring")
	var old: StringName = audio.last_024
	walker.footstep.emit(Vector2(411,0),&"skeleton")
	_check(audio.last_024 == old, "ignore distant step")
	for i in 9:
		walker.footstep.emit(Vector2(20+i,10),&"armored_knight")
	_check(audio._feet.size() == 6, "locked voice cap")
	audio.loot_landed("wax_seal",Vector2(10,0))
	_check(audio.last_024 == &"land_relic","landing independent of pickup")
	audio.loot_picked("grave_trophy",Vector2(10,0))
	_check(audio.last_024 == &"take_named","rare pickup cue")
	get_nodes_in_group("act_acoustics")[0].sanctuary_capture(Vector2.ZERO)
	_check(audio.last_024 == &"chain","capture begins with chain")
	await create_timer(.48).timeout
	_check(audio.last_024 == &"sanctuary_bell","strikes at animated 0.42 s")
	await create_timer(.21).timeout
	_check(audio.last_024 == &"sanctuary_echo","echo follows strike")
	_check(audio._room_effect.wet > 0.20,"in-room reflection")
	audio.play_cue(&"boss_radial",Vector2(10,0))
	_check(audio.last_played == &"boss_radial" and audio._duck > 0.8,"boss protected warnings")
	audio.set_scene(Vector2(10,-60),"","",false)
	await create_timer(.8).timeout
	_check(audio._room_effect.wet < 0.05,"outside reverb decays")
	audio.queue_free()
	walker.queue_free()
	hero.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("PASS ACT024 AUDIO: five materials, sample families, contacts, voice cap, phased capture, gated reverb and protected warning.")
	quit(failures)
