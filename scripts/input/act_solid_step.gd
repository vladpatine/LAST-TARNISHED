extends RefCounted
## Clearance from layer-2 static footprints, separate from actor spacing.
const MASK := 2
var _disk := CircleShape2D.new()
var _cast := PhysicsShapeQueryParameters2D.new()

func _init(radius := 8.0) -> void:
	_disk.radius = radius
	_cast.shape = _disk
	_cast.collision_mask = MASK
	_cast.collide_with_bodies = true
	_cast.collide_with_areas = false
	_cast.margin = 0.13

func move(space: PhysicsDirectSpaceState2D, at: Vector2, motion: Vector2) -> Vector2:
	if motion.length_squared() < 0.0001:
		return Vector2.ZERO
	_cast.transform = Transform2D(0.0, at)
	_cast.motion = motion
	var limits := space.cast_motion(_cast)
	return Vector2.ZERO if limits.is_empty() else motion * maxf(0.0,limits[0])

func open(space: PhysicsDirectSpaceState2D, at: Vector2) -> bool:
	_cast.transform = Transform2D(0.0, at)
	_cast.motion = Vector2.ZERO
	return space.intersect_shape(_cast,1).is_empty()

func nearest_spawn(space: PhysicsDirectSpaceState2D, at: Vector2) -> Vector2:
	if open(space, at):
		return at
	for step in [22.0,40.0,64.0,92.0,132.0]:
		for direction in [Vector2.UP,Vector2.DOWN,Vector2(0.7,-0.7),Vector2(-0.7,-0.7),Vector2(0.7,0.7),Vector2(-0.7,0.7),Vector2.RIGHT,Vector2.LEFT]:
			var next: Vector2 = at + direction * step
			if open(space, next):
				return next
	return at
