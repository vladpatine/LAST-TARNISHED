extends Node2D

signal remaining_changed(remaining: int)
signal foe_spawned(foe: Node2D)
signal wave_cleared

const ENEMY_SCENE: = preload("res://scenes/enemies/TestEnemy.tscn")
const WOLF_SCENE := preload("res://scenes/enemies/ForestWolf026.tscn")
const BOAR_SCENE := preload("res://scenes/enemies/ForestBoar027.tscn")
const EMBER_BOAR := preload("res://scenes/enemies/ForestEmberBoar029.tscn")
const RIVER := preload("res://scenes/run/river026.gd")
const JOURNEY := preload("res://scenes/run/journey025.gd")
const SPAWN_MARGIN := 64.0
const ENTRY_RUSTLE := 0.62
const ENTRY_DIRECTIONS: = [
	Vector2(-0.6, -1), Vector2(0.45, 1), Vector2(1, -0.82), Vector2(-1, 0.83), 
	Vector2(0.38, -1), Vector2(-0.46, 1), Vector2(1, 0.67), Vector2(-1, -0.66)
]
const WAVES: = [
	["wolf_black", "skeleton", "skeleton", "skeleton"], 
	["skeleton", "bone_warrior", "skeleton", "bone_warrior", "skeleton", "bone_warrior"], 
	["boar_forest", "bone_warrior", "skeleton", "bone_warrior", "armored_knight", "bone_warrior", "wolf_white", "grave_champion"]
]
const ENEMIES: = {
	"skeleton": [3, 77.0, 9, 1.0], 
	"bone_warrior": [2, 127.0, 7, 1.0], 
	"armored_knight": [6, 59.0, 16, 1.0], 
	"grave_champion": [6, 59.0, 16, 1.0],
	"wolf_black": [3, 121.0, 8, 1.0],
	"wolf_white": [4, 138.0, 11, 1.06],
	"boar_forest": [5, 86.0, 13, 1.04],
	"boar_ember": [96, 96.0, 19, 1.05]
}

@export var target: Node2D

var wave: Array = []
var remaining: = 0
var next_enemy: = 0
var spawn_delay: = 0.0
var wave_index: = 0
var anchored := false
var focal := Vector2.ZERO
var entries := PackedVector2Array()
var gap := 1.1
var encounter_variation := ""
var pending_point := Vector2.ZERO
var pending_time := 0.0
var pending_seed := 0
var last_entry := &""


func start_wave(index: int) -> void :
	anchored = false
	_begin_wave(WAVES[index], index)

func start_chapel_wave(trial: bool) -> void:
	anchored = false
	var roster := ["skeleton", "bone_warrior", "armored_knight", "grave_champion"] if trial else ["skeleton", "bone_warrior", "armored_knight"]
	_begin_wave(roster, 2)

func start_wave_at(index: int, point: Vector2) -> void:
	begin_encounter(WAVES[index], point, 1.55 - 0.15 * index)
	wave_index = index

func begin_encounter(roster: Array, point: Vector2, interval: float, sides := PackedVector2Array()) -> void:
	anchored = true
	focal = point
	gap = interval
	entries = sides
	_begin_wave(roster, 0)

func reset_active() -> void:
	pending_time = 0.0
	last_entry = &""
	queue_redraw()
	for enemy in get_children():
		if enemy.is_in_group("attack_targets") and not enemy.get_meta(&"optional_lair",false):
			enemy.remove_from_group("attack_targets")
			enemy.queue_free()
	wave = []
	next_enemy = 0
	remaining = 0
	remaining_changed.emit(0)

func _begin_wave(roster: Array, index: int) -> void:
	wave_index = index
	wave = roster
	remaining = wave.size()
	next_enemy = 0
	pending_time = 0.0
	last_entry = &""
	queue_redraw()
	spawn_delay = 1.0
	remaining_changed.emit(remaining)


func _physics_process(delta: float) -> void :
	if next_enemy >= wave.size():
		return
	if pending_time > 0.0:
		pending_time = maxf(0.0,pending_time-delta)
		queue_redraw()
		if pending_time > 0.0:
			return
		_commit_spawn(pending_point,&"stirring")
		return
	spawn_delay -= delta
	if spawn_delay > 0.0:
		return
	var preferred := _spawn_position()
	# Keep capture fronts meaningful: choose a nearby valid place and telegraph it.
	var point := Vector2.INF if encounter_variation == "capture" else _hidden_entry(preferred)
	if point != Vector2.INF:
		_commit_spawn(point,&"hidden")
	else:
		pending_point = _visible_entry(preferred)
		pending_seed = next_enemy+floori(pending_point.x)
		pending_time = _entry_duration()
		queue_redraw()

func _entry_duration() -> float:
	return 0.48 if encounter_variation == "capture" else ENTRY_RUSTLE

func _commit_spawn(point: Vector2, reveal: StringName) -> void:
	var enemy := spawn_unit(wave[next_enemy],point,true)
	last_entry = reveal
	if reveal == &"stirring":
		# The mound breaks a beat before the silhouette rises; no sudden complete sprite.
		enemy.modulate.a = 0.35
		enemy.create_tween().tween_property(enemy,"modulate:a",1.0,0.23)
	next_enemy += 1
	spawn_delay = gap if anchored else 2.1-wave_index*0.35

func _hidden_entry(preferred: Vector2) -> Vector2:
	if not is_instance_valid(target):
		return Vector2.INF
	var origin := target.global_position
	var map: Node = get_parent().get_parent().get("act_map")
	var camera := get_viewport().get_camera_2d()
	var space := get_world_2d().direct_space_state
	var dirs: Array[Vector2] = []
	var axis := origin.direction_to(preferred)
	if axis.is_zero_approx():
		axis = Vector2.RIGHT
	for a: float in [0.0,0.36,-0.36,0.72,-0.72,1.15,-1.15,1.61,-1.61,2.18,-2.18,PI]:
		dirs.append(axis.rotated(a))
	var candidates: Array[Vector2] = [preferred]
	# Never send an anchored grave/bridge spawn beyond a closed obstacle.
	for distance: float in [285.0,350.0,408.0,465.0]:
		for dir: Vector2 in dirs:
			if encounter_variation in ["bridge","pursuit"] and dir.dot(axis)<0.1:
				continue
			candidates.append(origin + dir * distance)
	for candidate: Vector2 in candidates:
		if candidate.x < -200.0 or candidate.x > JOURNEY.EXIT_X + 120.0 or absf(candidate.y)>475.0:
			continue
		if anchored and candidate.distance_squared_to(focal)>495.0*495.0:
			continue
		if candidate.distance_squared_to(origin)<148.0*148.0:
			continue
		if not _bank_allows(candidate,origin) or not _concealed(candidate,map,camera) or not spawn_clearance.open(space,candidate):
			continue
		var ray := PhysicsRayQueryParameters2D.create(candidate,origin,2)
		if space.intersect_ray(ray).is_empty():
			return candidate
	return Vector2.INF

func _bank_allows(candidate: Vector2, origin: Vector2) -> bool:
	if RIVER.surface(candidate)==&"water":
		return false
	if encounter_variation!="bridge":
		return true
	var river_x := RIVER.crossing_point().x
	return (candidate.x-river_x)*(origin.x-river_x)>=0.0 or (absf(origin.x-river_x)<=25.0 and RIVER.surface(candidate)==&"wood")

func _visible_entry(preferred: Vector2) -> Vector2:
	var space := get_world_2d().direct_space_state
	var origin := target.global_position if is_instance_valid(target) else focal
	var axis := origin.direction_to(preferred)
	if axis.is_zero_approx(): axis=Vector2.RIGHT
	var candidates: Array[Vector2] = [preferred]
	for radius: float in [144.0,111.0,82.0,62.0,44.0,32.0]:
		for angle: float in [0.0,.53,-.53,1.02,-1.02,1.58,-1.58,2.13,-2.13,PI]:
			candidates.append(origin+axis.rotated(angle)*radius)
	for candidate: Vector2 in candidates:
		if absf(candidate.y)>500.0 or candidate.x<-205.0 or candidate.x>JOURNEY.EXIT_X+120.0:
			continue
		var minimum := 61.0 if encounter_variation == "capture" else 31.0
		if candidate.distance_squared_to(origin)<minimum*minimum or not _bank_allows(candidate,origin):
			continue
		if spawn_clearance.open(space,candidate) and space.intersect_ray(PhysicsRayQueryParameters2D.create(candidate,origin,2)).is_empty():
			return candidate
	return spawn_clearance.nearest_spawn(space,origin)

func _concealed(point: Vector2, map: Node, camera: Camera2D) -> bool:
	if is_instance_valid(map) and map.has_method("is_visually_hidden") and bool(map.call("is_visually_hidden",point)):
		return true
	if not is_instance_valid(camera):
		return false
	var half_view := get_viewport_rect().size/(2.0*camera.zoom)
	var delta := (point-camera.get_screen_center_position()).abs()
	return delta.x>half_view.x+SPAWN_MARGIN or delta.y>half_view.y+SPAWN_MARGIN

func _draw() -> void:
	if pending_time<=0.0:
		return
	var at := to_local(pending_point)
	var progress := 1.0-pending_time/_entry_duration()
	var fur := next_enemy < wave.size() and String(wave[next_enemy]).begins_with("wolf_")
	var alpha := 0.32 * sin(progress*PI) + 0.12
	var size := 8.0 + progress * 9.0
	draw_set_transform(at,0.08,Vector2(1.0,0.4))
	draw_circle(Vector2.ZERO,size,Color(0.10,0.083,0.062,alpha*0.9),true,-1.0,true)
	draw_set_transform(Vector2.ZERO)
	for i in range(7):
		var seed := float(pending_seed+i*137)
		var dir := Vector2.from_angle(sin(seed*0.019)*TAU)
		var adv := fposmod(progress+float(i)*0.09,1.0)
		var off := dir * (5.0 + adv*20.0)
		var p := at+Vector2(off.x,off.y*0.61) - Vector2(0,adv*9.0)
		var c := Color(0.46,0.43,0.31,alpha*(1.0-adv))
		draw_line(p,p+Vector2((2.5 if fur else 3.5)*dir.x,-4.0),c,1.25,true)

var spawn_clearance := preload("res://scripts/input/act_solid_step.gd").new(11.0)

func spawn_unit(variant: String, point: Vector2, counted: bool) -> Node2D:
	var wolf := variant.begins_with("wolf_")
	var recipe := EMBER_BOAR if variant == "boar_ember" else (BOAR_SCENE if variant == "boar_forest" else (WOLF_SCENE if wolf else ENEMY_SCENE))
	var enemy := recipe.instantiate()
	var profile: Array = ENEMIES.get(variant,ENEMIES["skeleton"])
	enemy.position = to_local(spawn_clearance.nearest_spawn(get_world_2d().direct_space_state,point))
	enemy.target = target
	enemy.health = profile[0]
	enemy.move_speed = profile[1]
	enemy.contact_damage = profile[2]
	enemy.variant = StringName(variant)
	if variant == "boar_ember":
		enemy.set_meta(&"optional_lair",true)
	enemy.scale = Vector2.ONE * profile[3]
	if counted:
		enemy.defeated.connect(_on_enemy_defeated, CONNECT_ONE_SHOT)
	add_child(enemy)
	foe_spawned.emit(enemy)
	return enemy


func _spawn_position() -> Vector2:
	var camera: = get_viewport().get_camera_2d()
	var half_view := get_viewport_rect().size / (2.0 * camera.zoom) if is_instance_valid(camera) else Vector2(480,270)
	if anchored:
		var heading: Vector2 = entries[next_enemy % entries.size()] if not entries.is_empty() else ENTRY_DIRECTIONS[next_enemy % ENTRY_DIRECTIONS.size()]
		var heading_unit := heading.normalized()
		var distance_out := 137.0 + float(next_enemy%3)*21.0
		if encounter_variation == "capture":
			distance_out = 123.0 + float(next_enemy%3)*19.0
		elif encounter_variation == "ambush":
			distance_out = 114.0 + float(next_enemy%3)*25.0
		elif encounter_variation == "bridge":
			heading_unit = Vector2(1.0,heading_unit.y*0.32).normalized()
			distance_out = 165.0 + float(next_enemy%2)*22.0
		elif encounter_variation == "pursuit":
			heading_unit = Vector2(1.0,heading_unit.y*0.46).normalized()
			distance_out = 141.0 + float(next_enemy)*12.0
		var x := clampf(focal.x + heading_unit.x*distance_out,-205.0,JOURNEY.EXIT_X + 120.0)
		return Vector2(x,clampf(focal.y+heading_unit.y*distance_out,-500.0,500.0))
	var direction: Vector2 = ENTRY_DIRECTIONS[(next_enemy + wave_index * 3) % ENTRY_DIRECTIONS.size()]
	direction = direction.normalized()
	var edge_distance: = minf(half_view.x / absf(direction.x), half_view.y / absf(direction.y))
	var center := camera.get_screen_center_position() if is_instance_valid(camera) else target.global_position
	return center + direction * (edge_distance + SPAWN_MARGIN)


func _on_enemy_defeated() -> void :
	remaining -= 1
	remaining_changed.emit(remaining)
	if remaining == 0:
		wave_cleared.emit()