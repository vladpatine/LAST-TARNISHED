extends Node
const J := preload("res://scenes/run/journey025.gd")
var run: Node
var atlas: CanvasLayer
var scenery: Node2D
var focus := Vector2.ZERO
var latest_zone := -1
var forewarning := false
var ember_boar: Node2D
var safe_reached := false
var time_played := 0.0
var crossed_exit := false
var events: Array[String] = []

const CAPTURE_ROSTERS := {
	"chapel": [
		["skeleton","skeleton","bone_warrior","skeleton","skeleton"],
		["bone_warrior","skeleton","wolf_black","skeleton","bone_warrior","skeleton"],
		["armored_knight","skeleton","grave_champion","bone_warrior","skeleton","skeleton","bone_warrior"]],
	"watch": [
		["bone_warrior","skeleton","wolf_black","skeleton","bone_warrior","skeleton"],
		["wolf_white","bone_warrior","skeleton","bone_warrior","skeleton","armored_knight","skeleton"],
		["grave_champion","skeleton","armored_knight","bone_warrior","wolf_black","skeleton","bone_warrior","skeleton"]]
}
const CAPTURE_NAMES := ["Передовой дозор","Атака с флангов","Натиск стражи"]
var capture_phase := -1

func bind(owner_run: Node) -> void:
	run = owner_run
	atlas = preload("res://scripts/ui/act_atlas.gd").new()
	run.add_child(atlas)
	atlas.bind(run)
	atlas.configure_journey(Vector2(-240,-540),Vector2(J.EXIT_X+190,540))
	scenery = preload("res://scenes/run/journey_scenery025.gd").new()
	scenery.run = run
	run.add_child(scenery)
	run.move_child(scenery, run.world.get_index())
	var waymarks := preload("res://scenes/run/waymarks026.gd").new()
	add_child(waymarks)
	var details := preload("res://scenes/run/journey_details025.gd").new()
	details.run = run
	run.add_child(details)
	run.move_child(details,run.world.get_index())
	sync()
	register(&"start","Лесная кромка",J.site(&"start"))
	checkpoint("start")

func register(id: StringName, title: String, at: Vector2) -> void:
	if not atlas.sites.has(String(id)):
		atlas.reveal(id,title,at)

func checkpoint(id: String) -> void:
	var at := pos(id)
	var title: String = {"start":"Лесная кромка","chapel":"Колокол","watch":"Сторожевой пост","approach":"Дозорный огонь","exit":"Открытый порог"}.get(id,id)
	atlas.set_safe(id,String(title),at)
	run.act.atlas = atlas.export_atlas()

func can_enter_graves() -> bool:
	return run.act.claimed.has("ash") and run.act.claimed.has("lighting")

func pos(id: String) -> Vector2:
	if id == "exit":
		return Vector2(J.EXIT_X - 140.0,J.trail(J.EXIT_X))
	if id == "chapel":
		return J.chapel_entry()
	if id == "watch":
		return J.site(&"watch")+Vector2(28,30)
	return J.site(StringName(id))

func save_at(id: String) -> Error:
	checkpoint(id)
	return run.act.save_at(id)

func sync() -> void:
	if run.act.watch:
		atlas.open_shortcut("watch_path","Тропа дозора",J.routes()[1])
	if run.act.claimed.has("sluice"):
		atlas.open_shortcut("sluice","Проход через затопленные руины",J.routes()[0])

func resume() -> void:
	if not run.act.atlas.is_empty():
		atlas.import_atlas(run.act.atlas)
	register(&"start","Лесная кромка",J.site(&"start"))
	checkpoint(run.act.checkpoint)
	sync()

func event(id: String) -> void:
	events.append(id)

func tick(delta: float) -> void:
	time_played += delta
	var at: Vector2 = run.player.global_position
	var lair := J.site(&"boar_ember")
	if run.act.wave >= 1 and at.distance_to(lair)<156.0:
		register(&"boar_ember","Логово багрового вепря",lair)
		if not run.act.claimed.has("boar_ember") and not is_instance_valid(ember_boar):
			ember_boar = run.waves.spawn_unit("boar_ember",lair,false)
			ember_boar.modulate.a = 0.40
			ember_boar.create_tween().tween_property(ember_boar,"modulate:a",1.0,0.29)
			event("boar_ember")
	var zone := J.zone(at.x)
	if zone != latest_zone:
		latest_zone = zone
		run.zone_clock = 2.5
		var audio := run.get_node("DungeonAudio")
		if audio.has_method("set_journey_zone"):
			audio.call("set_journey_zone",J.ZONES[zone])
		event("zone-%d" % zone)
	for id: StringName in [&"junction",&"chapel",&"watch",&"ash",&"approach",&"boss"]:
		if at.distance_to(J.site(id)) < (205.0 if id != &"watch" else 114.0):
			var title := {&"junction":"Межевой столб",&"chapel":"Затопленное святилище",&"watch":"Сторожевой пост",&"ash":"Пепельный тракт",&"approach":"Дозорный огонь",&"boss":"Могильный двор"}
			register(id,title[id],J.site(id))
	var river_x: float = J.BEATS[1]-30.0
	var crossing := Vector2(river_x,J.trail(river_x))
	if at.distance_to(crossing)<295.0:
		register(&"bridge","Деревянный мост",crossing)
	if at.distance_to(J.site(&"approach")) < 160 and run.encounter == "" and run.act.claimed.has("ash") and not forewarning and not run.boss_won:
		forewarning = true
		run.cue.play()
		run.enemy_label.text = "ЗЕМЛЯ ДРОГНУЛА"
	if run.boss_won and at.x >= J.EXIT_X and absf(at.y-J.trail(J.EXIT_X))<68.0 and not crossed_exit:
		crossed_exit = true
		run._finish_act()

func begin(id: String, at: Vector2, roster: Array, seconds: float, style: String = "", entries := PackedVector2Array()) -> void:
	run.encounter = id
	focus = at
	run.waves.encounter_variation = style
	run.waves.begin_encounter(roster,at,seconds,entries)
	event(id)

func begin_capture(id: String) -> void:
	if not CAPTURE_ROSTERS.has(id) or run.act.held(id) or not run.encounter.is_empty():
		return
	capture_phase = 0
	var at := J.chapel_entry()+Vector2(4,22) if id == "chapel" else J.site(&"watch")+Vector2(0,56)
	begin(id,at,CAPTURE_ROSTERS[id][capture_phase],0.34,"capture",_capture_entries())
	event("%s-phase-1" % id)
	run.cue.play()

func _capture_entries() -> PackedVector2Array:
	if capture_phase == 0:
		return PackedVector2Array([Vector2(-1,0.5),Vector2(1,0.55),Vector2(-0.34,1.0)])
	if capture_phase == 1:
		return PackedVector2Array([Vector2(1,-0.21),Vector2(-1,-0.21),Vector2(-0.35,1.0),Vector2(0.4,1.0)])
	return PackedVector2Array([Vector2(0.22,1.0),Vector2(-1,0.2),Vector2(1,-0.1),Vector2(1,0.65),Vector2(-1,0.65)])

func advance_capture(id: String) -> bool:
	if capture_phase < 0 or not CAPTURE_ROSTERS.has(id):
		return false
	if capture_phase >= CAPTURE_NAMES.size()-1:
		event("%s-defense-won" % id)
		capture_phase = -1
		return false
	capture_phase += 1
	begin(id,focus,CAPTURE_ROSTERS[id][capture_phase],0.32,"capture",_capture_entries())
	event("%s-phase-%d" % [id,capture_phase+1])
	run.cue.play()
	return true

func capture_title(id: String) -> String:
	return "ОБОРОНА СВЯТИЛИЩА" if id == "chapel" else "ОБОРОНА СТОРОЖКИ"

func capture_status(id: String) -> String:
	var phase := clampi(capture_phase,0,CAPTURE_NAMES.size()-1)
	var roster: Array = CAPTURE_ROSTERS[id][phase]
	var remaining: int = run.waves.remaining
	var pending: int = roster.size()-run.waves.next_enemy
	var active := maxi(0,remaining-pending)
	var notice := "Подкрепление подходит" if active == 0 and pending > 0 else "%d в бою" % active
	if active > 0 and pending > 0:
		notice += " · %d на подходе" % pending
	return "Волна %d/%d · %s | %s" % [phase+1,CAPTURE_NAMES.size(),CAPTURE_NAMES[phase],notice]

func route() -> void:
	var at: Vector2 = run.player.global_position
	if run.encounter != "":
		if run.encounter != "boss" and at.distance_to(focus) > (790.0 if run.encounter in ["forest","ash"] else 540.0):
			var was_capture: bool = run.encounter in ["chapel","watch"]
			run.waves.reset_active()
			run.encounter = ""
			if was_capture:
				event("capture-retreat")
				capture_phase = -1
				run.enemy_label.text = "ОБОРОНА ПРЕРВАНА · МОЖНО НАЧАТЬ ЗАНОВО"
		return
	if run.outpost_return != "":
		var id: String = run.outpost_return
		var post: Vector2 = run.chapel.capture_point() if id == "chapel" else pos(id)
		if at.distance_to(post) <= (60.0 if id == "chapel" else 84.0):
			run._capture(id)
		return
	if run.act.wave >= 1 and not run.act.claimed.has("risk") and at.distance_to(run.caches.risk) < 66.0:
		run.wave_label.text = "ЗАСАДА В РУИНАХ"
		begin("risk",run.caches.risk,["bone_warrior","skeleton","skeleton"],0.84,"ambush",PackedVector2Array([Vector2.LEFT,Vector2.RIGHT,Vector2.UP]))
		return
	if run.act.wave >= 1 and not run.act.claimed.has("den") and at.distance_to(J.site(&"den")) < 108.0:
		run.wave_label.text = "ЛОГОВО ВОЛКОВ"
		register(&"den","Логово волков",J.site(&"den"))
		begin("den",J.site(&"den"),["wolf_black","wolf_white","wolf_black"],.88,"ambush",PackedVector2Array([Vector2(-1,-.45),Vector2(1,-.35),Vector2(.5,-1)]))
		return
	if run.act.wave < 3:
		var road: Vector2 = run._road_point(run.act.wave)
		if (run.act.wave != 1 or at.x >= 2270.0) and at.x >= road.x - 42.0 and at.x <= road.x+158.0 and (run.act.wave == 2 or absf(at.y-road.y)<255.0):
			run.wave_index = run.act.wave
			run.wave_label.text = ["ЗАСАДА В ЧАЩЕ","ДОЗОР НА ПЕРЕПРАВЕ","ПОДХОД К СВЯТИЛИЩУ"][run.act.wave]
			var side := PackedVector2Array([Vector2(-1,-.3),Vector2(1,.32),Vector2(-1,.45),Vector2(1,-.43)])
			var stage_center := Vector2(road.x,clampf(at.y,-330,330))
			begin("forest",stage_center,run.waves.WAVES[run.act.wave],1.15 + run.act.wave*0.27,"ambush" if run.act.wave==0 else ("bridge" if run.act.wave==1 else ""),side)
		return
	if not run.act.chapel and at.distance_to(J.chapel_entry()) <= 89.0:
		begin_capture("chapel")
		return
	if not run.act.chapel:
		return
	if not run.act.claimed.has("ash") and at.distance_to(J.site(&"ash")+Vector2(170,0)) < 230.0:
		run.wave_label.text = "ПОГОНЯ ПО ТРАКТУ"
		begin("ash",J.site(&"ash")+Vector2(195,0),["armored_knight","skeleton","bone_warrior","skeleton","grave_champion","bone_warrior","grave_champion"],1.12,"pursuit")
		return
	if not run.act.claimed.has("elite") and at.distance_to(run.caches.elite) < 64.0:
		run.wave_label.text = "СКЛЕП БЕЗ ИМЕНИ"
		begin("elite",run.caches.elite,["bone_warrior","grave_champion","armored_knight","grave_champion"],1.04,"ambush")
		return
	if can_enter_graves() and not run.act.claimed.has("ridge") and at.distance_to(J.site(&"ridge")) < 115.0:
		run.wave_label.text = "СТАЯ НА ПЕПЕЛЬНОМ ГРЕБНЕ"
		register(&"ridge","Пепельный гребень",J.site(&"ridge"))
		begin("ridge",J.site(&"ridge"),["wolf_white","wolf_black","bone_warrior","wolf_black"],.91,"ambush")
		return
	if can_enter_graves() and not run.act.boss_defeated and not safe_reached and at.distance_to(J.site(&"approach")) <= 94.0:
		reach_safe()
	if can_enter_graves() and not run.boss_won and at.x >= J.GATE_X+31.0 and absf(at.y-J.trail(J.GATE_X))<70.0:
		reach_safe()
		run._start_boss()

func reach_safe() -> void:
	if safe_reached or run.act.boss_defeated:
		return
	safe_reached = true
	run.player.heal(run.player.MAX_HEALTH)
	run.loot.snapshot()
	if save_at("approach") == OK:
		run.enemy_label.text = "ДОЗОРНЫЙ ОГОНЬ • СОХРАНЕНО"

func try_interact() -> bool:
	var at: Vector2 = run.player.global_position
	if run.act.claimed.has("ash") and not run.act.claimed.has("chain") and at.distance_to(J.site(&"chain")) < 92.0:
		run.act.claimed["chain"] = true
		event("chain")
		register(&"chain","Арка с цепью",J.site(&"chain"))
		register(&"pyre","Сигнальный костёр",J.site(&"pyre"))
		run.act.atlas = atlas.export_atlas()
		run.loot.request_save()
		run.enemy_label.text = "ЦЕПЬ СНЯТА"
		return true
	if run.act.claimed.has("chain") and not run.act.claimed.has("lighting") and at.distance_to(J.site(&"pyre")) < 92.0:
		run.act.claimed["lighting"] = true
		event("lighting")
		sync()
		run.loot.request_save()
		run.cue.play()
		run.enemy_label.text = "СИГНАЛ ДАН • СТОРОЖ ПРОБУДИЛСЯ"
		return true
	if run.act.chapel and not run.act.claimed.has("crypt") and at.distance_to(run.caches.crypt)<78.0:
		_unlock_cache("crypt","Под колокольней",7)
		return true
	if run.act.watch and not run.act.claimed.has("cellar") and at.distance_to(run.caches.cellar)<78.0:
		_unlock_cache("cellar","Погреб сторожки",7)
		return true
	if run.act.chapel and not run.act.claimed.has("sluice") and at.distance_to(Vector2(3220,-42))<95.0:
		_unlock_cache("sluice","Затопленные руины",2)
		sync()
		run.enemy_label.text = "КОРОТКИЙ ПУТЬ НАНЕСЁН НА КАРТУ"
		return true
	return false

func _unlock_cache(id: String, title: String, amount: int) -> void:
	if not run.act.take_loot(id,amount):
		return
	if run.caches.has(id):
		register(StringName(id),title,run.caches[id])
	run.loot.activate(id)
	run.act.atlas = atlas.export_atlas()
	run.loot.request_save()

func offer_local(at: Vector2) -> void:
	if run.act.claimed.has("ash") and not run.act.claimed.has("chain") and at.distance_to(J.site(&"chain")) < 96.0:
		run._offer("Забрать цепь из арки [F]")
	elif run.act.claimed.has("chain") and not run.act.claimed.has("lighting") and at.distance_to(J.site(&"pyre")) < 96.0:
		run._offer("Зажечь сигнальный огонь [F]")
	elif run.act.chapel and not run.act.claimed.has("crypt") and at.distance_to(run.caches.crypt)<78.0:
		run._offer("Обыскать склеп под колокольней [F]")
	elif run.act.watch and not run.act.claimed.has("cellar") and at.distance_to(run.caches.cellar)<78.0:
		run._offer("Открыть погреб [F]")
	elif run.act.chapel and not run.act.claimed.has("sluice") and at.distance_to(Vector2(3220,-42))<95.0:
		run._offer("Разведать проход через руины [F]")
