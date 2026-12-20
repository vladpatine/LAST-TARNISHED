extends SceneTree

const ENGINE_SCRIPT := preload("res://scripts/audio/dungeon_audio.gd")
var audio: Node
var failures := 0

class MockMarker extends Node:
	signal footstep(at: Vector2)

class MockHero extends Node2D:
	signal health_changed(current: int)
	var health := 100

class MockAttack extends Node:
	signal swung(direction: Vector2)
	signal impact(target: Node, blocked: bool)

class MockArmored extends Node:
	var variant := &"armored_knight"

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, name: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + name)

func _run() -> void:
	audio = ENGINE_SCRIPT.new()
	root.add_child(audio)
	var hero := MockHero.new()
	var marker := MockMarker.new()
	marker.name = "Marker"
	hero.add_child(marker)
	root.add_child(hero)
	var attack := MockAttack.new()
	hero.add_child(attack)
	var enemy := MockArmored.new()
	root.add_child(enemy)
	audio.bind_combat(attack, hero)
	check(audio._voices.size() == 10, "voice cap")
	check(AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter, "peak protection")
	check(audio._layers.size() == 6, "six independent looping stems")
	for stem in audio._layers.values():
		var sound: AudioStreamWAV = stem.stream
		check(absf(float(sound.loop_end) / sound.mix_rate - 16.0) < 0.001, "sample count and tempo lock")
		check(sound.loop_mode == AudioStreamWAV.LOOP_FORWARD, "forward loop")
	attack.swung.emit(Vector2.RIGHT)
	check(audio.last_played == &"swing", "standalone swing")
	attack.swung.emit(Vector2.RIGHT)
	check(audio._variation[&"swing"] == 2, "swing variants advance")
	attack.impact.emit(enemy, false)
	check(audio.last_played == &"armor", "armor hit")
	attack.impact.emit(enemy, true)
	check(audio.last_played == &"block", "blocked hit")
	hero.health_changed.emit(92)
	check(audio.last_played == &"hurt", "damage cue")
	audio.play_cue(&"boss_radial", Vector2(1770, 0))
	check(audio._duck > 0 and audio.last_played == &"boss_radial", "boss cues duck score and use exclusive voices")
	audio.set_scene(Vector2(400, 0), "", "", false)
	marker.footstep.emit(Vector2(400, 0))
	check(audio.last_surface == &"leaves", "sync leaf footfall")
	audio.set_scene(Vector2(810, 0), "chapel", "", false)
	marker.footstep.emit(Vector2(810, 0))
	check(audio.last_surface == &"mud", "chapel exterior soil")
	audio.set_scene(Vector2(850, 0), "", "chapel", false)
	marker.footstep.emit(Vector2(850, 0))
	check(audio.last_surface == &"stone", "chapel floor")
	check(audio._gains[&"fire"] > -25 and audio._gains[&"water"] > -25, "ambience changes")
	audio.set_scene(Vector2(1770, 0), "boss", "", false)
	check(audio._gains[&"arena"] > -25 and audio._gains[&"forest"] < -65, "arena score")
	audio.set_scene(Vector2(1870, 0), "", "", true)
	check(audio._gains[&"arena"] < -65, "score fades after boss")
	var settings: VBoxContainer = audio.make_settings()
	root.add_child(settings)
	check(settings.get_child_count() == 4, "four controls")
	var slider: HSlider = settings.get_child(1).get_child(1)
	slider.value = 19
	var effects: HSlider = settings.get_child(2).get_child(1)
	effects.value = 0
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"ActEffects")), "effects can be muted separately")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"ActMusic")), "effects mute does not stop music")
	for player in audio._voices + audio._layers.values():
		player.stop()
	await create_timer(0.12).timeout
	audio.queue_free()
	await process_frame
	audio = ENGINE_SCRIPT.new()
	root.add_child(audio)
	check(is_equal_approx(audio._volumes[1], 0.19), "volume persists across instance")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"ActEffects")), "mute persists across instance")
	# Stop active streams and give the engine a frame before disposal.
	for player in audio._voices + audio._layers.values():
		player.stop()
	await create_timer(0.12).timeout
	for node in [hero, audio, settings, enemy]:
		node.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("PASS audio QA: loops, cue types, surfaces, busses, persistent sliders")
	quit(failures)

