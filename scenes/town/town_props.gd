class_name TownProps
extends RefCounted
## The meshes of everything small that is repeated around town. They stand at the origin.

const LEAF := Color(0.36, 0.56, 0.3)
const LEAF_LIGHT := Color(0.52, 0.68, 0.36)
const LEAF_AUTUMN := Color(0.88, 0.62, 0.28)
const PINE := Color(0.24, 0.42, 0.32)
const BARK := Color(0.42, 0.3, 0.2)
const IRON := Color(0.18, 0.24, 0.24)
const WOOD := Color(0.6, 0.42, 0.26)
const STONE := Color(0.7, 0.66, 0.58)
const CREAM := Color(0.97, 0.94, 0.86)
const RED := Color(0.78, 0.24, 0.2)

static var _foliage: ShaderMaterial


## Leaves that move in the wind.
static func foliage_material() -> ShaderMaterial:
	if _foliage == null:
		_foliage = ShaderMaterial.new()
		_foliage.shader = preload("res://scenes/town/foliage.gdshader")
		_foliage.set_shader_parameter(&"shade_softness", ArtStyle.SHADE_SOFTNESS)
	return _foliage


static func build(kind: StringName) -> ArrayMesh:
	var m := TownMesh.new()
	var material: Material = null
	match kind:
		&"tree_round":
			material = foliage_material()
			_tree(m, LEAF, 2.3, 1.0)
		&"tree_light":
			material = foliage_material()
			_tree(m, LEAF_LIGHT, 2.0, 1.15)
		&"tree_autumn":
			material = foliage_material()
			_tree(m, LEAF_AUTUMN, 2.1, 0.95)
		&"pine":
			material = foliage_material()
			m.lathe(Vector3.ZERO, [Vector2(0.22, -0.6), Vector2(0.16, 1.2)], BARK, 7)
			m.lathe(Vector3(0, 0.9, 0), [Vector2(0, 0), Vector2(1.5, 0.1), Vector2(0.5, 1.9), Vector2(0, 2.1)], PINE, 9, false)
			m.lathe(Vector3(0, 2.3, 0), [Vector2(0, 0), Vector2(1.2, 0.1), Vector2(0.35, 1.7), Vector2(0, 1.9)], PINE, 9, false)
			m.lathe(Vector3(0, 3.6, 0), [Vector2(0, 0), Vector2(0.85, 0.1), Vector2(0, 1.9)], PINE, 9, false)
		&"far_pine":
			m.lathe(Vector3.ZERO, [Vector2(0, 0.6), Vector2(1.5, 0.7), Vector2(0.0, 5.4)], PINE, 6, false)
		&"far_tree":
			m.ball(Vector3(0, 2.6, 0), Vector3(3.6, 3.8, 3.6), LEAF, 7)
		&"far_tree_light":
			m.ball(Vector3(0, 2.4, 0), Vector3(3.8, 3.4, 3.8), LEAF_LIGHT, 7)
		&"bush":
			material = foliage_material()
			m.ball(Vector3(0, 0.4, 0), Vector3(1.3, 1.0, 1.2), LEAF, 10)
			m.ball(Vector3(0.45, 0.3, 0.2), Vector3(0.9, 0.75, 0.9), LEAF_LIGHT, 8)
		&"hedge":
			material = foliage_material()
			m.box(Vector3(0, 0.45, 0), Vector3(2.02, 1.5, 0.8), LEAF, LEAF.darkened(0.2))
			for i: int in 3:
				m.ball(Vector3(-0.66 + i * 0.66, 1.15, 0), Vector3(0.9, 0.5, 0.95), LEAF, 6)
		&"grass":
			material = foliage_material()
			for i: int in 5:
				var turn := Basis(Vector3.UP, i * 1.3)
				m.at = Transform3D(turn, turn * Vector3(0.12, 0, 0.05))
				m.triangle(Vector3(-0.06, 0, 0), Vector3(0.06, 0, 0), Vector3(0.05, 0.34, 0.06), LEAF_LIGHT)
				m.triangle(Vector3(0.06, 0, 0), Vector3(-0.06, 0, 0), Vector3(0.05, 0.34, 0.06), LEAF_LIGHT)
		&"flowers":
			material = foliage_material()
			for i: int in 6:
				var at := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * (0.12 + 0.07 * i)
				m.box(at + Vector3(0, 0.14, 0), Vector3(0.03, 0.28, 0.03), LEAF)
				m.ball(at + Vector3(0, 0.3, 0), Vector3(0.15, 0.11, 0.15), TownHouses.FLOWERS[i % 3], 6)
		&"lamp":
			m.lathe(Vector3.ZERO, [Vector2(0.24, -0.4), Vector2(0.22, 0.25), Vector2(0.09, 0.5), Vector2(0.07, 3.6), Vector2(0.14, 3.7)], IRON, 8)
			m.lathe(Vector3(0, 3.7, 0), [Vector2(0.14, 0), Vector2(0.28, 0.55)], Color(1.0, 0.9, 0.6), 6, false)
			m.lathe(Vector3(0, 4.25, 0), [Vector2(0.36, 0), Vector2(0.1, 0.3), Vector2(0.0, 0.45)], IRON, 6, false)
		&"bench":
			for side: float in [-0.7, 0.7]:
				m.box(Vector3(side, 0.2, 0), Vector3(0.08, 0.5, 0.5), IRON)
				m.box(Vector3(side, 0.65, -0.22), Vector3(0.08, 0.5, 0.06), IRON)
			for i: int in 3:
				m.box(Vector3(0, 0.46, -0.16 + i * 0.16), Vector3(1.8, 0.06, 0.13), WOOD, WOOD, true)
			for i: int in 2:
				m.box(Vector3(0, 0.66 + i * 0.18, -0.26), Vector3(1.8, 0.13, 0.05), WOOD, WOOD, true)
		&"bin":
			m.lathe(Vector3.ZERO, [Vector2(0.26, -0.2), Vector2(0.32, 0.75), Vector2(0.36, 0.78), Vector2(0.36, 0.86), Vector2(0.1, 1.0), Vector2(0, 1.02)], Color(0.22, 0.4, 0.36), 10)
		&"post_box":
			m.lathe(Vector3.ZERO, [Vector2(0.3, -0.2), Vector2(0.3, 0.15), Vector2(0.26, 0.2), Vector2(0.26, 1.2), Vector2(0.32, 1.24), Vector2(0.28, 1.4), Vector2(0, 1.5)], RED, 12)
			m.panel(-0.15, 1.0, 0.15, 1.06, 0.262, Color(0.1, 0.1, 0.1))
			m.panel(-0.11, 0.6, 0.11, 0.85, 0.262, CREAM)
		&"hydrant":
			m.lathe(Vector3.ZERO, [Vector2(0.2, -0.2), Vector2(0.2, 0.1), Vector2(0.14, 0.14), Vector2(0.14, 0.55), Vector2(0.19, 0.58), Vector2(0.14, 0.72), Vector2(0, 0.8)], Color(0.9, 0.62, 0.15), 10)
			m.box(Vector3(0, 0.42, 0), Vector3(0.46, 0.14, 0.14), Color(0.9, 0.62, 0.15), Color(0.9, 0.62, 0.15), true)
		&"bollard":
			m.lathe(Vector3.ZERO, [Vector2(0.14, -0.3), Vector2(0.11, 0.7), Vector2(0.15, 0.75), Vector2(0.1, 0.9), Vector2(0, 0.93)], IRON, 8)
		&"planter":
			m.lathe(Vector3.ZERO, [Vector2(0.5, -0.2), Vector2(0.62, 0.55), Vector2(0.7, 0.6), Vector2(0.62, 0.62), Vector2(0, 0.6)], Color(0.76, 0.5, 0.36), 12)
			m.ball(Vector3(0, 0.75, 0), Vector3(1.1, 0.7, 1.1), LEAF, 10)
			for i: int in 7:
				var out := Vector3(sin(i * 0.9), 0, cos(i * 0.9)) * 0.42
				m.ball(out + Vector3(0, 0.92, 0), Vector3(0.22, 0.18, 0.22), TownHouses.FLOWERS[i % 3], 6)
		&"cafe":
			m.lathe(Vector3.ZERO, [Vector2(0.3, 0), Vector2(0.05, 0.06), Vector2(0.05, 0.72), Vector2(0.5, 0.73), Vector2(0.5, 0.78), Vector2(0, 0.79)], CREAM, 12, false)
			m.lathe(Vector3(0, 0.78, 0), [Vector2(0.04, 0), Vector2(0.04, 1.75)], WOOD, 6)
			_umbrella(m, Vector3(0, 2.15, 0), 1.7, RED)
			for i: int in 3:
				var turn := Basis(Vector3.UP, i * TAU / 3.0 + 0.4)
				m.at = Transform3D(turn, turn * Vector3(0, 0, 0.95))
				m.box(Vector3(0, 0.45, 0), Vector3(0.42, 0.05, 0.42), WOOD, WOOD, true)
				m.box(Vector3(0, 0.72, 0.2), Vector3(0.42, 0.5, 0.05), WOOD, WOOD, true)
				for leg: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
					m.box(Vector3(leg.x * 0.18, 0.2, leg.y * 0.18), Vector3(0.04, 0.45, 0.04), IRON)
		&"stall_red":
			_stall(m, RED)
		&"stall_green":
			_stall(m, Color(0.25, 0.52, 0.4))
		&"stall_yellow":
			_stall(m, Color(0.9, 0.65, 0.2))
		&"railing":
			for i: int in 3:
				m.box(Vector3(-1.0 + i, 0.4, 0), Vector3(0.08, 1.2, 0.08), IRON)
			for y: float in [0.45, 0.95]:
				m.box(Vector3(0, y, 0), Vector3(2.02, 0.06, 0.06), IRON, IRON, true)
		&"boat":
			_boat(m)
		&"cloud":
			for part: Array in [
				[Vector3(0, 0, 0), Vector3(20, 6, 9)], [Vector3(9, -0.6, 1), Vector3(13, 4, 7)],
				[Vector3(-9, -0.8, 0), Vector3(12, 3.6, 7)], [Vector3(2, 2.2, -1), Vector3(10, 5, 7)],
			]:
				m.ball(part[0], part[1], Color.WHITE, 14)
	return m.build(material)


## A pennant line from one point to another, hanging through in the middle.
static func bunting(m: TownMesh, from: Vector3, to: Vector3) -> void:
	const COUNT: int = 14
	var colors: Array[Color] = [RED, Color(0.95, 0.75, 0.25), Color(0.25, 0.5, 0.55), CREAM]
	var along: Vector3 = (to - from).normalized()
	for i: int in COUNT:
		var weight: float = (i + 0.5) / COUNT
		var at: Vector3 = from.lerp(to, weight) + Vector3.DOWN * 4.0 * weight * (1.0 - weight)
		var a: Vector3 = at - along * 0.28
		var b: Vector3 = at + along * 0.28
		var tip: Vector3 = at + Vector3.DOWN * 0.6
		m.triangle(tip, b, a, colors[i % 4])
		m.triangle(tip, a, b, colors[i % 4])


static func _tree(m: TownMesh, leaf: Color, size: float, tall: float) -> void:
	m.lathe(Vector3.ZERO, [Vector2(0.3, -0.6), Vector2(0.2, 0.3), Vector2(0.15, 2.8), Vector2(0.1, 4.0)], BARK, 8)
	m.at = Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0))
	m.ball(Vector3(0, 3.5 * tall, 0), Vector3(size * 1.5, size * 1.35 * tall, size * 1.5), leaf, 11)
	m.ball(Vector3(size * 0.45, 3.0 * tall, size * 0.2), Vector3(size, size * 0.85, size), leaf, 9)
	m.ball(Vector3(-size * 0.4, 3.1 * tall, -size * 0.25), Vector3(size, size * 0.9, size), leaf, 9)
	m.ball(Vector3(size * 0.05, 4.3 * tall, -size * 0.1), Vector3(size, size * 0.85, size), leaf, 8)


static func _umbrella(m: TownMesh, at: Vector3, radius: float, color: Color) -> void:
	const SIDES: int = 8
	for i: int in SIDES:
		var from: float = TAU * i / SIDES
		var to: float = TAU * (i + 1) / SIDES
		var a := at + Vector3(sin(from), 0, cos(from)) * radius
		var b := at + Vector3(sin(to), 0, cos(to)) * radius
		var tip := at + Vector3.UP * 0.6
		var shown: Color = color if i % 2 == 0 else CREAM
		m.triangle(a, b, tip, shown)
		m.triangle(b, a, tip + Vector3.DOWN * 0.04, shown.darkened(0.2))


static func _stall(m: TownMesh, color: Color) -> void:
	m.box(Vector3(0, 0.4, 0), Vector3(2.8, 0.9, 1.2), WOOD, WOOD.darkened(0.2))
	for x: float in [-1.4, 1.4]:
		for z: float in [-0.65, 0.65]:
			m.box(Vector3(x, 1.1, z), Vector3(0.09, 2.6, 0.09), WOOD)
	for i: int in 8:
		var left: float = -1.7 + i * 0.425
		var shown: Color = color if i % 2 == 0 else CREAM
		m.quad(Vector3(left, 2.2, 1.0), Vector3(left + 0.425, 2.2, 1.0), Vector3(left + 0.425, 2.75, 0), Vector3(left, 2.75, 0), shown)
		m.quad(Vector3(left + 0.425, 2.2, -1.0), Vector3(left, 2.2, -1.0), Vector3(left, 2.75, 0), Vector3(left + 0.425, 2.75, 0), shown)
		m.quad(Vector3(left, 2.0, 1.0), Vector3(left + 0.425, 2.0, 1.0), Vector3(left + 0.425, 2.2, 1.0), Vector3(left, 2.2, 1.0), shown)
		m.quad(Vector3(left, 2.73, 0), Vector3(left + 0.425, 2.73, 0), Vector3(left + 0.425, 2.18, 0.99), Vector3(left, 2.18, 0.99), shown.darkened(0.25))
	# Crates of fruit.
	var fruit: Array[Color] = [RED, Color(0.95, 0.6, 0.15), Color(0.55, 0.7, 0.25), Color(0.55, 0.3, 0.5)]
	for crate: int in 4:
		var x: float = -1.05 + crate * 0.7
		m.box(Vector3(x, 0.92, 0.15), Vector3(0.6, 0.16, 0.8), Color(0.75, 0.58, 0.38))
		for i: int in 6:
			m.ball(Vector3(x - 0.18 + (i % 3) * 0.18, 1.03, 0.0 + (i / 3) * 0.26), Vector3(0.2, 0.18, 0.2), fruit[crate], 5)


static func _boat(m: TownMesh) -> void:
	var hull := Color(0.75, 0.3, 0.25)
	m.lathe(Vector3(0, 0, 0), [Vector2(0.2, -0.5), Vector2(0.9, 0.0), Vector2(1.1, 0.6), Vector2(1.0, 0.62), Vector2(0.8, 0.3), Vector2(0, 0.3)], hull, 14)
	for i: int in m._vertices.size():
		m._vertices[i].z *= 2.3
	m.box(Vector3(0, 0.75, 0.7), Vector3(1.0, 1.0, 1.3), CREAM)
	m.box(Vector3(0, 1.3, 0.7), Vector3(1.2, 0.12, 1.5), hull)
	m.lathe(Vector3(0, 0.3, -0.6), [Vector2(0.06, 0), Vector2(0.04, 4.0)], WOOD, 6)
	m.triangle(Vector3(0, 0.9, -0.5), Vector3(0, 0.9, 1.6), Vector3(0, 4.2, -0.5), CREAM)
	m.triangle(Vector3(0, 0.9, 1.6), Vector3(0, 0.9, -0.5), Vector3(0, 4.2, -0.5), CREAM)
