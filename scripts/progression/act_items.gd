extends RefCounted
## One authoritative catalogue for imported gear, saves, floor loot and combat.
const CATALOGUE := {
	"greatsword": ["Меч наёмника", 0, 0, 0, 1.0, 0],
	"woodcutter": ["Клинок лесоруба", 0, 0, -10, 0.76, 5],
	"trail_blade": ["Лесной тесак", 0, 0, 12, 1.02, 7],
	"warden_pike": ["Клинок дозора", 1, 1, 34, 1.45, 16],
	"heavy_iron": ["Тяжёлая булава", 1, 2, 19, 1.62, 14],
	"watch_blade": ["Нож сторожки", 1, 0, -19, 0.64, 22],
	"bell_metal": ["Звон утопленной бронзы", 3, 1, 13, 1.27, 24],
	"grave_trophy": ["Клятва праха", 4, 1, 19, 1.27, 70],
	"wax_seal": ["Восковая печать", 0, 0, 0, 1.0, 9],
	"silver_relic": ["Серебряный оклад", 1, 0, 0, 1.0, 19],
}
const LEGACY_ART := {
	"greatsword":"sword_0_2", "woodcutter":"sword_0_0", "trail_blade":"sword_0_1",
	"warden_pike":"sword_1_2", "heavy_iron":"mace_1_3", "watch_blade":"sword_1_4",
	"bell_metal":"sword_3_3", "grave_trophy":"sword_4_4"
}
const KINDS := ["sword", "mace", "cloak", "armor"]
const NOUNS := [
	["Длинный меч", "Палаш", "Двуручник", "Боевой клинок", "Тесак"],
	["Палица", "Шипастая булава", "Пернач", "Молот", "Моргенштерн"],
	["Дорожный плащ", "Плащ дозора", "Мантия", "Плащ путника", "Меховой плащ"],
	["Панцирь", "Кольчуга", "Доспех", "Нагрудник", "Броня рыцаря"]
]
const EPITHETS := ["", " чащи", " могил", " безмолвия", " последней клятвы"]
const VALUABLES := ["wax_seal", "silver_relic"]
const SHOP := {"heavy_iron": 15, "bell_metal": 24}
const TIERS := ["Обычный", "Необычный", "Редкий", "Эпический", "Легендарный"]
const RELICS := {"bell_metal":"Звон [Q]: следующий неблокированный удар за 4 с нанесёт +2 урона.", "grave_trophy":"Рассекающий шаг [E]: следующий неблокированный удар за 4 с нанесёт +2 урона."}
const MARKS := ["▰", "◆", "◆", "✦", "✹"]
const COLORS := [Color("#c9c6bc"), Color("#a9c88d"), Color("#97bbdf"), Color("#c7a4e2"), Color("#efbd75")]
const CHAOS := "chaos_point"
const HEALING := "ember_potion"
const POTION_HP := 35

static func art_key(id: String) -> String:
	return str(LEGACY_ART.get(id,id))

static func variant_indices(id: String) -> Vector3i:
	var parts := art_key(id).split("_")
	if parts.size() != 3 or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return Vector3i(-1,-1,-1)
	var kind := KINDS.find(parts[0])
	var rank := int(parts[1])
	var idx := int(parts[2])
	if kind < 0 or rank < 0 or rank > 4 or idx < 0 or idx > 4 or parts[1] != str(rank) or parts[2] != str(idx):
		return Vector3i(-1,-1,-1)
	return Vector3i(kind,rank,idx)

static func known(id: String) -> bool:
	return CATALOGUE.has(id) or variant_indices(id).x >= 0

static func item_slot(id: String) -> String:
	var kind := variant_indices(id).x
	if kind == 0 or kind == 1:
		return "weapon"
	if kind == 2 or kind == 3:
		return KINDS[kind]
	return ""

static func is_weapon(id: String) -> bool:
	return item_slot(id) == "weapon"

static func materialize(id: String) -> Dictionary:
	if id == HEALING:
		return {"id":id,"label":"Зелье лечения","rarity":1,"weapon":false,"kind":"potion","slot":"","value":0}
	if id == CHAOS:
		return {"id":id,"label":"Очко хаоса","rarity":3,"weapon":false,"kind":"chaos","slot":"","value":0}
	var v := variant_indices(id)
	var slot := item_slot(id)
	if CATALOGUE.has(id):
		var row: Array = CATALOGUE[id]
		return {"id":id,"label":row[0],"rarity":row[1],"damage":row[2],"reach":row[3],"tempo":row[4],"value":row[5],"weapon":slot=="weapon","slot":slot,"kind":KINDS[v.x] if v.x >= 0 else "valuable"}
	if v.x < 0:
		return {}
	var powerful := v.x == 1
	var tempo: float = 1.13 if powerful else .97
	tempo += float(v.z-2)*.087
	var reach := (8 if powerful else 4) + (v.z-2)*6
	return {"id":id,"label":NOUNS[v.x][v.z]+EPITHETS[v.y],"kind":KINDS[v.x],"slot":slot,"rarity":v.y,"weapon":slot=="weapon",
		"damage": mini(3,(v.y+1)/2 + int(powerful)), "reach": reach, "tempo":tempo, "value":6+v.y*9,
		"guard":mini(3,1+v.y/2) if v.x==3 else 0, "stride":8+v.y*4 if v.x==2 else 0}

static func info(id: String, equipped: String, attack: Node2D) -> String:
	var item := materialize(id)
	var current := materialize(equipped)
	if item.is_empty():
		return ""
	var header := "%s %s  ·  %s" % [MARKS[item.rarity], item.label, TIERS[item.rarity]]
	var effect := "\n" + str(RELICS[id]) if RELICS.has(id) else ""
	if OS.has_feature("mobile"):
		effect = effect.replace(" [Q]","").replace(" [E]","")
	var style := archetype(id)
	if not style.is_empty():
		effect += "\n" + style
	if item.slot == "armor":
		return header + "\nБроня: −%d урона за попадание. Нажми, чтобы надеть." % item.guard
	if item.slot == "cloak":
		return header + "\nПлащ: +%d к дальности Рассекающего шага. Нажми, чтобы надеть." % item.stride
	if not item.weapon:
		return header + ("\nОтдельная редкая находка. Не занимает ячейку." if id == CHAOS else "\nЦенность для торговца: %d золота" % item.value)
	if not is_instance_valid(attack):
		return header + effect
	var current_damage: int = int(current.get("damage", 0))
	var current_reach: float = float(current.get("reach", 0))
	var current_tempo: float = float(current.get("tempo", 1.0))
	var hit: int = attack.damage + int(item.damage) - current_damage
	var distance: int = roundi(minf(attack.EDGE_REACH_CAP,attack.attack_range + float(item.reach) - current_reach))
	var rate: float = attack.attack_interval * float(item.tempo) / current_tempo
	if id == equipped or current.is_empty():
		return header + "\nУрон %d  ·  Дальность %d  ·  Пауза %.2f с" % [hit, distance, rate] + effect
	return header + "\nУрон %d (%+d)  ·  Дальность %d (%+d)\nПауза %.2f с (%+.2f); меньше — быстрее" % [hit, hit - int(attack.damage), distance, distance - roundi(attack.reach_now()), rate, rate - float(attack.attack_interval)] + effect

static func category(id: String) -> String:
	match id:
		"wax_seal": return "КОШЕЛЬ"
		"silver_relic": return "РЕЛИКВАРИЙ"
		CHAOS: return "НАХОДКА"
		HEALING: return "ЛЕЧЕНИЕ ПРИ ПОДБОРЕ"
	if RELICS.has(id):
		return "РЕЛИКТ ДЛЯ БОЯ"
	var v := variant_indices(id)
	return ["МЕЧ", "БУЛАВА", "ПЛАЩ", "БРОНЯ"][v.x] if v.x >= 0 else "ПРЕДМЕТ"

static func archetype(id: String) -> String:
	match id:
		"woodcutter", "watch_blade": return "Быстрые, короткие выпады"
		"trail_blade", "warden_pike": return "Длинная дистанция, широкая развёртка"
		"heavy_iron": return "Весомый удар, медленное восстановление"
		_: return ""
