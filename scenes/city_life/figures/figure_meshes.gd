class_name FigureMeshes
extends RefCounted
## Builds the body parts of figures. Equal parts share one mesh.

const SKINS: Array[Color] = [
	Color(0.96, 0.78, 0.64), Color(0.82, 0.58, 0.42), Color(0.5, 0.33, 0.22),
]
const TOPS: Array[Color] = [
	Color(0.95, 0.3, 0.3), Color(0.2, 0.65, 0.95), Color(0.98, 0.8, 0.2),
	Color(0.35, 0.8, 0.4), Color(0.75, 0.4, 0.9), Color(0.95, 0.95, 0.95),
]
const BOTTOMS: Array[Color] = [
	Color(0.2, 0.28, 0.55), Color(0.25, 0.25, 0.28), Color(0.55, 0.42, 0.28), Color(0.6, 0.2, 0.35),
]
const HAIRS: Array[Color] = [
	Color(0.15, 0.1, 0.08), Color(0.45, 0.27, 0.12), Color(0.95, 0.8, 0.4), Color(0.8, 0.3, 0.12),
]
const HIP_HEIGHT: float = 0.82

static var _cache: Dictionary[String, Mesh] = {}


## Colours the look leaves open depend only on the agent id, so every client agrees.
static func resolve(color: Color, options: Array[Color], salt: int) -> Color:
	if color.a > 0.0:
		return color
	return options[absi(hash(salt)) % options.size()]


static func person_body(skin: Color, top: Color, hair: Color, shoulders: float) -> Mesh:
	var key: String = "body%s%s%s%s" % [skin, top, hair, shoulders]
	if not _cache.has(key):
		var b := MeshBuilder.new()
		b.box(Vector3(0, 0.3, 0), Vector3(0.36 + 0.16 * shoulders - 0.1, 0.6, 0.26), top)
		b.box(Vector3(0, 0.76, 0), Vector3(0.28, 0.3, 0.28), skin)
		b.box(Vector3(0, 0.91, 0.03), Vector3(0.31, 0.1, 0.31), hair)
		b.box(Vector3(0, 0.8, 0.14), Vector3(0.31, 0.24, 0.06), hair)
		for side: float in [-0.07, 0.07]:
			b.box(Vector3(side, 0.8, -0.145), Vector3(0.06, 0.08, 0.02), Color.WHITE)
			b.box(Vector3(side, 0.79, -0.155), Vector3(0.03, 0.04, 0.02), Color.BLACK)
		b.box(Vector3(0, 0.67, -0.145), Vector3(0.12, 0.025, 0.02), Color(0.5, 0.1, 0.1))
		_cache[key] = b.build()
	return _cache[key]


static func arm(skin: Color, sleeve: Color, thickness: float) -> Mesh:
	var key: String = "arm%s%s%s" % [skin, sleeve, thickness]
	if not _cache.has(key):
		var b := MeshBuilder.new()
		var wide: float = 0.13 * thickness
		b.box(Vector3(0, -0.14, 0), Vector3(wide, 0.3, wide), sleeve)
		b.box(Vector3(0, -0.43, 0), Vector3(wide * 0.85, 0.3, wide * 0.85), skin)
		_cache[key] = b.build()
	return _cache[key]


static func leg(color: Color, shoe: Color) -> Mesh:
	var key: String = "leg%s%s" % [color, shoe]
	if not _cache.has(key):
		var b := MeshBuilder.new()
		b.box(Vector3(0, -0.37, 0), Vector3(0.17, 0.74, 0.19), color)
		b.box(Vector3(0, -0.77, -0.05), Vector3(0.17, 0.1, 0.28), shoe)
		_cache[key] = b.build()
	return _cache[key]


static func animal_body(fur: Color, detail: Color) -> Mesh:
	var key: String = "animal%s%s" % [fur, detail]
	if not _cache.has(key):
		var b := MeshBuilder.new()
		b.box(Vector3(0, 0.2, 0), Vector3(0.4, 0.36, 0.95), fur)
		b.ball(Vector3(0.12, 0.25, 0.15), Vector3(0.22, 0.3, 0.4), detail)
		b.box(Vector3(0, 0.5, -0.58), Vector3(0.3, 0.3, 0.34), fur)
		b.box(Vector3(0, 0.43, -0.82), Vector3(0.18, 0.16, 0.2), detail)
		for side: float in [-0.13, 0.13]:
			b.box(Vector3(side, 0.7, -0.5), Vector3(0.08, 0.16, 0.06), detail)
			b.box(Vector3(side * 0.7, 0.55, -0.755), Vector3(0.05, 0.06, 0.02), Color.BLACK)
		b.box(Vector3(0, 0.42, 0.58), Vector3(0.08, 0.08, 0.35), fur, Vector3(0.7, 0, 0))
		_cache[key] = b.build()
	return _cache[key]


static func animal_legs(fur: Color, mirrored: bool) -> Mesh:
	var key: String = "animal_legs%s%s" % [fur, mirrored]
	if not _cache.has(key):
		var side: float = -0.13 if mirrored else 0.13
		var b := MeshBuilder.new()
		b.box(Vector3(side, -0.22, -0.36), Vector3(0.11, 0.46, 0.11), fur)
		b.box(Vector3(-side, -0.22, 0.36), Vector3(0.11, 0.46, 0.11), fur)
		_cache[key] = b.build()
	return _cache[key]


static func bird_body(feathers: Color, beak: Color) -> Mesh:
	var key: String = "bird%s%s" % [feathers, beak]
	if not _cache.has(key):
		var b := MeshBuilder.new()
		b.ball(Vector3(0, 0.3, 0), Vector3(0.3, 0.28, 0.5), feathers)
		b.box(Vector3(0, 0.34, 0.28), Vector3(0.16, 0.05, 0.2), feathers)
		b.tube(Vector3(0, 0.5, -0.2), 0.06, 0.05, 0.3, feathers)
		b.ball(Vector3(0, 0.67, -0.23), Vector3(0.16, 0.15, 0.18), feathers)
		b.box(Vector3(0, 0.66, -0.36), Vector3(0.06, 0.05, 0.14), beak)
		for side: float in [-0.07, 0.07]:
			b.box(Vector3(side, 0.7, -0.27), Vector3(0.02, 0.03, 0.03), Color.BLACK)
			b.box(Vector3(side, 0.08, 0), Vector3(0.03, 0.18, 0.03), beak)
			b.box(Vector3(side, 0.01, -0.04), Vector3(0.07, 0.02, 0.12), beak)
		_cache[key] = b.build()
	return _cache[key]


static func wing(feathers: Color, side: float) -> Mesh:
	var key: String = "wing%s%s" % [feathers, side]
	if not _cache.has(key):
		var b := MeshBuilder.new()
		b.box(Vector3(side * 0.25, 0, 0.02), Vector3(0.5, 0.04, 0.24), feathers.darkened(0.2))
		_cache[key] = b.build()
	return _cache[key]


static func vehicle(paint: Color, roof: Color) -> Mesh:
	var key: String = "vehicle%s%s" % [paint, roof]
	if not _cache.has(key):
		var b := MeshBuilder.new()
		b.box(Vector3(0, 0.65, 0), Vector3(1.85, 0.6, 4.2), paint)
		b.box(Vector3(0, 1.2, 0.2), Vector3(1.6, 0.55, 2.2), Color(0.55, 0.8, 0.95))
		b.box(Vector3(0, 1.5, 0.2), Vector3(1.65, 0.1, 2.25), roof)
		for side: float in [-0.65, 0.65]:
			b.box(Vector3(side, 0.7, -2.11), Vector3(0.35, 0.2, 0.06), Color(1.0, 0.98, 0.8))
			b.box(Vector3(side, 0.7, 2.11), Vector3(0.35, 0.2, 0.06), Color(0.9, 0.1, 0.1))
			for z: float in [-1.35, 1.35]:
				b.tube(
					Vector3(side * 1.35, 0.35, z), 0.35, 0.35, 0.24, Color(0.1, 0.1, 0.1),
					Vector3(0, 0, PI / 2)
				)
		_cache[key] = b.build()
	return _cache[key]
