extends RefCounted

const ITEMS := preload("res://scripts/progression/act_items.gd")
const CAMP_SECONDS := 90.0
const CAMPS := ["chapel", "watch"]
const CHECKPOINTS := ["start", "chapel", "watch", "approach", "exit"]
const UPGRADES := ["damage", "range", "recovery"]
const DROP_IDS := ["starter", "risk", "supplies", "chapel", "watch", "boss", "ford", "cellar", "crypt", "elite", "starter_armor", "ford_cloak"]
var path := "user://last_tarnished_act1_playtest_031.json"
var checkpoint := ""
var chapel := false
var watch := false
var wave := 0
var upgrades: Array[String] = []
var scrap := 0
var gold := 0
var territory := 0
var claimed: Dictionary = {}
var cooldowns := {"chapel": 0.0, "watch": 0.0}
var items: Array[String] = []
var equipped := "greatsword"
var armor := ""
var cloak := ""
var chaos_points := 0
var bonus_drops := {}
var drops_seen: Dictionary = {}
var drops_taken: Dictionary = {}
var shop_sold: Dictionary = {}
var boss_defeated := false
var atlas: Dictionary = {}

func held(id: String) -> bool:
	return (id == "chapel" and chapel) or (id == "watch" and watch)

func capture(id: String) -> bool:
	if id not in CAMPS or held(id):
		return false
	if id == "chapel":
		chapel = true
	else:
		watch = true
	territory += 1
	return true

func take_loot(id: String, amount: int) -> bool:
	if id.is_empty() or id.length() > 64 or claimed.has(id) or amount < 1 or amount > 100 or claimed.size() >= 128:
		return false
	claimed[id] = true
	scrap += amount
	return true

func sell() -> int:
	var earned := scrap * 3
	gold += earned
	scrap = 0
	return earned

func rest(id: String) -> bool:
	if not held(id) or float(cooldowns[id]) > 0.0:
		return false
	cooldowns[id] = CAMP_SECONDS
	return true

func tick(delta: float) -> void:
	for id in CAMPS:
		cooldowns[id] = maxf(0.0, float(cooldowns[id]) - maxf(0.0, delta))

func save_at(id: String) -> Error:
	if id not in CHECKPOINTS or (id in CAMPS and not held(id)) or (id == "approach" and not claimed.has("ash")) or (id == "exit" and not boss_defeated):
		return ERR_INVALID_PARAMETER
	var data := {"version": 2, "checkpoint": id, "chapel": chapel, "watch": watch, "wave": wave, "upgrades": upgrades, "scrap": scrap, "gold": gold, "claimed": claimed, "cooldowns": cooldowns, "items": items, "equipped": equipped, "armor":armor, "cloak":cloak, "chaos_points":chaos_points, "bonus_drops":bonus_drops, "drops_seen": drops_seen, "drops_taken": drops_taken, "shop_sold": shop_sold, "boss_defeated": boss_defeated, "atlas": atlas}
	if not _valid(data):
		return ERR_INVALID_DATA
	if FileAccess.file_exists(path) and not _accept_write(path):
		# A corrupt current file can be recovered from our validated backup.
		# Never overwrite a newer/unknown schema or an unrecoverable file.
		var previous: Variant = _read_data(path)
		if previous is Dictionary and previous.get("version") != 2:
			return ERR_INVALID_DATA
		if not _accept_write(path + ".bak"):
			return ERR_INVALID_DATA
	var temp := path + ".tmp"
	var backup := path + ".bak"
	var out := FileAccess.open(temp, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	out.store_string(JSON.stringify(data))
	out.flush()
	var err := out.get_error()
	out.close()
	if err != OK:
		return err
	if FileAccess.file_exists(path):
		if _accept_write(path):
			if FileAccess.file_exists(backup):
				if not _accept_write(backup):
					return ERR_INVALID_DATA
				err = DirAccess.remove_absolute(backup)
				if err != OK:
					return err
			err = DirAccess.rename_absolute(path, backup)
		else:
			err = DirAccess.remove_absolute(path)
		if err != OK:
			return err
	err = DirAccess.rename_absolute(temp, path)
	if err == OK:
		checkpoint = id
	return err

func _read_data(candidate: String) -> Variant:
	var input := FileAccess.open(candidate, FileAccess.READ)
	if input == null or input.get_length() > 32768:
		return null
	return JSON.parse_string(input.get_as_text())

func _accept_write(candidate: String) -> bool:
	var data: Variant = _read_data(candidate)
	return data is Dictionary and _valid(data)

func load_slot() -> bool:
	var primary: Variant = _read_data(path)
	if primary is Dictionary and primary.get("version") != 2:
		return false
	for value: Variant in [primary, _read_data(path + ".bak")]:
		if not (value is Dictionary) or not _valid(value):
			continue
		checkpoint = value.checkpoint
		chapel = value.chapel
		watch = value.watch
		wave = int(value.wave)
		upgrades.assign(value.upgrades)
		scrap = int(value.scrap)
		gold = int(value.gold)
		claimed = value.claimed
		cooldowns = value.cooldowns
		territory = int(chapel) + int(watch)
		items.assign(value.items)
		equipped = value.equipped
		armor = value.get("armor","")
		cloak = value.get("cloak","")
		chaos_points = int(value.get("chaos_points",0))
		bonus_drops = value.get("bonus_drops",{})
		drops_seen = value.drops_seen
		drops_taken = value.drops_taken
		shop_sold = value.shop_sold
		boss_defeated = value.boss_defeated
		atlas = value.get("atlas", {})
		return true
	return false

func _integer(value: Variant, lo: int, hi: int) -> bool:
	return (value is float or value is int) and float(value) >= lo and float(value) <= hi and floorf(float(value)) == float(value)

func _valid(d: Dictionary) -> bool:
	if d.get("version") != 2 or not (d.get("chapel") is bool and d.get("watch") is bool and d.get("boss_defeated") is bool):
		return false
	var point: Variant = d.get("checkpoint")
	if point not in CHECKPOINTS or (point in CAMPS and not d.get(point, false)):
		return false
	if not _integer(d.get("wave"), 0, 3) or not _integer(d.get("scrap"), 0, 12800) or not _integer(d.get("gold"), 0, 38400):
		return false
	if not (d.get("upgrades") is Array and d.get("claimed") is Dictionary and d.get("cooldowns") is Dictionary):
		return false
	if d.upgrades.size() > 2 or d.claimed.size() > 128:
		return false
	for choice in d.upgrades:
		if choice not in UPGRADES:
			return false
	for id in d.claimed:
		if not (id is String) or id.is_empty() or id.length() > 64 or d.claimed[id] != true:
			return false
	if (point == "approach" and not d.claimed.has("ash")) or (point == "exit" and not d.boss_defeated):
		return false
	var stored_atlas: Variant = d.get("atlas", {})
	if not stored_atlas is Dictionary or JSON.stringify(stored_atlas).length() > 18000:
		return false
	for id in CAMPS:
		var time: Variant = d.cooldowns.get(id)
		if not (time is float or time is int) or not is_finite(float(time)) or float(time) < 0.0 or float(time) > CAMP_SECONDS:
			return false
	if not (d.get("items") is Array and d.get("equipped") is String) or d.items.size() > 20:
		return false
	if d.equipped != "" and not ITEMS.is_weapon(d.equipped):
		return false
	for kind: String in ["armor","cloak"]:
		var gear: Variant = d.get(kind,"")
		if not gear is String or (gear != "" and ITEMS.item_slot(gear) != kind):
			return false
	if not _integer(d.get("chaos_points",0),0,9999):
		return false
	var extra: Variant = d.get("bonus_drops",{})
	if not extra is Dictionary or extra.size() > 72:
		return false
	for token: Variant in extra:
		var drop: Variant = extra[token]
		if not token is String or token.length() > 26 or not token.begins_with("bonus_") or not drop is Dictionary:
			return false
		var gear_id: Variant = drop.get("id")
		var drop_point: Variant = drop.get("at")
		if not gear_id is String or (gear_id not in [ITEMS.CHAOS, ITEMS.HEALING] and ITEMS.item_slot(gear_id) == "") or not drop.get("taken") is bool:
			return false
		if not drop_point is Array or drop_point.size() != 2:
			return false
		for coordinate: Variant in drop_point:
			if not (coordinate is float or coordinate is int) or not is_finite(float(coordinate)) or absf(float(coordinate)) > 20000.0:
				return false
	for id in d.items:
		if not (id is String and ITEMS.known(id)):
			return false
	if not (d.get("drops_seen") is Dictionary and d.get("drops_taken") is Dictionary and d.get("shop_sold") is Dictionary):
		return false
	for id in d.drops_seen:
		if id not in DROP_IDS or d.drops_seen[id] != true:
			return false
	for id in d.drops_taken:
		if not d.drops_seen.has(id) or d.drops_taken[id] != true:
			return false
	for id in d.shop_sold:
		if not ITEMS.SHOP.has(id) or d.shop_sold[id] != true:
			return false
	return true