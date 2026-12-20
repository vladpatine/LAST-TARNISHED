extends SceneTree

var failed := 0


func _initialize() -> void:
	call_deferred("_exercise")


func check(holds: bool, context: String) -> void:
	if not holds:
		failed += 1
		push_error(context)


func flush() -> void:
	await process_frame
	await process_frame
	await process_frame


func inside(control: Control) -> bool:
	var rect := control.get_global_rect()
	return Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1.0).encloses(rect)


func fonts() -> void:
	var fonts_spec := [
		[preload("res://assets/fonts/RuslanDisplay-Regular.ttf"), "ЁЙЖё", "RuslanDisplay-OFL.txt"],
		[preload("res://assets/fonts/Merriweather-Regular.ttf"), "ЁЙЖё Рассекающий шаг 0123456789% / [E]", "Merriweather-OFL.txt"]
	]
	for spec in fonts_spec:
		var font: Font = spec[0]
		var sample: String = spec[1]
		for ch in sample:
			check(font.has_char(ch.unicode_at(0)), "Missing glyph %s / %s" % [ch, spec[2]])
		check(FileAccess.get_file_as_string("res://assets/fonts/" + spec[2]).contains("SIL OPEN FONT LICENSE"), "Missing bundled OFL")


func _exercise() -> void:
	fonts()
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	var run := preload("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	current_scene = run
	var ui: Node = run.get_node("ActPolishUI")
	await flush()
	for size in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1920,1080)]:
		root.size = size
		await flush()
		check(inside(run.menu), "Intro menu clips at %s" % [size])
		ui._open_settings()
		await flush()
		var close: Control = ui.audio_column.get_parent().get_child(-1)
		check(inside(ui.fullscreen) and inside(ui.reduce_flashes) and inside(close), "Settings clip at %s" % [size])
		var slider_rows: Array[Node] = ui.audio_column.get_children()
		for row in slider_rows:
			if row is Control:
				check(inside(row), "Audio slider panel clips at %s" % [size])
		ui._close_settings()
	run._start_wave()
	ui._process(1.0)
	check(ui.hint_label.text.begins_with("WASD"), "No contextual movement prompt")
	run.player.position.x += 55.0
	ui._process(1.0)
	check(not ui.hint_panel.visible, "Movement prompt did not dismiss")
	run.encounter = "forest"
	run.waves.remaining = 3
	ui._process(1.0)
	check(ui.xp_bar.value == 1 and ui.xp_bar.max_value == 4, "XP not tied to kills")
	check(ui.hint_label.text.contains("атакует само"), "No contextual combat prompt")
	ui._on_first_swing(Vector2.RIGHT)
	ui._process(1.0)
	check(not ui.hint_panel.visible, "Combat hint did not dismiss")
	ui.notify_loot()
	ui._process(1.0)
	check(ui.hint_label.text.begins_with("I"), "No item-to-bag onboarding")
	run.act.chapel = true
	run.act.watch = true
	run.bell_cooldown = 5.7
	ui._process(1.0)
	run._refresh_act_hud()
	check(is_equal_approx(run.spell_dial.remaining[1],5.7), "Missing visual cooldown")
	run.inventory.set_open(true)
	ui._process(1.0)
	await flush()
	check(not ui.settings_button.visible, "Settings button above inventory modal")
	check(inside(run.inventory._cells[19]), "Inventory beyond viewport")
	run.inventory.set_open(false)
	ui._open_settings()
	check(run.world.process_mode == Node.PROCESS_MODE_DISABLED and not run.is_processing(), "Settings do not pause gameplay")
	ui._close_settings()
	check(run.world.process_mode == Node.PROCESS_MODE_INHERIT and run.is_processing(), "Gameplay remains paused")
	run.player.set_meta("last_damage_source", "тяжёлый удар рыцаря")
	run.act.checkpoint = "chapel"
	run.state = run.State.DEFEAT
	run._show_menu("ЗАБЕГ ЗАВЕРШЁН", "Поражение", "Исход")
	run._add_button("Попробовать снова", run._restart)
	ui._process(1.0)
	check((run.menu.get_child(3).text as String).contains("тяжёлый удар рыцаря"), "Death hides damage source")
	check(run.menu.get_child(4).text == "Вернуться к костру", "Wrong checkpoint action")
	run.act.watch = false
	run._finish_act()
	ui._process(1.0)
	check(not (run.menu.get_child(3).text as String).contains("сторожка"), "Unvisited outpost revealed")
	await flush()
	check(inside(run.menu), "Victory overlay exceeds viewport")
	print("ACT023 UI ", "PASS" if failed == 0 else "FAIL (%d)" % failed)
	quit(0 if failed == 0 else 1)
