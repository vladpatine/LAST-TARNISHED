extends SceneTree

const LEDGER := preload("res://scripts/progression/act_ledger.gd")
const ITEMS := preload("res://scripts/progression/act_items.gd")
var failed := 0
func _initialize() -> void:
	call_deferred("test_loot")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error("FAIL " + label)

func test_loot() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	var save_path := "user://qa_act023_loot_" + str(Time.get_ticks_usec()) + ".json"
	run.act.path = save_path
	run._start_wave()
	await physics_frame
	await physics_frame
	check(ITEMS.CATALOGUE.size() == 10 and ITEMS.TIERS.size() == 3, "catalogue tiers")
	check(run.act.wave == 0 and run.encounter == "", "safe first drop before first wave")
	run.player.global_position = run.loot.at.starter
	for i in range(20):
		check(run.inventory.put_catalogue("wax_seal") >= 0, "inventory fits all 20")
	run._interact()
	check(not run.act.drops_taken.has("starter"), "full inventory leaves drop on ground")
	check(run.inventory.remove_slot(7), "remove one")
	run._interact()
	check(run.act.drops_taken.has("starter") and run.inventory.slots[7].id == "woodcutter", "manual ground pickup fills existing empty slot")
	var tempo: float = run.attack.attack_interval
	var reach: float = run.attack.attack_range
	check(run.inventory.equip_slot(7), "equip swaps in new weapon")
	check(is_equal_approx(run.attack.attack_interval, tempo*0.76) and is_equal_approx(run.attack.attack_range, reach-10), "weapon changes live stats")
	check(not run.inventory.unequip_weapon(), "cannot unequip into full backpack")
	check(run.inventory.remove_slot(19) and run.inventory.unequip_weapon(), "available slot accepts unequipped weapon")
	check(is_equal_approx(run.attack.attack_interval, tempo) and not run.attack.weapon_equipped, "unequip rolls back stat modifier")
	check(run.inventory.equip_slot(19), "re-equip same weapon")
	run._interact()
	check(run.inventory.slots[7].id == "greatsword" and run.inventory.weapon.id == "woodcutter", "repeated interact does not duplicate")
	await process_frame
	await process_frame
	var copy := LEDGER.new()
	copy.path = save_path
	check(copy.load_slot() and copy.equipped == "woodcutter" and copy.drops_taken.has("starter"), "early progress and manual pickups saved")
	
	run.act.wave = 3
	run.act.capture("chapel")
	run.player.global_position = run.chapel.global_position
	run.act.gold = 20
	run.act.scrap = 4
	run.loot.open_trade()
	check(run.loot.trade_open and run.world.process_mode == Node.PROCESS_MODE_DISABLED, "trade pauses world")
	run.loot._buy("heavy_iron")
	check(run.act.gold == 5 and run.act.shop_sold.has("heavy_iron"), "guaranteed purchasable gear before boss")
	run.loot._buy("heavy_iron")
	check(run.act.gold == 5, "merchant cannot double-sell limited equipment")
	run.inventory.remove_slot(8)
	check(run.inventory.put_catalogue("silver_relic") == 8, "rare object in inventory")
	run.loot._sell_valuable(8)
	check(run.act.gold == 5 and run.inventory.slots[8].id == "silver_relic", "rare sale needs explicit second click")
	run.loot._sell_valuable(8)
	check(run.act.gold == 24 and run.inventory.slots[8].is_empty(), "rare sale after confirmation")
	run.loot._trade_scrap()
	check(run.act.gold == 36 and run.act.scrap == 0, "material sale credited correctly")
	run.loot.close_trade()
	check(not run.loot.trade_open and run.world.process_mode == Node.PROCESS_MODE_INHERIT, "leaving shop resumes world")
	run._defeat_boss()
	check(run.act.boss_defeated and run.act.drops_seen.has("boss"), "guaranteed named boss reward")
	run.player.global_position = run.loot.at.boss
	run._interact()
	check(run.act.drops_taken.has("boss"), "named reward obtainable")
	await process_frame
	await process_frame
	check(copy.load_slot() and copy.boss_defeated and copy.drops_taken.has("boss") and copy.shop_sold.has("heavy_iron"), "named reward, defeated boss and store stock persist")
	run.queue_free()
	await process_frame
	var replay: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(replay)
	replay.act.path = save_path
	replay._resume_act()
	check(replay.boss_won and replay.gate_mark.visible and replay.act.drops_taken.has("boss"), "reopened save does not respawn boss or reward")
	check(is_equal_approx(replay.attack.attack_interval, tempo*0.76), "loaded weapon stats applied exactly once")
	var bad := LEDGER.new()
	bad.path = save_path + ".future"
	var file := FileAccess.open(bad.path, FileAccess.WRITE)
	file.store_string('{"version":99}')
	file.close()
	check(not bad.load_slot() and bad.save_at("start") == ERR_INVALID_DATA, "unknown save schema protected from overwrite")
	file = FileAccess.open(bad.path, FileAccess.READ)
	check(file.get_as_text() == '{"version":99}', "unknown save bytes retained")
	file.close()
	for path in [save_path, save_path + ".bak", bad.path]:
		DirAccess.remove_absolute(path)
	replay.queue_free()
	await process_frame
	if failed == 0:
		print("PASS 0.23 LOOT: rarity, 20 slots, pickup/equip/swap/full, trade, no duplicate, reloaded gear and boss, isolated schema")
	quit(failed)

