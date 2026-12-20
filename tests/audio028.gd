extends SceneTree

const AUDIO := preload("res://scripts/audio/dungeon_audio.gd")
const ATTACK := preload("res://scripts/combat/player_auto_attack.gd")
var failures := 0

class Hero extends Node2D:
	signal health_changed(current: int)
	var health := 100

class Enemy extends Node2D:
	var variant := &"skeleton"
	var blocked := false
	var hits := 0
	func blocks_basic_strike(_origin: Vector2, _style: int) -> bool:
		return blocked
	func take_hit(_damage: int) -> void:
		hits += 1

class Bag extends Node:
	var weapon := {"kind":"sword"}

func _initialize() -> void:
	call_deferred("_verify")

func _check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+reason)

func _verify() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var hud := Node.new()
	hud.name = "HUD"
	stage.add_child(hud)
	var bag := Bag.new()
	bag.name = "FieldInventory"
	hud.add_child(bag)
	var sound := AUDIO.new()
	stage.add_child(sound)
	var hero := Hero.new()
	stage.add_child(hero)
	var attack := ATTACK.new()
	hero.add_child(attack)
	attack.set_physics_process(false)
	sound.bind_combat(attack,hero)
	var enemy := Enemy.new()
	enemy.position = Vector2(36,0)
	stage.add_child(enemy)
	enemy.add_to_group("attack_targets")
	await physics_frame
	sound._impact_hold = 0.0
	attack._resolve()
	_check(sound.last_played == &"swing" and enemy.hits == 0, "swing without contact never plays an impact")
	attack.locked = enemy
	sound._impact_hold = 0.0
	attack._resolve()
	_check(sound.last_played == &"bone" and enemy.hits == 1, "successful blade hit uses fracture")
	enemy.variant = &"armored_knight"
	attack.locked = enemy
	sound._impact_hold = 0.0
	attack._resolve()
	_check(sound.last_played == &"armor" and enemy.hits == 2, "plate uses steel, not fracture")
	enemy.blocked = true
	attack.locked = enemy
	sound._impact_hold = 0.0
	attack._resolve()
	_check(sound.last_played == &"block" and enemy.hits == 2, "successful shield defence sounds and deals no damage")
	enemy.variant = &"wolf_black"
	enemy.blocked = false
	attack.locked = enemy
	sound._impact_hold = 0.0
	attack._resolve()
	_check(sound.last_played == &"flesh" and enemy.hits == 3, "wolf doesn't sound like a skeleton")
	bag.weapon.kind = "mace"
	enemy.variant = &"skeleton"
	attack.locked = enemy
	sound._impact_hold = 0.0
	attack._resolve()
	_check(sound.last_played == &"mace_bone" and sound._variation[&"mace_swing"] == 1,"equipped mace uses heavy swing and blunt bone")
	for kind: StringName in [&"swing",&"mace_swing",&"bone",&"mace_bone",&"armor",&"block",&"flesh"]:
		var clips: Array = sound.BANK[kind]
		var hashes := {}
		for clip: AudioStreamWAV in clips:
			hashes[hash(clip.data)] = true
			_check(clip.get_length() >= 0.08 and clip.get_length() < 0.20, "short, non-ringing contact sample: "+String(kind))
		_check(hashes.size() == clips.size() and hashes.size() == 7, "distinct genuine variations: "+String(kind))
	var previous := -1
	for i in range(80):
		var picked: int = sound._choose_sample("test",7)
		_check(picked != previous, "sample selector never immediately repeats")
		previous = picked
	sound._impact_hold = 0.0
	sound.play_cue(&"bone")
	sound.play_cue(&"armor")
	_check(sound.last_played == &"bone", "same-frame pile-up of hits doesn't stack loud impacts")
	_check(float(sound.EFFECT_GAIN[&"swing"]) <= -20 and float(sound.EFFECT_GAIN[&"bone"]) <= -17, "softer than previous combat mix")
	sound.set_journey_zone("black_thicket")
	var bridge_x := float(sound.JOURNEY.BEATS[1])-30.0
	sound.set_scene(Vector2(bridge_x,0),"","",false)
	_check(sound._gains[&"score_black_thicket"]-sound._gains[&"field_black_thicket"] >= 12.0,"thicket music stem above weather bed")
	_check(sound._gains[&"water"] == -33.0,"river audible but not dominant at bridge")
	sound.set_scene(Vector2(bridge_x-370,0),"","",false)
	_check(sound._gains[&"water"] < -69.0,"river ambience falls off away from bridge")
	sound.set_scene(Vector2.ZERO,"","",false)
	sound.set_acoustics(func(_point: Vector2) -> StringName: return &"wood",Callable())
	sound._step(Vector2.ZERO)
	_check(sound.last_surface == &"wood" and sound.last_024 == &"hero_wood", "bridge foot contact uses wood")
	_check(sound._feet[0].volume_db <= -22.9, "hero steps no longer compete with score")
	sound._enemy_foot(Vector2.ZERO,&"wolf_white")
	_check(sound.last_024 == &"hero_wood", "wolves keep their own paw audio")
	for id: StringName in [&"boss_fire",&"boss_raise",&"boss_strike"]:
		sound.play_cue(id)
		_check(sound.last_played == id and sound._duck > 0.7, "spells use dedicated slots and duck the score")
	_check(sound._voices.size() == 10 and sound._024_bank.size() == 75, "existing limits and inherited foley preserved")
	if failures == 0:
		print("PASS ACT028 FOLEY: real autoattack swing, miss, bone, mace, armor, block, wolf flesh, sample variation, bridge and boss cues.")
	for voice: Node in sound._voices + sound._layers.values() + sound._feet + sound._event_voices:
		voice.stop()
		voice.stream = null
	await create_timer(0.18).timeout
	stage.queue_free()
	await process_frame
	await process_frame
	quit(failures)
