extends Node
## Act I sound engine: synchronous stems, independently persistent buses, and
## contact-driven, voice-limited one shots. All recordings synthesized locally.
const JOURNEY := preload("res://scenes/run/journey025.gd")
const CONFIG := "user://act1_audio_025.cfg"
const BUS := [&"Master", &"ActMusic", &"ActEffects", &"ActAmbience"]
const CAPTIONS := ["Общая громкость", "Музыка", "Эффекты", "Окружение"]
const BANK := {
	&"mace_swing": [preload("res://assets/audio/act028_foley/mace_swing_0.wav"), preload("res://assets/audio/act028_foley/mace_swing_1.wav"), preload("res://assets/audio/act028_foley/mace_swing_2.wav"), preload("res://assets/audio/act028_foley/mace_swing_3.wav"), preload("res://assets/audio/act028_foley/mace_swing_4.wav"), preload("res://assets/audio/act028_foley/mace_swing_5.wav"), preload("res://assets/audio/act028_foley/mace_swing_6.wav")],
	&"mace_bone": [preload("res://assets/audio/act028_foley/mace_bone_0.wav"), preload("res://assets/audio/act028_foley/mace_bone_1.wav"), preload("res://assets/audio/act028_foley/mace_bone_2.wav"), preload("res://assets/audio/act028_foley/mace_bone_3.wav"), preload("res://assets/audio/act028_foley/mace_bone_4.wav"), preload("res://assets/audio/act028_foley/mace_bone_5.wav"), preload("res://assets/audio/act028_foley/mace_bone_6.wav")],
	&"flesh": [preload("res://assets/audio/act028_foley/flesh_0.wav"), preload("res://assets/audio/act028_foley/flesh_1.wav"), preload("res://assets/audio/act028_foley/flesh_2.wav"), preload("res://assets/audio/act028_foley/flesh_3.wav"), preload("res://assets/audio/act028_foley/flesh_4.wav"), preload("res://assets/audio/act028_foley/flesh_5.wav"), preload("res://assets/audio/act028_foley/flesh_6.wav")],
	&"boss_fire": [preload("res://assets/audio/act026_foley/boss_fire_0.wav")],
	&"boss_raise": [preload("res://assets/audio/act026_foley/boss_raise_0.wav")],
	&"boss_strike": [preload("res://assets/audio/act026_foley/boss_strike_0.wav"), preload("res://assets/audio/act026_foley/boss_strike_1.wav"), preload("res://assets/audio/act026_foley/boss_strike_2.wav")],
	&"swing": [preload("res://assets/audio/act028_foley/swing_0.wav"), preload("res://assets/audio/act028_foley/swing_1.wav"), preload("res://assets/audio/act028_foley/swing_2.wav"), preload("res://assets/audio/act028_foley/swing_3.wav"), preload("res://assets/audio/act028_foley/swing_4.wav"), preload("res://assets/audio/act028_foley/swing_5.wav"), preload("res://assets/audio/act028_foley/swing_6.wav")],
	&"bone": [preload("res://assets/audio/act028_foley/bone_0.wav"), preload("res://assets/audio/act028_foley/bone_1.wav"), preload("res://assets/audio/act028_foley/bone_2.wav"), preload("res://assets/audio/act028_foley/bone_3.wav"), preload("res://assets/audio/act028_foley/bone_4.wav"), preload("res://assets/audio/act028_foley/bone_5.wav"), preload("res://assets/audio/act028_foley/bone_6.wav")],
	&"armor": [preload("res://assets/audio/act028_foley/armor_0.wav"), preload("res://assets/audio/act028_foley/armor_1.wav"), preload("res://assets/audio/act028_foley/armor_2.wav"), preload("res://assets/audio/act028_foley/armor_3.wav"), preload("res://assets/audio/act028_foley/armor_4.wav"), preload("res://assets/audio/act028_foley/armor_5.wav"), preload("res://assets/audio/act028_foley/armor_6.wav")],
	&"block": [preload("res://assets/audio/act028_foley/block_0.wav"), preload("res://assets/audio/act028_foley/block_1.wav"), preload("res://assets/audio/act028_foley/block_2.wav"), preload("res://assets/audio/act028_foley/block_3.wav"), preload("res://assets/audio/act028_foley/block_4.wav"), preload("res://assets/audio/act028_foley/block_5.wav"), preload("res://assets/audio/act028_foley/block_6.wav")],
	&"hurt": [preload("res://assets/audio/act1/hurt0.wav"), preload("res://assets/audio/act1/hurt1.wav"), preload("res://assets/audio/act1/hurt2.wav")],
	&"leaf": [preload("res://assets/audio/act1/leaf0.wav"), preload("res://assets/audio/act1/leaf1.wav"), preload("res://assets/audio/act1/leaf2.wav")],
	&"mud": [preload("res://assets/audio/act1/mud0.wav"), preload("res://assets/audio/act1/mud1.wav"), preload("res://assets/audio/act1/mud2.wav")],
	&"stone": [preload("res://assets/audio/act1/stone0.wav"), preload("res://assets/audio/act1/stone1.wav"), preload("res://assets/audio/act1/stone2.wav")],
	&"boss_sector": [preload("res://assets/audio/act1/boss_sector0.wav")],
	&"boss_radial": [preload("res://assets/audio/act1/boss_radial0.wav")],
	&"boss_summon": [preload("res://assets/audio/act1/boss_summon0.wav")],
	&"loot": [preload("res://assets/audio/act1/loot0.wav"), preload("res://assets/audio/act1/loot1.wav")],
	&"loot_rare": [preload("res://assets/audio/act1/loot_rare0.wav")],
	&"bell": [preload("res://assets/audio/act1/bell0.wav")],
	&"dash": [preload("res://assets/audio/act1/dash0.wav"), preload("res://assets/audio/act1/dash1.wav")],
	&"gate": [preload("res://assets/audio/act1/gate0.wav")],
	&"victory": [preload("res://assets/audio/act1/victory0.wav")]
}
const WOOD_BANK := {
	"hero_wood": [preload("res://assets/audio/act026_foley/hero_wood_0.wav"), preload("res://assets/audio/act026_foley/hero_wood_1.wav"), preload("res://assets/audio/act026_foley/hero_wood_2.wav"), preload("res://assets/audio/act026_foley/hero_wood_3.wav")],
	"skeleton_wood": [preload("res://assets/audio/act026_foley/skeleton_wood_0.wav"), preload("res://assets/audio/act026_foley/skeleton_wood_1.wav"), preload("res://assets/audio/act026_foley/skeleton_wood_2.wav")],
	"bone_warrior_wood": [preload("res://assets/audio/act026_foley/bone_warrior_wood_0.wav"), preload("res://assets/audio/act026_foley/bone_warrior_wood_1.wav"), preload("res://assets/audio/act026_foley/bone_warrior_wood_2.wav")],
	"armored_knight_wood": [preload("res://assets/audio/act026_foley/armored_knight_wood_0.wav"), preload("res://assets/audio/act026_foley/armored_knight_wood_1.wav"), preload("res://assets/audio/act026_foley/armored_knight_wood_2.wav")],
}
const ZONES := ["camp", "black_thicket", "flooded_chapel", "ash_road", "grave_court"]
const LAYERS := {
	&"score_camp": preload("res://assets/audio/act025/score_camp.wav"),
	&"score_black_thicket": preload("res://assets/audio/act025/score_black_thicket.wav"),
	&"score_flooded_chapel": preload("res://assets/audio/act025/score_flooded_chapel.wav"),
	&"score_ash_road": preload("res://assets/audio/act025/score_ash_road.wav"),
	&"score_grave_court": preload("res://assets/audio/act025/score_grave_court.wav"),
	&"field_camp": preload("res://assets/audio/act025/field_camp.wav"),
	&"field_black_thicket": preload("res://assets/audio/act025/field_black_thicket.wav"),
	&"field_flooded_chapel": preload("res://assets/audio/act025/field_flooded_chapel.wav"),
	&"field_ash_road": preload("res://assets/audio/act025/field_ash_road.wav"),
	&"field_grave_court": preload("res://assets/audio/act025/field_grave_court.wav"),
	&"water": preload("res://assets/audio/act1/water.wav"),
	&"fire": preload("res://assets/audio/act1/fire.wav")
}
const EFFECT_GAIN := {
	&"swing": -23.0, &"mace_swing": -23.0, &"bone": -17.5, &"mace_bone": -17.0, &"flesh": -17.4, &"armor": -17.2, &"block": -17.8, &"hurt": -15.0,
	&"leaf": -19.0, &"mud": -17.0, &"stone": -18.0, &"loot": -15.0, &"loot_rare": -10.0,
	&"boss_sector": -7.5, &"boss_radial": -7.0, &"boss_summon": -6.0, &"boss_fire": -7.5, &"boss_raise": -8.5, &"boss_strike": -8.0,
	&"bell": -8.0, &"dash": -13.0, &"gate": -14.0, &"victory": -12.0
}
const QUIET := -72.0
var _music: AudioStreamPlayer
var _layers := {}
var _volumes: Array[float] = [0.85, 0.8, 0.92, 0.72]
var _variation := {}
var _audio_rng := RandomNumberGenerator.new()
var _last_sample := {}
var _impact_hold := 0.0
var _enemy_step_hold := 0.0
var _hero_foot_count := 0
const CONTACT_CUES := [&"bone", &"mace_bone", &"flesh", &"armor", &"block"]

func _choose_sample(key: Variant, count: int) -> int:
	if count <= 1:
		return 0
	var last := int(_last_sample.get(key, -1))
	var next := _audio_rng.randi_range(0, count - 1) if last < 0 else (last + _audio_rng.randi_range(1, count - 1)) % count
	_last_sample[key] = next
	return next
var _voices: Array[AudioStreamPlayer] = []
var _gains := {}
var _duck := 0.0
var _health := 100
var _at := Vector2.ZERO
var _near_camp := ""
var _hero: Node2D
var _scene_set := false
var journey_zone := ""
var _journey_boss := false
var _encounter := ""
var _cleared := false
var _capture_hold := 0.0
var _duck_mix := 0.0
var _surface_at := Callable()
var _interior_amount := Callable()
var _room := 0.0
var _room_effect: AudioEffectReverb
var _feet: Array[AudioStreamPlayer2D] = []
var _event_voices: Array[AudioStreamPlayer2D] = []
var _capture_counter := 0
var last_foot_variant := &""
var last_024 := &""
const ROOM_BUS := &"Act024Room"
const FAR_BUS := &"Act024Far"
const FOOT_RANGE := 270.0
const FOLEY_ROOT := "res://assets/audio/act024/"
var _024_bank := {}
var last_played := &""
var last_surface := &""

func _ready() -> void:
	_audio_rng.randomize()
	for bus_name in BUS.slice(1):
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	var master := AudioServer.get_bus_index(&"Master")
	var limiter_present := false
	for i in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, i) is AudioEffectHardLimiter:
			limiter_present = true
	if not limiter_present:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(master, limiter)
	var config := ConfigFile.new()
	config.load(CONFIG)
	for i in BUS.size():
		var value: Variant = config.get_value("volume", String(BUS[i]), _volumes[i])
		if value is float or value is int:
			_volumes[i] = clampf(float(value), 0.0, 1.0)
		_apply_level(i)
	for id in LAYERS:
		var stem := AudioStreamPlayer.new()
		var wav := (LAYERS[id] as AudioStreamWAV).duplicate() as AudioStreamWAV
		# Godot 4.7.2 treats loop_end as an inclusive frame index.
		# Use PCM byte length, not a duration rounded back to frames.
		var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
		var bytes_per_frame := bytes_per_sample * (2 if wav.stereo else 1)
		var frames := wav.data.size() / bytes_per_frame
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		if (wav.format == AudioStreamWAV.FORMAT_8_BITS or wav.format == AudioStreamWAV.FORMAT_16_BITS) and frames > 1:
			wav.loop_begin = 0
			wav.loop_end = frames - 1
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stem.stream = wav
		stem.bus = &"ActMusic" if String(id).begins_with("score_") else &"ActAmbience"
		stem.volume_db = QUIET
		_layers[id] = stem
		_gains[id] = QUIET
		add_child(stem)
	_music = _layers[&"score_black_thicket"]
	# First four shared slots for weapon/loot, next three for footsteps,
	# last three dedicated to boss warnings so melee cannot steal them.
	for i in range(10):
		var voice := AudioStreamPlayer.new()
		voice.bus = &"ActEffects"
		add_child(voice)
		_voices.append(voice)
	_024_bank = {
		"res://assets/audio/act024/armored_knight_leaves_0.wav": preload("res://assets/audio/act024/armored_knight_leaves_0.wav"),
		"res://assets/audio/act024/armored_knight_leaves_1.wav": preload("res://assets/audio/act024/armored_knight_leaves_1.wav"),
		"res://assets/audio/act024/armored_knight_leaves_2.wav": preload("res://assets/audio/act024/armored_knight_leaves_2.wav"),
		"res://assets/audio/act024/armored_knight_mud_0.wav": preload("res://assets/audio/act024/armored_knight_mud_0.wav"),
		"res://assets/audio/act024/armored_knight_mud_1.wav": preload("res://assets/audio/act024/armored_knight_mud_1.wav"),
		"res://assets/audio/act024/armored_knight_mud_2.wav": preload("res://assets/audio/act024/armored_knight_mud_2.wav"),
		"res://assets/audio/act024/armored_knight_stone_0.wav": preload("res://assets/audio/act024/armored_knight_stone_0.wav"),
		"res://assets/audio/act024/armored_knight_stone_1.wav": preload("res://assets/audio/act024/armored_knight_stone_1.wav"),
		"res://assets/audio/act024/armored_knight_stone_2.wav": preload("res://assets/audio/act024/armored_knight_stone_2.wav"),
		"res://assets/audio/act024/armored_knight_water_0.wav": preload("res://assets/audio/act024/armored_knight_water_0.wav"),
		"res://assets/audio/act024/armored_knight_water_1.wav": preload("res://assets/audio/act024/armored_knight_water_1.wav"),
		"res://assets/audio/act024/armored_knight_water_2.wav": preload("res://assets/audio/act024/armored_knight_water_2.wav"),
		"res://assets/audio/act024/armored_knight_wet_stone_0.wav": preload("res://assets/audio/act024/armored_knight_wet_stone_0.wav"),
		"res://assets/audio/act024/armored_knight_wet_stone_1.wav": preload("res://assets/audio/act024/armored_knight_wet_stone_1.wav"),
		"res://assets/audio/act024/armored_knight_wet_stone_2.wav": preload("res://assets/audio/act024/armored_knight_wet_stone_2.wav"),
		"res://assets/audio/act024/bone_warrior_leaves_0.wav": preload("res://assets/audio/act024/bone_warrior_leaves_0.wav"),
		"res://assets/audio/act024/bone_warrior_leaves_1.wav": preload("res://assets/audio/act024/bone_warrior_leaves_1.wav"),
		"res://assets/audio/act024/bone_warrior_leaves_2.wav": preload("res://assets/audio/act024/bone_warrior_leaves_2.wav"),
		"res://assets/audio/act024/bone_warrior_mud_0.wav": preload("res://assets/audio/act024/bone_warrior_mud_0.wav"),
		"res://assets/audio/act024/bone_warrior_mud_1.wav": preload("res://assets/audio/act024/bone_warrior_mud_1.wav"),
		"res://assets/audio/act024/bone_warrior_mud_2.wav": preload("res://assets/audio/act024/bone_warrior_mud_2.wav"),
		"res://assets/audio/act024/bone_warrior_stone_0.wav": preload("res://assets/audio/act024/bone_warrior_stone_0.wav"),
		"res://assets/audio/act024/bone_warrior_stone_1.wav": preload("res://assets/audio/act024/bone_warrior_stone_1.wav"),
		"res://assets/audio/act024/bone_warrior_stone_2.wav": preload("res://assets/audio/act024/bone_warrior_stone_2.wav"),
		"res://assets/audio/act024/bone_warrior_water_0.wav": preload("res://assets/audio/act024/bone_warrior_water_0.wav"),
		"res://assets/audio/act024/bone_warrior_water_1.wav": preload("res://assets/audio/act024/bone_warrior_water_1.wav"),
		"res://assets/audio/act024/bone_warrior_water_2.wav": preload("res://assets/audio/act024/bone_warrior_water_2.wav"),
		"res://assets/audio/act024/bone_warrior_wet_stone_0.wav": preload("res://assets/audio/act024/bone_warrior_wet_stone_0.wav"),
		"res://assets/audio/act024/bone_warrior_wet_stone_1.wav": preload("res://assets/audio/act024/bone_warrior_wet_stone_1.wav"),
		"res://assets/audio/act024/bone_warrior_wet_stone_2.wav": preload("res://assets/audio/act024/bone_warrior_wet_stone_2.wav"),
		"res://assets/audio/act024/chain_0.wav": preload("res://assets/audio/act024/chain_0.wav"),
		"res://assets/audio/act024/hero_leaves_0.wav": preload("res://assets/audio/act024/hero_leaves_0.wav"),
		"res://assets/audio/act024/hero_leaves_1.wav": preload("res://assets/audio/act024/hero_leaves_1.wav"),
		"res://assets/audio/act024/hero_leaves_2.wav": preload("res://assets/audio/act024/hero_leaves_2.wav"),
		"res://assets/audio/act024/hero_leaves_3.wav": preload("res://assets/audio/act024/hero_leaves_3.wav"),
		"res://assets/audio/act024/hero_mud_0.wav": preload("res://assets/audio/act024/hero_mud_0.wav"),
		"res://assets/audio/act024/hero_mud_1.wav": preload("res://assets/audio/act024/hero_mud_1.wav"),
		"res://assets/audio/act024/hero_mud_2.wav": preload("res://assets/audio/act024/hero_mud_2.wav"),
		"res://assets/audio/act024/hero_mud_3.wav": preload("res://assets/audio/act024/hero_mud_3.wav"),
		"res://assets/audio/act024/hero_stone_0.wav": preload("res://assets/audio/act024/hero_stone_0.wav"),
		"res://assets/audio/act024/hero_stone_1.wav": preload("res://assets/audio/act024/hero_stone_1.wav"),
		"res://assets/audio/act024/hero_stone_2.wav": preload("res://assets/audio/act024/hero_stone_2.wav"),
		"res://assets/audio/act024/hero_stone_3.wav": preload("res://assets/audio/act024/hero_stone_3.wav"),
		"res://assets/audio/act024/hero_water_0.wav": preload("res://assets/audio/act024/hero_water_0.wav"),
		"res://assets/audio/act024/hero_water_1.wav": preload("res://assets/audio/act024/hero_water_1.wav"),
		"res://assets/audio/act024/hero_water_2.wav": preload("res://assets/audio/act024/hero_water_2.wav"),
		"res://assets/audio/act024/hero_water_3.wav": preload("res://assets/audio/act024/hero_water_3.wav"),
		"res://assets/audio/act024/hero_wet_stone_0.wav": preload("res://assets/audio/act024/hero_wet_stone_0.wav"),
		"res://assets/audio/act024/hero_wet_stone_1.wav": preload("res://assets/audio/act024/hero_wet_stone_1.wav"),
		"res://assets/audio/act024/hero_wet_stone_2.wav": preload("res://assets/audio/act024/hero_wet_stone_2.wav"),
		"res://assets/audio/act024/hero_wet_stone_3.wav": preload("res://assets/audio/act024/hero_wet_stone_3.wav"),
		"res://assets/audio/act024/land_blade_0.wav": preload("res://assets/audio/act024/land_blade_0.wav"),
		"res://assets/audio/act024/land_purse_0.wav": preload("res://assets/audio/act024/land_purse_0.wav"),
		"res://assets/audio/act024/land_relic_0.wav": preload("res://assets/audio/act024/land_relic_0.wav"),
		"res://assets/audio/act024/sanctuary_bell_0.wav": preload("res://assets/audio/act024/sanctuary_bell_0.wav"),
		"res://assets/audio/act024/sanctuary_echo_0.wav": preload("res://assets/audio/act024/sanctuary_echo_0.wav"),
		"res://assets/audio/act024/skeleton_leaves_0.wav": preload("res://assets/audio/act024/skeleton_leaves_0.wav"),
		"res://assets/audio/act024/skeleton_leaves_1.wav": preload("res://assets/audio/act024/skeleton_leaves_1.wav"),
		"res://assets/audio/act024/skeleton_leaves_2.wav": preload("res://assets/audio/act024/skeleton_leaves_2.wav"),
		"res://assets/audio/act024/skeleton_mud_0.wav": preload("res://assets/audio/act024/skeleton_mud_0.wav"),
		"res://assets/audio/act024/skeleton_mud_1.wav": preload("res://assets/audio/act024/skeleton_mud_1.wav"),
		"res://assets/audio/act024/skeleton_mud_2.wav": preload("res://assets/audio/act024/skeleton_mud_2.wav"),
		"res://assets/audio/act024/skeleton_stone_0.wav": preload("res://assets/audio/act024/skeleton_stone_0.wav"),
		"res://assets/audio/act024/skeleton_stone_1.wav": preload("res://assets/audio/act024/skeleton_stone_1.wav"),
		"res://assets/audio/act024/skeleton_stone_2.wav": preload("res://assets/audio/act024/skeleton_stone_2.wav"),
		"res://assets/audio/act024/skeleton_water_0.wav": preload("res://assets/audio/act024/skeleton_water_0.wav"),
		"res://assets/audio/act024/skeleton_water_1.wav": preload("res://assets/audio/act024/skeleton_water_1.wav"),
		"res://assets/audio/act024/skeleton_water_2.wav": preload("res://assets/audio/act024/skeleton_water_2.wav"),
		"res://assets/audio/act024/skeleton_wet_stone_0.wav": preload("res://assets/audio/act024/skeleton_wet_stone_0.wav"),
		"res://assets/audio/act024/skeleton_wet_stone_1.wav": preload("res://assets/audio/act024/skeleton_wet_stone_1.wav"),
		"res://assets/audio/act024/skeleton_wet_stone_2.wav": preload("res://assets/audio/act024/skeleton_wet_stone_2.wav"),
		"res://assets/audio/act024/take_blade_0.wav": preload("res://assets/audio/act024/take_blade_0.wav"),
		"res://assets/audio/act024/take_named_0.wav": preload("res://assets/audio/act024/take_named_0.wav"),
		"res://assets/audio/act024/take_purse_0.wav": preload("res://assets/audio/act024/take_purse_0.wav"),
		"res://assets/audio/act024/take_relic_0.wav": preload("res://assets/audio/act024/take_relic_0.wav"),
	}
	_prepare_acoustics()

func bind_combat(attack: Node, hero: Node) -> void:
	_hero = hero as Node2D
	_health = hero.health
	attack.swung.connect(_play_swing)
	if attack.has_signal(&"impact"):
		attack.connect(&"impact", _impact)
	hero.health_changed.connect(_health_changed)
	var marker := hero.get_node_or_null("Marker")
	if marker != null and marker.has_signal(&"footstep"):
		marker.connect(&"footstep", _step)

func set_journey_zone(zone: String) -> void:
	if zone == journey_zone:
		return
	var aliases := {"start":"camp","forest":"black_thicket","thicket":"black_thicket","chapel":"flooded_chapel","road":"ash_road","watch":"ash_road","court":"grave_court","boss":"grave_court"}
	var key: String = aliases.get(zone,zone)
	if key != "" and key not in ZONES:
		return
	journey_zone = key
	if _scene_set:
		_update_journey_mix()

func set_journey_boss(active: bool) -> void:
	if active != _journey_boss:
		_journey_boss = active
		if _scene_set:
			_update_journey_mix()

func set_scene(at: Vector2, encounter: String, camp: String, cleared: bool) -> void:
	_scene_set = true
	_at = at
	_near_camp = camp
	_encounter = encounter
	_cleared = cleared
	_update_journey_mix()

func _route_fallback() -> String:
	var x := _at.x
	return JOURNEY.ZONES[JOURNEY.zone(x)]

func _update_journey_mix() -> void:
	var zone := journey_zone if journey_zone != "" else _route_fallback()
	if _journey_boss or _encounter == "boss":
		zone = "grave_court"
	elif _encounter == "chapel":
		zone = "flooded_chapel"
	for id: String in ZONES:
		_gains[StringName("score_"+id)] = QUIET
		_gains[StringName("field_"+id)] = QUIET
	var score_levels := {"camp":-24.0,"black_thicket":-21.0,"flooded_chapel":-15.0,"ash_road":-19.0,"grave_court":-19.0}
	var field_levels := {"camp":-33.0,"black_thicket":-34.0,"flooded_chapel":-35.0,"ash_road":-34.0,"grave_court":-38.0}
	_gains[StringName("score_"+zone)] = QUIET if _cleared else (-12.0 if _journey_boss or _encounter == "boss" else float(score_levels[zone]) + (1.5 if _encounter != "" else -1.0))
	_gains[StringName("field_"+zone)] = float(field_levels[zone]) - (6.0 if _cleared else (3.0 if _encounter != "" else 0.0))
	var interior := float(_interior_amount.call(_at)) if _interior_amount.is_valid() else (1.0 if zone == "flooded_chapel" else 0.0)
	var stream_distance := absf(_at.x-(JOURNEY.BEATS[1]-30.0))
	var stream_gain := lerpf(-33.0, QUIET, smoothstep(42.0,355.0,stream_distance))
	_gains[&"water"] = lerpf(-46.0,-33.0,clampf(interior,0,1)) if zone == "flooded_chapel" else (stream_gain if zone == "black_thicket" else QUIET)
	_gains[&"fire"] = -26.0 if _near_camp != "" else (-34.0 if zone == "camp" else QUIET)

func _process(delta: float) -> void:
	_impact_hold = maxf(0.0, _impact_hold - delta)
	_enemy_step_hold = maxf(0.0, _enemy_step_hold - delta)
	_duck = maxf(0.0, _duck - delta)
	_capture_hold = maxf(0.0, _capture_hold - delta)
	var duck_target := 1.0 if _duck > 0.0 or _capture_hold > 0.0 else 0.0
	_duck_mix = lerpf(_duck_mix,duck_target,1.0-exp(-delta*(20.0 if duck_target > _duck_mix else 3.5)))
	# Gain changes are smoothed in linear amplitude, not logarithmic units.
	for id in _layers:
		var stem: AudioStreamPlayer = _layers[id]
		# Do not decode silent zones. Stop only once the crossfade has finished.
		if float(_gains[id]) <= QUIET:
			if not stem.playing: continue
			if stem.volume_db < -66.0:
				stem.stop()
				stem.volume_db = QUIET
				continue
		elif not stem.playing:
			stem.play()
		var duck_db := _duck_mix * (3.0 if stem.bus == &"ActMusic" else 4.5)
		var dst := db_to_linear(float(_gains[id]) - duck_db)
		var gain := lerpf(db_to_linear(stem.volume_db), dst, 1.0 - exp(-delta * (11.0 if _duck_mix > 0.35 else 3.7)))
		stem.volume_db = maxf(QUIET, linear_to_db(gain))
	var room_target := float(_interior_amount.call(_at)) if _interior_amount.is_valid() else 0.0
	_room = lerpf(_room, clampf(room_target,0,1), 1.0-exp(-delta*6.0))
	if is_instance_valid(_room_effect):
		_room_effect.wet = lerpf(0.025,0.24,_room)

func _step(at: Vector2 = Vector2.INF) -> void:
	if not _scene_set or not is_instance_valid(_hero):
		return
	var point: Vector2 = _hero.global_position if at == Vector2.INF else at
	_foot(point, &"hero")

func play_cue(kind: StringName, at_source: Vector2 = Vector2.INF) -> void:
	if not BANK.has(kind):
		return
	if kind in CONTACT_CUES:
		if _impact_hold > 0.0:
			return
		_impact_hold = 0.065
	last_played = kind
	var options: Array = BANK[kind]
	var variant := int(_variation.get(kind, 0))
	_variation[kind] = variant + 1
	var priority := String(kind).begins_with("boss_")
	var foot := kind in [&"leaf", &"mud", &"stone"]
	var start := 7 if priority else (4 if foot else 0)
	var stop := 10 if priority else (7 if foot else 4)
	var chosen: AudioStreamPlayer
	for i in range(start, stop):
		if not _voices[i].playing:
			chosen = _voices[i]
			break
	if chosen == null:
		chosen = _voices[start + (variant % (stop - start))]
	if priority:
		_duck = maxf(_duck, 0.34 if kind == &"boss_strike" else 1.10)
	chosen.stream = options[_choose_sample(kind, options.size())]
	var distance_gain := 0.0
	if _scene_set and at_source != Vector2.INF and not priority and not foot:
		distance_gain = -clampf((_at.distance_to(at_source) - 35.0) / 30.0, 0.0, 9.0)
	chosen.volume_db = float(EFFECT_GAIN[kind]) + distance_gain + (_audio_rng.randf_range(-1.7, 1.0) if kind in CONTACT_CUES else 0.0)
	chosen.pitch_scale = 1.0 if options.size() == 1 else _audio_rng.randf_range(0.925, 1.078)
	chosen.play()

func _mace_equipped() -> bool:
	var inventory := get_parent().get_node_or_null("HUD/FieldInventory")
	if inventory == null:
		return false
	var weapon: Variant = inventory.get("weapon")
	if weapon is not Dictionary:
		return false
	return weapon.get("kind","") == "mace" or String(weapon.get("id","")).begins_with("mace_") or weapon.get("id","") == "heavy_iron"

func _play_swing(_direction: Vector2) -> void:
	# Emitted at the actual swing, not at target acquisition or interrupted windup.
	play_cue(&"mace_swing" if _mace_equipped() else &"swing")

func _impact(target: Node, blocked: bool) -> void:
	if not is_instance_valid(target):
		return
	var point := (target as Node2D).global_position if target is Node2D else Vector2.INF
	if blocked:
		play_cue(&"block",point)
		return
	var kind := String(target.get("variant")) if target.get("variant") != null else ""
	if kind.begins_with("wolf") or kind.begins_with("boar"):
		play_cue(&"flesh",point)
	elif kind in ["armored_knight","grave_champion"] or target.has_signal(&"summon_requested"):
		play_cue(&"armor",point)
	else:
		play_cue(&"mace_bone" if _mace_equipped() else &"bone",point)

func _health_changed(current: int) -> void:
	if current < _health:
		play_cue(&"hurt")
	_health = current

func _apply_level(index: int) -> void:
	var bus_index := AudioServer.get_bus_index(BUS[index])
	AudioServer.set_bus_mute(bus_index, _volumes[index] < 0.005)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(0.001, _volumes[index])))

func apply_volume(index: int, value: float) -> void:
	if index < 0 or index >= BUS.size():
		return
	_volumes[index] = clampf(value, 0, 1)
	_apply_level(index)
	var config := ConfigFile.new()
	var error := config.load(CONFIG)
	# Preserve unrelated sections if later settings share this config.
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("Audio config was unreadable; recreating.")
	for i in BUS.size():
		config.set_value("volume", String(BUS[i]), _volumes[i])
	if config.save(CONFIG) != OK:
		push_warning("Could not save Act I audio settings.")

func make_settings() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	for i in BUS.size():
		var index := i
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		box.add_child(row)
		var name_label := Label.new()
		name_label.text = CAPTIONS[i]
		name_label.custom_minimum_size.x = 142
		row.add_child(name_label)
		var range_ := HSlider.new()
		range_.max_value = 100
		range_.value = 100.0 * _volumes[i]
		range_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		range_.custom_minimum_size = Vector2(112, 28)
		range_.tooltip_text = CAPTIONS[i]
		row.add_child(range_)
		var number := Label.new()
		number.custom_minimum_size.x = 39
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.text = "%d%%" % roundi(range_.value)
		row.add_child(number)
		range_.value_changed.connect(func(value: float) -> void:
			number.text = "%d%%" % roundi(value)
			apply_volume(index, value / 100.0)
		)
	return box



func _prepare_acoustics() -> void:
	add_to_group("act_acoustics")
	if AudioServer.get_bus_index(ROOM_BUS) < 0:
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, ROOM_BUS)
		AudioServer.set_bus_send(index, &"ActEffects")
		var verb := AudioEffectReverb.new()
		verb.room_size = 0.47
		verb.damping = 0.48
		verb.predelay_msec = 31.0
		verb.dry = 0.87
		verb.wet = 0.025
		AudioServer.add_bus_effect(index, verb)
	_room_effect = AudioServer.get_bus_effect(AudioServer.get_bus_index(ROOM_BUS),0) as AudioEffectReverb
	if AudioServer.get_bus_index(FAR_BUS) < 0:
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, FAR_BUS)
		AudioServer.set_bus_send(index, &"ActEffects")
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 2350.0
		AudioServer.add_bus_effect(index, lp)
	for i in range(6):
		_feet.append(_new_spatial(FOOT_RANGE))
	for i in range(4):
		_event_voices.append(_new_spatial(570.0))
	get_tree().node_added.connect(_possible_walker)

func _new_spatial(distance: float) -> AudioStreamPlayer2D:
	var voice := AudioStreamPlayer2D.new()
	voice.bus = &"ActEffects"
	voice.max_distance = distance
	voice.attenuation = 1.28
	voice.panning_strength = 1.35
	add_child(voice)
	return voice

func _possible_walker(node: Node) -> void:
	if node.has_signal(&"footstep") and node.has_method("take_hit"):
		node.connect(&"footstep", _enemy_foot)

func set_acoustics(surface: Callable, room: Callable) -> void:
	_surface_at = surface
	_interior_amount = room

func _enemy_foot(point: Vector2, variant: StringName) -> void:
	if _scene_set and not String(variant).begins_with("wolf") and not String(variant).begins_with("boar"):
		_foot(point, variant)

func _foot(point: Vector2, walker: StringName) -> void:
	var kind := walker
	if kind == &"grave_champion":
		kind = &"armored_knight"
	if kind not in [&"hero", &"skeleton", &"bone_warrior", &"armored_knight"]:
		kind = &"skeleton"
	var distance := _at.distance_to(point)
	var hero_step := kind == &"hero"
	if not hero_step and (distance > FOOT_RANGE * 0.85 or _enemy_step_hold > 0.0):
		return
	var surface: StringName = &"leaves"
	if _surface_at.is_valid():
		surface = StringName(_surface_at.call(point))
	else:
		surface = &"stone" if point.x >= 1570.0 or _near_camp == "chapel" else (&"mud" if point.x > 665.0 and point.x < 1010.0 else &"leaves")
	if surface == &"leaf":
		surface = &"leaves"
	if surface not in [&"leaves",&"mud",&"stone",&"wet_stone",&"water",&"wood"]:
		surface = &"leaves"
	var start := 0 if hero_step else 2
	var stop := 2 if hero_step else 6
	var chosen: AudioStreamPlayer2D = null
	var farthest := distance
	for i in range(start,stop):
		var voice := _feet[i]
		if not voice.playing:
			chosen = voice
			break
		var current := _at.distance_to(voice.global_position)
		if not hero_step and current > farthest + 28.0:
			farthest = current
			chosen = voice
	if chosen == null:
		if not hero_step:
			return
		chosen = _feet[0]
	var gain := -24.0 if hero_step else (-31.0 if kind != &"armored_knight" else -28.0)
	if hero_step:
		_hero_foot_count += 1
		gain -= 2.25 * float(_hero_foot_count % 2)
	else:
		_enemy_step_hold = 0.115
	if surface == &"water":
		gain += 1.7
	if _duck > 0.0:
		gain -= 5.0
	_spatial(chosen, "%s_%s" % [kind,surface], 4 if hero_step else 3, point, gain, _room > 0.22 and distance < 130.0)
	last_surface = surface
	last_foot_variant = kind
	last_played = surface

func _spatial(voice: AudioStreamPlayer2D, key: String, count: int, point: Vector2, gain: float, indoors: bool = false) -> void:
	var n := int(_variation.get(key,0))
	_variation[key] = n+1
	var pick := _choose_sample("foot:" + key, count)
	var path := FOLEY_ROOT + key + "_" + str(pick) + ".wav"
	var clip: AudioStreamWAV = _024_bank.get(path)
	if WOOD_BANK.has(key):
		var wood_options: Array = WOOD_BANK[key]
		clip = wood_options[pick % wood_options.size()]
	if clip == null:
		return
	# Retire the previous spatial clip before changing its bus and sample.
	if voice.playing: voice.stop()
	voice.global_position = point
	voice.bus = ROOM_BUS if indoors else (FAR_BUS if _at.distance_to(point) >= 155.0 else &"ActEffects")
	voice.stream = clip
	voice.volume_db = gain + (_audio_rng.randf_range(-1.4,0.9) if count > 1 else 0.0)
	voice.pitch_scale = _audio_rng.randf_range(0.94, 1.064) if count > 1 else 1.0
	voice.play()
	last_024 = StringName(key)

func _item_foley(id: String) -> String:
	if id in ["gold","coins","scrap","purse","coin","materials","salvage","silver_coin"]:
		return "purse"
	if id in ["wax_seal","silver_relic","ember_potion"]:
		return "relic"
	return "blade"

func loot_landed(item_id: String, at: Vector2) -> void:
	_spatial(_event_voices[3], "land_" + _item_foley(item_id), 1, at, -17.0, _room > 0.22)

func loot_picked(item_id: String, at: Vector2) -> void:
	var cue := "take_named" if item_id == "grave_trophy" else "take_" + _item_foley(item_id)
	_spatial(_event_voices[3], cue, 1, at, -13.0 if cue == "take_named" else -16.0, _room > 0.22)

func sanctuary_capture(point: Vector2) -> void:
	_capture_counter += 1
	var serial := _capture_counter
	_capture_hold = 1.75
	_spatial(_event_voices[0],"chain",1,point,-12.0,true)
	await get_tree().create_timer(0.42,false).timeout
	if not is_inside_tree() or serial != _capture_counter:
		return
	_spatial(_event_voices[1],"sanctuary_bell",1,point,-7.0,true)
	await get_tree().create_timer(0.19,false).timeout
	if not is_inside_tree() or serial != _capture_counter:
		return
	_spatial(_event_voices[2],"sanctuary_echo",1,point+Vector2(38,-15),-15.0,true)
