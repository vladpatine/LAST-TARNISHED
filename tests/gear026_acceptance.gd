extends SceneTree

const ITEMS := preload("res://scripts/progression/act_items.gd")
const ART := preload("res://scripts/ui/loot_art.gd")
const LEDGER := preload("res://scripts/progression/act_ledger.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_go")

func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error("FAIL gear026: "+msg)

func _go() -> void:
	var run: Node = load("res://scenes/run/Run.tscn").instantiate()
	root.add_child(run)
	run.act.path = "user://gear026_qa_%d.json" % Time.get_ticks_usec()
	run._start_wave()
	run.set_process(false)
	var inv: Control = run.inventory
	var fig: Node2D = run.player.get_node("Marker")
	var loot: Node = run.loot
	var keys := {}
	var count := 0
	for kind: String in ITEMS.KINDS:
		for r in range(5):
			for i in range(5):
				var id := "%s_%d_%d" % [kind,r,i]
				var item := ITEMS.materialize(id)
				var icon := ART.texture(id)
				var key := str(icon.region.position)
				check(not item.is_empty() and icon != null and not keys.has(key),"distinct atlas selection "+id)
				keys[key] = true
				count += 1
	check(count == 100,"all approved items addressable")
	var start_look: int = fig._weapon_kind
	var first: int = inv.put_catalogue("mace_2_3")
	check(first >= 0 and fig._weapon_kind == start_look, "pickup doesn't equip")
	check(inv.equip_slot(first),"mace equips")
	var mace: int = fig._weapon_kind
	check(mace != start_look and mace == 1 and run.attack.mace and fig._weapon.visible,"mace changes actual hand sprite")
	fig.update_motion(Vector2(2.1,0),0.016)
	check(fig._weapon.visible and fig._weapon_kind == mace,"mace present in walk")
	fig.show_strike(Vector2.RIGHT,3,66)
	fig.update_motion(Vector2.ZERO,0.12)
	check(fig._weapon.visible and fig._weapon_kind == mace,"mace present in attack; no embedded sword")
	var armor: int = inv.put_catalogue("armor_2_2")
	var cloak: int = inv.put_catalogue("cloak_1_1")
	check(inv.equip_slot(armor) and inv.equip_slot(cloak),"armor and cloak equip into independent slots")
	check(fig._cloak.visible and fig._armor.visible and fig._cloak.texture == ART.texture("cloak_1_1") and fig._armor.texture == ART.texture("armor_2_2"),"armor and cloak have actual approved sprites on hero")
	check(run.player.equipped_guard==2 and is_equal_approx(run.player.equipped_stride,12),"armor and cloak give effects")
	run.player.take_damage(9)
	check(run.player.health==93,"armor mitigation applied to incoming damage")
	var home := Vector2(500,100)
	run.player.global_position = home
	await physics_frame
	var chance_zero: String = loot._drop_bonus("chaos_point",home)
	var durable: String = loot._drop_bonus("armor_3_0",home + Vector2(600,0))
	await physics_frame
	check(not chance_zero.is_empty() and loot.nearest_drop()==chance_zero,"rare drop appears and is targetable")
	var before: int = inv.slots.filter(func(e: Dictionary) -> bool: return not e.is_empty()).size()
	check(loot.try_pickup() and inv.chaos_points==1,"chaos awards exactly one point")
	check(inv.slots.filter(func(e: Dictionary) -> bool: return not e.is_empty()).size()==before and not loot._outstanding(chance_zero),"chaos uses no bag space and cannot be retaken")
	loot.snapshot()
	check(run.act.save_at("start")==OK,"save accepts new gear and dynamic drops")
	var copy := LEDGER.new()
	copy.path = run.act.path
	check(copy.load_slot() and copy.equipped == "mace_2_3" and copy.cloak=="cloak_1_1" and copy.armor=="armor_2_2","all worn items persisted")
	check(copy.chaos_points==1 and copy.bonus_drops[chance_zero].taken and not copy.bonus_drops[durable].taken,"earned and pending drops persisted")
	check(inv.unequip_gear("armor") and not fig._armor.visible and run.player.equipped_guard==0,"armor removal resets appearance and effect")
	run.queue_free()
	await process_frame
	await process_frame
	if errors == 0:
		print("PASS GEAR026: 100 distinct source icons, same live weapon idle/walk/swing, equipped armor/cloak, bonus pickup, save/reload")
	quit(errors)