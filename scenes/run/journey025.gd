extends RefCounted
## World geometry is independent of art and is exercised by the route acceptance test.
const SITES := {&"start":0.0,&"junction":1350.0,&"chapel":3550.0,&"watch":4880.0,&"ash":5650.0,&"den":1780.0,&"boar_ember":1320.0,&"chain":6075.0,&"pyre":6265.0,&"ridge":7465.0,&"approach":9120.0,&"boss":9530.0}
const DIVIDES := [725.0, 2760.0, 4310.0, 8790.0]
const BEATS := [1050.0, 2220.0, 2940.0]
const GATE_X := 9295.0
const EXIT_X := 9900.0
const ZONES := ["camp","black_thicket","flooded_chapel","ash_road","grave_court"]
const ZONE_TITLES := ["Лесная кромка","Чёрная чаща","Затопленное святилище","Пепельный тракт","Могильный двор"]
const TERRAIN := [
	Vector2(0,70),Vector2(420,96),Vector2(780,-12),Vector2(1070,-178),Vector2(1430,-205),
	Vector2(1820,-100),Vector2(2200,90),Vector2(2540,191),Vector2(2840,157),Vector2(3140,23),
	Vector2(3550,75),Vector2(3830,91),Vector2(4260,-110),Vector2(4650,-157),Vector2(4880,-132),
	Vector2(5270,30),Vector2(5700,174),Vector2(6070,102),Vector2(6520,-185),Vector2(6750,-255),
	Vector2(7130,-139),Vector2(7465,-198),Vector2(7750,80),Vector2(8070,284),Vector2(8310,228),
	Vector2(8550,38),Vector2(8720,-185),Vector2(9000,-147),
	Vector2(9295,-48),Vector2(9530,-48),Vector2(9980,-48)]
static func zone(x: float) -> int:
	var which := 0
	for line: float in DIVIDES:
		if x > line:
			which += 1
	return which

static func trail(x: float) -> float:
	if x < 0.0:
		return 70.0
	for i in range(TERRAIN.size()-1):
		var a: Vector2 = TERRAIN[i]
		var b: Vector2 = TERRAIN[i+1]
		if x <= b.x:
			var f := smoothstep(a.x,b.x,x)
			return lerpf(a.y,b.y,f) + sin(f*PI)*sin(i*2.7)*14.0
	return -48.0

static func site(id: StringName) -> Vector2:
	var x: float = SITES.get(id,0.0)
	if id == &"chapel":
		return Vector2(x,-266.0)
	if id == &"boar_ember":
		return Vector2(x,272.0)
	if id == &"den":
		return Vector2(x,351.0)
	if id == &"chain":
		return Vector2(x,-373.0)
	if id == &"pyre":
		return Vector2(x,356.0)
	return Vector2(x,trail(x) + (450.0 if id == &"watch" else 0.0))

static func chapel_entry() -> Vector2:
	return site(&"chapel")+Vector2(-10,107)

static func barrow_approaches() -> Array[PackedVector2Array]:
	var fork := Vector2(8840.0,trail(8840.0))
	var gate := Vector2(GATE_X,trail(GATE_X))
	return [
		PackedVector2Array([fork,Vector2(8920,-184),Vector2(9005,-207),Vector2(9014,-150),Vector2(9086,-138),Vector2(9130,-91),Vector2(9170,-64),Vector2(9228,-64),gate]),
		PackedVector2Array([fork,Vector2(8920,-64),Vector2(9005,94),Vector2(9092,88),Vector2(9148,20),Vector2(9175,-34),Vector2(9235,-40),gate])
	]

static func side_paths() -> Array[PackedVector2Array]:
	var roads: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(1485,-202),Vector2(1515,54),Vector2(1660,234),site(&"den")]),
		PackedVector2Array([Vector2(1515,54),Vector2(1490,140),Vector2(1405,208),Vector2(1320,272)]),
		PackedVector2Array([Vector2(1515,54),Vector2(1450,185),site(&"boar_ember")]),
		PackedVector2Array([Vector2(3210,trail(3210)),Vector2(3295,-38),Vector2(3370,-109),Vector2(3450,-127),chapel_entry()]),
		PackedVector2Array([chapel_entry(),Vector2(3610,-104),Vector2(3690,-86),Vector2(3740,-62),Vector2(3810,trail(3810))]),
		PackedVector2Array([Vector2(3060,trail(3060)),Vector2(3038,-47),Vector2(3075,-89),Vector2(3130,-99)]),
		PackedVector2Array([Vector2(5990,trail(5990)),Vector2(5926,218),Vector2(5935,326),Vector2(6030,365)]),
		PackedVector2Array([Vector2(5880,trail(5880)),Vector2(5895,-42),Vector2(5960,-229),site(&"chain"),Vector2(6240,-130),Vector2(6265,95),site(&"pyre"),Vector2(6250,181),Vector2(6130,trail(6130))]),
		PackedVector2Array([Vector2(6870,trail(6870)),Vector2(7105,80),Vector2(7350,230),Vector2(7565,268),Vector2(7800,226),Vector2(8070,284)])]
	roads.append_array(barrow_approaches())
	return roads

static func routes() -> Array[PackedVector2Array]:
	return [
		PackedVector2Array([Vector2(1700,trail(1700)),Vector2(1935,-242),Vector2(2290,-234),Vector2(2550,-109),Vector2(2820,-66),Vector2(3100,-36),Vector2(3310,trail(3310))]),
		PackedVector2Array([Vector2(4180,trail(4180)),Vector2(4370,98),Vector2(4565,215),Vector2(4670,423),Vector2(4820,452),site(&"watch")+Vector2(34,48),Vector2(5055,449),Vector2(5125,405),Vector2(5170,286),Vector2(5470,trail(5470))]),
		PackedVector2Array([Vector2(3030,trail(3030)),Vector2(3180,239),Vector2(3380,365),Vector2(3570,397),Vector2(3730,211),Vector2(3860,trail(3860))])
	]
