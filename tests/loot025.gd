extends SceneTree

var failures := 0
func _initialize() -> void:
	call_deferred("_go")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: "+message)

func _go() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://loot025_test_%d.json" % Time.get_ticks_usec()
	run._start_wave()
	var loot = run.loot
	var inventory = run.inventory
	check(loot.ITEMS.category("wax_seal")=="КОШЕЛЬ" and loot.ITEMS.category("silver_relic")=="РЕЛИКВАРИЙ","category words")
	check(loot.ITEMS.materialize("heavy_iron").tempo>1.5 and loot.ITEMS.materialize("woodcutter").tempo<0.8,"meaningful fast/heavy tradeoff")
	check(not loot.arm_relic(&"bell"),"starting sword has no artifact effect")
	var bell_idx: int = inventory.put_catalogue("bell_metal")
	var grave_idx: int = inventory.put_catalogue("grave_trophy")
	check(inventory.equip_slot(bell_idx),"equip named Bell weapon")
	check(loot.ITEMS.info("bell_metal","bell_metal",run.attack).contains("неблокированный"),"comparison names exact effect")
	check(not loot.arm_relic(&"dash"),"wrong skill does not work")
	check(loot.arm_relic(&"bell") and loot.relic_ready(),"Bell validates Q and arms")
	check(loot.consume_relic_bonus()==2 and loot.consume_relic_bonus()==0,"once only")
	check(loot.arm_relic(&"bell"),"rearm")
	loot._elapsed += 4.2
	check(loot.consume_relic_bonus()==0,"short timed expiration")
	check(loot.arm_relic(&"bell") and inventory.equip_slot(grave_idx) and not loot.relic_ready(),"equip other weapon disarms")
	check(not loot.arm_relic(&"bell") and loot.arm_relic(&"dash") and loot.consume_relic_bonus()==2,"Grave relic rewards dash only")
	var risk_point: Vector2 = run.loot.at.risk
	for drop_id in ["cellar","crypt","elite"]:
		loot.at[drop_id] = risk_point
		loot.activate(drop_id)
		check(run.act.drops_seen.has(drop_id),"optional stash "+drop_id)
	check(loot.DROPS.crypt=="bell_metal" and loot.DROPS.elite=="heavy_iron","bonus-bearing optional loot IDs")
	loot.snapshot()
	check(run.act.save_at("start")==OK,"gear save")
	var replay: RefCounted = preload("res://scripts/progression/act_ledger.gd").new()
	replay.path = run.act.path
	check(replay.load_slot() and replay.equipped=="grave_trophy","equipped name persists via item identity")
	run.queue_free()
	await process_frame
	await process_frame
	if failures == 0:
		print("PASS loot 0.25: category, fast/heavy choice, tooltips, Q/E relic dispatch and one-shot expiry, optional drops, equipped save")
	quit(failures)
