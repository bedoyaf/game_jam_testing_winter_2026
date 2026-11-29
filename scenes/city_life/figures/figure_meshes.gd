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
		var wide: float = 0.13 + 0.08 * shoulders
		b.loft([
			Vector3(-0.06, 0, 0), Vector3(-0.04, 0.13, 0.1), Vector3(0.08, 0.2, 0.17),
			Vector3(0.28, 0.17 + 0.02 * shoulders, 0.155), Vector3(0.47, wide, 0.13),
			Vector3(0.57, wide * 0.8, 0.1), Vector3(0.62, 0.07, 0.07), Vector3(0.63, 0, 0),
		], top)
		b.loft([Vector3(0.56, 0.06, 0.06), Vector3(0.68, 0.055, 0.055)], skin)
		b.ball(Vector3(0, 0.77, 0), Vector3(0.31, 0.36, 0.32), skin)
		# Hair: a cap on top and down the back of the head.
		b.loft([
			Vector3(0.84, 0.15, 0.15), Vector3(0.88, 0.16, 0.165), Vector3(0.93, 0.135, 0.14),
			Vector3(0.97, 0.07, 0.07), Vector3(0.98, 0, 0),
		], hair, Vector3(0, 0, 0.025))
		b.ball(Vector3(0, 0.8, 0.06), Vector3(0.335, 0.33, 0.26), hair)
		b.ball(Vector3(0, 0.765, -0.17), Vector3(0.06, 0.075, 0.07), skin.darkened(0.08))
		for side: float in [-0.07, 0.07]:
			b.ball(Vector3(side, 0.8, -0.142), Vector3(0.042, 0.056, 0.03), Color.BLACK)
			b.ball(Vector3(side * 2.2, 0.77, 0), Vector3(0.05, 0.09, 0.07), skin.darkened(0.08))
		b.ball(Vector3(0, 0.69, -0.137), Vector3(0.085, 0.022, 0.03), Color(0.5, 0.15, 0.15))
		_cache[key] = b.build()
	return _cache[key]


static func arm(skin: Color, sleeve: Color, thickness: float) -> Mesh:
	var key: String = "arm%s%s%s" % [skin, sleeve, thickness]
	if not _cache.has(key):
		var b := MeshBuilder.new()
		var wide: float = 0.068 * thickness
		b.loft([
			Vector3(-0.31, wide * 0.9, wide * 0.9), Vector3(-0.15, wide, wide),
			Vector3(0.0, wide, wide), Vector3(0.05, wide * 0.6, wide * 0.6), Vector3(0.07, 0, 0),
		], sleeve)
		b.loft([
			Vector3(-0.5, wide * 0.6, wide * 0.6), Vector3(-0.3, wide * 0.8, wide * 0.8),
		], skin)
		b.ball(Vector3(0, -0.53, 0), Vector3(0.11, 0.13, 0.11) * (0.5 + 0.5 * thickness), skin)
		_cache[key] = b.build()
	return _cache[key]


static func leg(color: Color, shoe: Color) -> Mesh:
	var key: String = "leg%s%s" % [color, shoe]
	if not _cache.has(key):
		var b := MeshBuilder.new()
		b.loft([
			Vector3(-0.76, 0.06, 0.06), Vector3(-0.4, 0.078, 0.085), Vector3(-0.06, 0.1, 0.115),
			Vector3(0.02, 0.07, 0.08), Vector3(0.04, 0, 0),
		], color)
		b.ball(Vector3(0, -0.765, -0.045), Vector3(0.16, 0.12, 0.27), shoe)
		_cache[key] = b.build()
	return _cache[key]


static func animal_body(fur: Color, detail: Color) -> Mesh:
	var key: String = "animal%s%s" % [fur, detail]
	if not _cache.has(key):
		var b := MeshBuilder.new()
		b.tube(Vector3(0, 0.2, 0), 0.2, 0.2, 0.6, fur, Vector3(PI / 2, 0, 0))
		for end: float in [-0.3, 0.3]:
			b.ball(Vector3(0, 0.2, end), Vector3(0.4, 0.4, 0.36), fur)
		b.tube(Vector3(0, 0.36, -0.45), 0.14, 0.11, 0.34, fur, Vector3(-0.6, 0, 0))
		b.ball(Vector3(0.12, 0.25, 0.15), Vector3(0.2, 0.26, 0.4), detail)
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
		var chrome := Color(0.86, 0.85, 0.82)
		var glass := Color(0.42, 0.56, 0.62)
		var dark := Color(0.12, 0.12, 0.13)
		# Body: a low sill, the main volume and a slightly raised bonnet and boot.
		b.box(Vector3(0, 0.42, 0), Vector3(1.74, 0.3, 4.0), paint.darkened(0.25))
		b.box(Vector3(0, 0.68, 0), Vector3(1.86, 0.46, 4.2), paint)
		b.box(Vector3(0, 0.84, -1.25), Vector3(1.6, 0.26, 1.55), paint)
		b.box(Vector3(0, 0.84, 1.55), Vector3(1.6, 0.26, 0.95), paint)
		# Cabin: sloped glass between a belt line and the roof.
		b.wedge(Vector3(0, 1.18, 0.3), Vector2(1.66, 2.35), Vector2(1.34, 1.5), 0.56, 0.1, glass)
		b.box(Vector3(0, 1.48, 0.4), Vector3(1.42, 0.14, 1.62), roof)
		for side: float in [-1.0, 1.0]:
			for end: float in [-1.0, 1.0]:
				b.box(
					Vector3(side * 0.745, 1.19, 0.35 + end * 0.97), Vector3(0.07, 0.62, 0.1), roof,
					Vector3(end * -0.62, 0, side * 0.26)
				)
			b.box(Vector3(side * 0.755, 1.19, 0.38), Vector3(0.06, 0.6, 0.08), roof, Vector3(0, 0, side * 0.26))
			# Lights, handles and mirrors.
			b.ball(Vector3(side * 0.66, 0.74, -2.08), Vector3(0.34, 0.3, 0.14), chrome)
			b.ball(Vector3(side * 0.66, 0.74, -2.12), Vector3(0.26, 0.22, 0.12), Color(1.0, 0.97, 0.78))
			b.box(Vector3(side * 0.7, 0.76, 2.09), Vector3(0.28, 0.2, 0.08), Color(0.85, 0.15, 0.12))
			b.box(Vector3(side * 0.94, 0.82, 0.5), Vector3(0.04, 0.05, 0.22), chrome)
			b.box(Vector3(side * 0.97, 1.02, -0.62), Vector3(0.14, 0.12, 0.08), paint)
			for z: float in [-1.35, 1.35]:
				b.tube(Vector3(side * 0.8, 0.36, z), 0.45, 0.45, 0.3, paint.darkened(0.45), Vector3(0, 0, PI / 2))
				b.tube(Vector3(side * 0.86, 0.34, z), 0.34, 0.34, 0.24, dark, Vector3(0, 0, PI / 2))
				b.tube(Vector3(side * 0.9, 0.34, z), 0.19, 0.19, 0.2, chrome, Vector3(0, 0, PI / 2))
		b.box(Vector3(0, 0.46, -2.12), Vector3(1.8, 0.14, 0.14), chrome)
		b.box(Vector3(0, 0.46, 2.12), Vector3(1.8, 0.14, 0.14), chrome)
		b.box(Vector3(0, 0.7, -2.1), Vector3(0.8, 0.2, 0.06), dark)
		b.box(Vector3(0, 0.62, 2.11), Vector3(0.5, 0.14, 0.04), chrome)
		_cache[key] = b.build()
	return _cache[key]
