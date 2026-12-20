extends SceneTree
func _initialize() -> void:
	call_deferred("_check")
func _check() -> void:
	var sound: Node = load("res://scripts/audio/dungeon_audio.gd").new()
	root.add_child(sound)
	var count := 0
	for stem: AudioStreamPlayer in sound._layers.values():
		var wav := stem.stream as AudioStreamWAV
		var frame_bytes := (2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if wav.stereo else 1)
		if wav.loop_mode != AudioStreamWAV.LOOP_FORWARD or wav.loop_begin != 0 or wav.loop_end != floori(float(wav.data.size()) / frame_bytes) - 1:
			push_error("Invalid loop bounds: " + str(stem.name))
			quit(1)
			return
		count += 1
	print("SAFE_WAV_LOOPS=", count)
	quit(0 if count == 12 else 1)