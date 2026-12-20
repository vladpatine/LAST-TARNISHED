extends Node2D
## Dark unexplored land and lighter remembered land, composited over actors.
const ORIGIN := Vector2(-768,-1024)
const DIMS := Vector2i(368,64)
const PIXEL := 32.0
var hero: Node2D
var surface: Image
var memory: ImageTexture
var veil := ShaderMaterial.new()
var simple := preload("res://scripts/mobile0311.gd").enabled()
var falloff: GradientTexture2D
var stamped := Vector2.INF

func _ready() -> void:
	z_index = 96
	if simple:
		# One static RGBA texture, no repeated ImageTexture uploads or custom fragment program.
		falloff = GradientTexture2D.new()
		falloff.width = 512
		falloff.height = 512
		falloff.fill = GradientTexture2D.FILL_RADIAL
		falloff.fill_from = Vector2(0.5,0.5)
		falloff.fill_to = Vector2(1.0,0.5)
		falloff.gradient = Gradient.new()
		falloff.gradient.offsets = PackedFloat32Array([0.0,0.157,0.21,0.284,1.0])
		falloff.gradient.colors = PackedColorArray([Color("#10171500"),Color("#10171500"),Color("#10171555"),Color("#101715ef"),Color("#101715fa")])
		position = hero.global_position
		return
	surface = Image.create_empty(DIMS.x,DIMS.y,false,Image.FORMAT_R8)
	memory = ImageTexture.create_from_image(surface)
	veil.shader = preload("res://shaders/fog026.gdshader")
	veil.set_shader_parameter("visited",memory)
	veil.set_shader_parameter("map_origin",ORIGIN)
	veil.set_shader_parameter("map_size",Vector2(DIMS)*PIXEL)
	material = veil
	_process(0.0)

func _process(_dt: float) -> void:
	if not is_instance_valid(hero):
		return
	var at := hero.global_position
	if simple:
		position = at
		return
	veil.set_shader_parameter("player_at",at)
	if stamped.distance_squared_to(at) < 29.0*29.0:
		return
	stamped = at
	var cell := Vector2i(((at-ORIGIN)/PIXEL).floor())
	for dy in range(-6,7):
		for dx in range(-7,8):
			var pt := cell+Vector2i(dx,dy)
			if pt.x<0 or pt.y<0 or pt.x>=DIMS.x or pt.y>=DIMS.y:
				continue
			var distance := (Vector2(dx,dy)*Vector2(1.0,1.08)).length()
			var amount := 1.0-smoothstep(4.5,6.9,distance)
			if amount>surface.get_pixelv(pt).r:
				surface.set_pixelv(pt,Color(amount,0,0))
	memory.update(surface)

func _draw() -> void:
	if simple:
		draw_texture_rect(falloff,Rect2(-1280,-1185,2560,2370),false)
		return
	draw_rect(Rect2(ORIGIN,Vector2(DIMS)*PIXEL),Color.WHITE)
