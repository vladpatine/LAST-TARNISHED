extends SceneTree

var failed := 0

func _initialize() -> void:
	call_deferred("_verify")

func _check(answer: bool, message: String) -> void:
	if not answer:
		failed += 1
		push_error(message)

func _verify() -> void:
	var run := preload("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	await process_frame
	var sound: Node = run.get_node("DungeonAudio")
	_check(sound._layers.size() == 12, "5 phase-locked tracks, 5 fields, two local beds")
	for id in sound._layers:
		var clip: AudioStreamWAV = sound._layers[id].stream
		_check(absf(float(clip.loop_end)/float(clip.mix_rate)-16.0) < 0.002, "loop length: "+String(id))
		_check(clip.loop_mode == AudioStreamWAV.LOOP_FORWARD and sound._layers[id].playing,"playback: "+String(id))
	for zone: String in sound.ZONES:
		sound.set_journey_zone(zone)
		sound.set_scene(Vector2.ZERO,"","",false)
		_check(sound._gains[StringName("score_"+zone)] > -30.0,"score responds to "+zone)
		_check(sound._gains[StringName("field_"+zone)] > -30.0,"field responds to "+zone)
		for other: String in sound.ZONES:
			if other != zone:
				_check(sound._gains[StringName("score_"+other)] < -69.0,"fade target "+other)
	sound.set_journey_zone("ash_road")
	sound.set_scene(Vector2(1720,30),"boss","",false)
	_check(sound._gains[&"score_grave_court"] == -12.0,"brass lift in boss encounter")
	_check(sound._gains[&"score_ash_road"] < -69.0,"boss displaces road")
	sound.play_cue(&"boss_radial", Vector2(1740,40))
	await create_timer(0.25).timeout
	_check(sound._duck_mix > 0.90,"score plus bed duck for warning")
	_check(sound.last_played == &"boss_radial","warning API remains intact")
	sound.set_scene(Vector2(1800,30),"","",true)
	_check(sound._gains[&"score_grave_court"] < -69.0,"post-boss score fades")
	_check(sound._024_bank.size() == 75,"prior footstep and loot cues remain")
	if failed == 0:
		print("PASS ACT025 AUDIO: playable scene, 5 zones, 12 phase-locked stems, encounter lift and warning duck, post-boss decay, 75 original foley preserved.")
	run.queue_free()
	await process_frame
	quit(failed)
