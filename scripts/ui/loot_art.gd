extends RefCounted
const ITEMS := preload("res://scripts/progression/act_items.gd")
const EQUIPMENT := preload("res://assets/art/gear026/equipment_atlas.png")
const ART := {
	"silver_relic": preload("res://assets/art/loot/silver_relic.svg"),
	"wax_seal": preload("res://assets/art/loot/wax_seal.svg"),
	"chaos_point": preload("res://assets/art/gear026/chaos.svg"),
}
static var _icons := {}

static func texture(id: String) -> Texture2D:
	if ART.has(id):
		return ART[id]
	if _icons.has(id):
		return _icons[id]
	var v := ITEMS.variant_indices(id)
	if v.x < 0:
		return null
	var tile := AtlasTexture.new()
	tile.atlas = EQUIPMENT
	tile.region = Rect2((v.x*5+v.z)*64,v.y*64,64,64)
	tile.filter_clip = true
	_icons[id] = tile
	return tile

static func ground_texture(id: String) -> Texture2D:
	return texture(id)

static func weapon_axis(id: String) -> Vector2:
	var v := ITEMS.variant_indices(id)
	return Vector2(0.37,-0.93) if v.x == 1 or v.z == 2 else Vector2(-0.37,0.93)

static func grip_offset(id: String) -> Vector2:
	var v := ITEMS.variant_indices(id)
	return -weapon_axis(id)*(15.5 if v.x == 1 else 12.4)