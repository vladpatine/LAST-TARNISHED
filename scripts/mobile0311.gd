extends Node
## Small local breadcrumb, separate from the game save. No network access.
const FILE := "user://last_run_0311.txt"
var run: Node
var previous := ""
var current := ""
var last_key := ""
var elapsed := 0.0
var crossing := ""
var interval := 0.0
var report: ColorRect
var message: Label

static func enabled() -> bool:
	return OS.get_name()=="Android" or "--mobile-check" in OS.get_cmdline_user_args()

func bind(owner_run: Node, ui: Node) -> void:
	run = owner_run
	if not get_tree().has_meta(&"previous_mobile_session"):
		var record := FileAccess.get_file_as_string(FILE) if FileAccess.file_exists(FILE) else ""
		get_tree().set_meta(&"previous_mobile_session",record.left(180))
	previous = str(get_tree().get_meta(&"previous_mobile_session"))
	var button := Button.new()
	button.text = "Диагностика запуска"
	button.custom_minimum_size.y = 36
	button.pressed.connect(show_report)
	ui.settings_stack.add_child(button)
	ui.settings_stack.move_child(button,ui.settings_stack.get_child_count()-2)
	report = ColorRect.new()
	report.color = Color("#120f0dfc")
	ui.settings.add_child(report)
	report.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	report.hide()
	ui.settings.visibility_changed.connect(report.hide)
	message = Label.new()
	message.position = Vector2(55,30)
	message.size = Vector2(850,414)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_size_override("font_size",17)
	message.add_theme_color_override("font_color", Color("#e8ddc6"))
	report.add_child(message)
	var close := Button.new()
	close.text = "Назад"
	close.position = Vector2(325,452)
	close.size = Vector2(310,52)
	close.pressed.connect(report.hide)
	report.add_child(close)
	run.waves.foe_spawned.connect(_spawned)
	_process(0.0)

func _spawned(foe: Node2D) -> void:
	_record("Появился " + str(foe.get("variant")))

func _process(dt: float) -> void:
	if run.state != run.State.COMBAT: return
	elapsed += dt
	interval -= dt
	var x: float = run.player.position.x
	var here := ""
	if x>=1640 and x<2580:
		here = "Река в кадре" if x<1835 else ("Подход к воде" if x<2057 else ("Настил" if x<2270 else ("Дозор на мосту" if x<2323 else "Восточный берег")))
	if crossing != here:
		crossing = here
		if here != "": _record(here)
	var key := "%d/%s/%d" % [run.act.wave,run.encounter,run.journey.latest_zone]
	if key != last_key or interval <= 0.0:
		last_key = key
		_record("В пути" if run.encounter.is_empty() else "Бой")

func _record(event: String) -> void:
	interval = 1.0 if crossing != "" else (3.0 if elapsed < 30.0 else 15.0)
	current = "%d с · %s · %s · X %d · %d FPS" % [int(elapsed),event,run.encounter if not run.encounter.is_empty() else "лес",int(run.player.position.x),Engine.get_frames_per_second()]
	if not crossing.is_empty():
		current += " · %s · шаг %s" % [crossing,str(run.get_node("DungeonAudio").last_surface)]
	var f := FileAccess.open(FILE,FileAccess.WRITE)
	if f:
		f.store_string(current)
		f.close()

func show_report() -> void:
	message.text = "LAST TARNISHED   /   0.31.3 Audio QA\n%s · %s %s · %s\n%s\n\nПрошлый запуск\n%s\n\nСейчас\n%s\n\nСистема · нет сведений о завершении" % [OS.get_model_name(),OS.get_name(),OS.get_version(),Engine.get_architecture_name(),RenderingServer.get_video_adapter_name(),previous if previous!="" else "Нет записи", current if current!="" else "Стартовое меню"]
	report.show()
	if OS.get_name()=="Android" and int(OS.get_version().get_slice(".",0))>=11 and Engine.has_singleton("AndroidRuntime"):
		_read_exit.call_deferred()

func _read_exit() -> void:
	var runtime = Engine.get_singleton("AndroidRuntime")
	var context = runtime.getApplicationContext()
	if context == null: return
	var service = context.getSystemService("activity")
	if service == null: return
	var history = service.getHistoricalProcessExitReasons(context.getPackageName(),0,1)
	if history==null or history.size()==0: return
	var entry = history[0] if history is Array else history.get(0)
	if entry == null: return
	var reason := int(entry.getReason())
	var titles := {1:"Выход приложения",2:"Сигнал",3:"Нехватка памяти",4:"Сбой приложения",5:"Сбой нативного кода",6:"Нет ответа",10:"Остановлено пользователем",16:"Обновление"}
	var text := "Android · %s (%d), статус %d, PSS %d МБ" % [titles.get(reason,"Завершение"),reason,int(entry.getStatus()),int(entry.getPss()/1024.0)]
	message.text = message.text.replace("Система · нет сведений о завершении",text)
