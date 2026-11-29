class_name Town
extends Node3D
## Builds the whole town from TownPlan when the game starts: land, streets, houses, props and
## collision. The same on every client, because all randomness comes from fixed seeds.

# PLACEHOLDER look values, to be set by the team.
const ASPHALT := Color(0.43, 0.43, 0.47)
const MARKING := Color(0.96, 0.93, 0.82)
const PAVEMENT := Color(0.82, 0.76, 0.66)
const CURB_STONE := Color(0.9, 0.86, 0.77)
const CURB_SIDE := Color(0.66, 0.62, 0.55)
const COBBLE := Color(0.86, 0.76, 0.6)
const COBBLE_DARK := Color(0.76, 0.64, 0.5)
const GRASS := Color(0.55, 0.68, 0.38)
const GRASS_DARK := Color(0.46, 0.6, 0.34)
const PATH := Color(0.9, 0.8, 0.6)
const QUAY_WALL := Color(0.6, 0.56, 0.5)
const ROCK := Color(0.64, 0.6, 0.54)
const CAR_PAINTS: Array[Color] = [
	Color(0.78, 0.28, 0.22), Color(0.92, 0.75, 0.35), Color(0.35, 0.55, 0.6), Color(0.93, 0.9, 0.82),
	Color(0.45, 0.55, 0.38),
]
## Ground pieces float this far above what is below them.
const LAYER: float = 0.025
## Collision of a curb is a slope this wide, so nobody gets stuck on it.
const CURB_SLOPE: float = 0.45
const FAR_STEP: float = 15.0

var _rng := RandomNumberGenerator.new()
var _solid := StaticBody3D.new()
## Kind of prop -> where they stand.
var _placed: Dictionary[StringName, Array] = {}
var _clouds := Node3D.new()
var _boats: Array[Node3D] = []
var _time: float = 0.0


func _ready() -> void:
	_rng.seed = 2026
	add_child(_solid)
	_build_ground()
	_build_far_land()
	_build_houses()
	_build_square()
	_build_park()
	_build_yards()
	_build_promenade()
	_line_streets()
	_park_cars()
	_place_all()
	_build_clouds()
	_build_bounds()
	var spawn: Marker3D = $PlayerSpawn
	spawn.position.y = TownPlan.height(spawn.position.x, spawn.position.z) + TownPlan.CURB


func _process(delta: float) -> void:
	_time += delta
	_clouds.rotation.y += delta * 0.004
	for i: int in _boats.size():
		var boat: Node3D = _boats[i]
		boat.position.y = TownPlan.WATER_Y + 0.12 * sin(_time * 1.1 + i * 2.0)
		boat.rotation.x = 0.04 * sin(_time * 0.9 + i)
		boat.rotation.z = 0.05 * sin(_time * 1.2 + i * 1.7)


func _build_ground() -> void:
	var roads := TownMesh.new()
	roads.sheet(-99, -79, 99, TownPlan.EDGE_SOUTH, 0.0, ASPHALT, 4.0)
	var paved := TownMesh.new()
	# Upright curb sides are only for looking at.
	var sides := TownMesh.new()
	var slopes := TownMesh.new()
	for block: Rect2 in TownPlan.blocks():
		_pave_block(paved, sides, slopes, block)
	# The sidewalk all around, with the promenade in the south.
	var inner := Rect2(
		Vector2(TownPlan.AVENUES[0], TownPlan.STREETS[0]) - Vector2.ONE * TownPlan.ROAD_HALF,
		Vector2(TownPlan.AVENUES[-1] - TownPlan.AVENUES[0], TownPlan.STREETS[-1] - TownPlan.STREETS[0])
		+ Vector2.ONE * TownPlan.ROAD_HALF * 2.0
	)
	var x0: float = inner.position.x
	var x1: float = inner.end.x
	var z0: float = inner.position.y
	var z1: float = inner.end.y
	paved.sheet(-99, -79, x0, TownPlan.EDGE_SOUTH, TownPlan.CURB, PAVEMENT, 4.0)
	paved.sheet(x1, -79, 99, TownPlan.EDGE_SOUTH, TownPlan.CURB, PAVEMENT, 4.0)
	paved.sheet(x0, -79, x1, z0, TownPlan.CURB, PAVEMENT, 4.0)
	paved.sheet(x0, z1, x1, TownPlan.EDGE_SOUTH, TownPlan.CURB, PAVEMENT, 4.0)
	paved.sheet(-99, TownPlan.EDGE_SOUTH, 99, TownPlan.QUAY, TownPlan.CURB, COBBLE, 4.0)
	var ring: PackedVector2Array = [
		Vector2(x0, z1), Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1),
	]
	sides.edge(ring, 0.0, TownPlan.CURB, CURB_SIDE)
	slopes.ramp(ring, CURB_SLOPE, TownPlan.CURB)
	sides.edge([Vector2(-99, TownPlan.QUAY), Vector2(99, TownPlan.QUAY)] as PackedVector2Array, -5.0, TownPlan.CURB, QUAY_WALL)
	_add_mesh(roads, "Roads", false)
	_add_mesh(paved, "Pavement", false)
	_add_mesh(sides, "Curbs", false)
	var shape := ConcavePolygonShape3D.new()
	var faces: PackedVector3Array = roads.faces()
	faces.append_array(paved.faces())
	faces.append_array(slopes.faces())
	shape.set_faces(faces)
	_add_shape(shape, Transform3D.IDENTITY)
	var details := TownMesh.new()
	for block: Rect2 in TownPlan.blocks():
		_curb_stones(details, block, 0.0)
	_curb_stones(details, inner, -0.35)
	for x: float in [-60.0, -24.0, 12.0, 48.0, 84.0]:
		details.sheet(x - 6, 68.5, x + 6, 77.0, TownPlan.CURB + LAYER, COBBLE_DARK, 4.0)
	_mark_roads(details)
	_add_mesh(details, "Markings", false)


func _pave_block(mesh: TownMesh, sides: TownMesh, slopes: TownMesh, block: Rect2) -> void:
	var r: float = TownPlan.CORNER_RADIUS
	var a: Vector2 = block.position
	var b: Vector2 = block.end
	var step: float = 1.5 if block.has_point(TownPlan.PARK_HILL) else 4.0
	mesh.sheet(a.x + r, a.y, b.x - r, b.y, TownPlan.CURB, PAVEMENT, step)
	mesh.sheet(a.x, a.y + r, a.x + r, b.y - r, TownPlan.CURB, PAVEMENT, step)
	mesh.sheet(b.x - r, a.y + r, b.x, b.y - r, TownPlan.CURB, PAVEMENT, step)
	mesh.disc(Vector2(b.x - r, b.y - r), r, TownPlan.CURB, PAVEMENT, 0.0, PI / 2.0)
	mesh.disc(Vector2(a.x + r, b.y - r), r, TownPlan.CURB, PAVEMENT, PI / 2.0, PI)
	mesh.disc(Vector2(a.x + r, a.y + r), r, TownPlan.CURB, PAVEMENT, PI, PI * 1.5)
	mesh.disc(Vector2(b.x - r, a.y + r), r, TownPlan.CURB, PAVEMENT, PI * 1.5, TAU)
	# The outline, counter-clockwise seen from above.
	var line: PackedVector2Array = []
	for corner: Array in [
		[Vector2(b.x - r, b.y - r), PI / 2.0], [Vector2(b.x - r, a.y + r), 0.0],
		[Vector2(a.x + r, a.y + r), -PI / 2.0], [Vector2(a.x + r, b.y - r), -PI],
	]:
		var center: Vector2 = corner[0]
		var start: float = corner[1]
		for i: int in 5:
			line.append(center + Vector2.from_angle(start - PI / 2.0 * i / 4.0) * r)
	line.append(line[0])
	sides.edge(line, 0.0, TownPlan.CURB, CURB_SIDE)
	slopes.ramp(line, CURB_SLOPE, TownPlan.CURB)


## A lighter line along the curb. Negative width runs on the outside.
func _curb_stones(mesh: TownMesh, rect: Rect2, outside: float) -> void:
	const WIDE: float = 0.35
	var a: Vector2 = rect.position
	var b: Vector2 = rect.end
	var r: float = TownPlan.CORNER_RADIUS
	var o: float = outside
	var y: float = TownPlan.CURB + LAYER * 0.5
	mesh.sheet(a.x + r, a.y + o, b.x - r, a.y + o + WIDE, y, CURB_STONE, 4.0)
	mesh.sheet(a.x + r, b.y - o - WIDE, b.x - r, b.y - o, y, CURB_STONE, 4.0)
	mesh.sheet(a.x + o, a.y + r, a.x + o + WIDE, b.y - r, y, CURB_STONE, 4.0)
	mesh.sheet(b.x - o - WIDE, a.y + r, b.x - o, b.y - r, y, CURB_STONE, 4.0)


func _mark_roads(mesh: TownMesh) -> void:
	const CLEAR: float = 10.5
	for i: int in TownPlan.AVENUES.size():
		for j: int in TownPlan.STREETS.size():
			var x: float = TownPlan.AVENUES[i]
			var z: float = TownPlan.STREETS[j]
			if j + 1 < TownPlan.STREETS.size():
				var from: float = z + CLEAR
				while from < TownPlan.STREETS[j + 1] - CLEAR:
					mesh.sheet(x - 0.08, from, x + 0.08, from + 1.8, LAYER, MARKING)
					from += 4.0
				_crosswalk(mesh, Vector2(x, z + 7.2), true)
				_crosswalk(mesh, Vector2(x, TownPlan.STREETS[j + 1] - 7.2), true)
			if i + 1 < TownPlan.AVENUES.size():
				var from: float = x + CLEAR
				while from < TownPlan.AVENUES[i + 1] - CLEAR:
					mesh.sheet(from, z - 0.08, from + 1.8, z + 0.08, LAYER, MARKING)
					from += 4.0
				_crosswalk(mesh, Vector2(x + 7.2, z), false)
				_crosswalk(mesh, Vector2(TownPlan.AVENUES[i + 1] - 7.2, z), false)
	for i: int in 14:
		var on_avenue: bool = i % 2 == 0
		var x: float = TownPlan.AVENUES[i % 4] + 1.2 if on_avenue else _rng.randf_range(-70, 70)
		var z: float = TownPlan.STREETS[i % 3] - 1.4 if not on_avenue else _rng.randf_range(-45, 45)
		mesh.disc(Vector2(x, z), 0.4, LAYER, ASPHALT.darkened(0.25))


func _crosswalk(mesh: TownMesh, at: Vector2, along_x: bool) -> void:
	for i: int in 8:
		var shift: float = -4.2 + i * 1.2
		if along_x:
			mesh.sheet(at.x + shift - 0.3, at.y - 1.3, at.x + shift + 0.3, at.y + 1.3, LAYER, MARKING)
		else:
			mesh.sheet(at.x - 1.3, at.y + shift - 0.3, at.x + 1.3, at.y + shift + 0.3, LAYER, MARKING)


func _build_far_land() -> void:
	var land := TownMesh.new()
	var columns: int = 44
	var rows: int = 26
	var origin := Vector2(-FAR_STEP * columns * 0.5, -285.0)
	for row: int in rows:
		for column: int in columns:
			var a: Vector2 = origin + Vector2(column, row) * FAR_STEP
			var b: Vector2 = a + Vector2.ONE * FAR_STEP
			if a.x >= -90.0 and b.x <= 90.0 and a.y >= -75.0:
				continue
			if a.y > TownPlan.QUAY and absf(a.x + FAR_STEP * 0.5) < 100.0:
				continue
			var color: Color = GRASS if (row * 7 + column * 3) % 5 < 3 else GRASS_DARK
			if a.y > 62.0:
				color = PATH
			land.quad(_far(a.x, b.y), _far(b.x, b.y), _far(b.x, a.y), _far(a.x, a.y), color)
	_scatter_hills(land)
	_add_mesh(land, "FarLand", false)
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(900, 420)
	sea.mesh = plane
	sea.position = Vector3(0, TownPlan.WATER_Y, TownPlan.QUAY - 25.0 + 210.0)
	var water := ShaderMaterial.new()
	water.shader = preload("res://scenes/town/water.gdshader")
	sea.material_override = water
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.name = "Sea"
	add_child(sea)


func _far(x: float, z: float) -> Vector3:
	var inside: bool = absf(x) < 89.0 and z > -74.0
	return Vector3(x, TownPlan.far_height(x, z) - (6.0 if inside else 0.5), z)


## Trees and little houses on the hills, islands and the lighthouse.
func _scatter_hills(land: TownMesh) -> void:
	for i: int in 260:
		var x: float = _rng.randf_range(-230, 230)
		var z: float = _rng.randf_range(-210, 55)
		if absf(x) < 101.0 and z > -81.0:
			continue
		var kind: StringName = [&"far_pine", &"far_pine", &"far_tree", &"far_tree_light"][_rng.randi_range(0, 3)]
		_place(kind, Vector3(x, TownPlan.far_height(x, z) - 0.5, z), _rng.randf() * TAU, _rng.randf_range(1.0, 1.9))
	for i: int in 26:
		var x: float = _rng.randf_range(-190, 190)
		var z: float = _rng.randf_range(-150, 30)
		if absf(x) < 112.0 and z > -95.0:
			continue
		land.at = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(x, TownPlan.far_height(x, z), z))
		var wall: Color = TownHouses.WALLS[_rng.randi_range(0, 9)]
		var roof: Color = TownHouses.ROOFS[_rng.randi_range(0, 3)]
		land.box(Vector3(0, 1.0, 0), Vector3(7, 6, 6), wall)
		land.quad(Vector3(-4, 3.8, 3.5), Vector3(4, 3.8, 3.5), Vector3(4, 6.4, 0), Vector3(-4, 6.4, 0), roof)
		land.quad(Vector3(4, 3.8, -3.5), Vector3(-4, 3.8, -3.5), Vector3(-4, 6.4, 0), Vector3(4, 6.4, 0), roof)
		land.triangle(Vector3(3.5, 4, 3), Vector3(3.5, 4, -3), Vector3(3.5, 6.3, 0), wall)
		land.triangle(Vector3(-3.5, 4, -3), Vector3(-3.5, 4, 3), Vector3(-3.5, 6.3, 0), wall)
		for side: float in [-1.8, 1.8]:
			land.panel(side - 0.5, 1.2, side + 0.5, 2.6, 3.02, TownHouses.GLASS)
	land.at = Transform3D.IDENTITY
	for island: Array in [[-150, 260, 60, 14], [40, 330, 90, 20], [190, 240, 45, 11]]:
		land.lathe(Vector3(island[0], TownPlan.WATER_Y - 2.0, island[1]), [
			Vector2(island[2], 0), Vector2(island[2] * 0.75, island[3] * 0.45),
			Vector2(island[2] * 0.4, island[3] * 0.85), Vector2(0, island[3]),
		], GRASS_DARK, 16)
	# Pier and lighthouse.
	land.box(Vector3(70, -1.6, 96), Vector3(5, 3.4, 36), QUAY_WALL, QUAY_WALL.darkened(0.2))
	land.lathe(Vector3(70, -4, 116), [Vector2(9, 0), Vector2(7, 3.6), Vector2(4.5, 4.6), Vector2(0, 4.6)], ROCK, 10, false)
	for i: int in 5:
		var low: float = 2.1 - i * 0.2
		land.lathe(Vector3(70, 0.4 + i * 2.6, 116), [Vector2(low, 0), Vector2(low - 0.2, 2.6)], TownProps.RED if i % 2 == 0 else TownProps.CREAM, 14)
	land.lathe(Vector3(70, 13.4, 116), [Vector2(1.7, 0), Vector2(1.7, 0.3), Vector2(0.9, 0.3), Vector2(0.9, 2.0)], Color(1.0, 0.88, 0.55), 12, false)
	land.lathe(Vector3(70, 15.4, 116), [Vector2(1.3, 0), Vector2(0.3, 1.2), Vector2(0, 1.8)], TownProps.RED, 12, false)


func _build_houses() -> void:
	var blocks: Array[Rect2] = TownPlan.blocks()
	for block: Rect2 in blocks:
		var lot: Rect2 = block.grow(-TownPlan.SIDEWALK)
		if lot.has_point(TownPlan.PARK_HILL) or lot.has_point(TownPlan.FOUNTAIN):
			continue
		var depth: float = 11.0
		var a: Vector2 = lot.position
		var b: Vector2 = lot.end
		var is_hall_block: bool = absf(lot.get_center().x) < 1.0
		if is_hall_block:
			_row(Vector2(a.x, b.y), Vector2(-10.2, b.y), depth, 0.0, true, true)
			_row(Vector2(10.2, b.y), Vector2(b.x, b.y), depth, 0.0, true, true)
			var mesh := TownMesh.new()
			var shadow := TownMesh.new()
			var place := Transform3D(Basis.IDENTITY, TownPlan.ground(0, b.y, TownPlan.CURB))
			TownHouses.add_town_hall(mesh, shadow, place)
			_add_mesh(mesh, "TownHall", false)
			_add_shadow(shadow)
			_add_box(Vector3(20, 16, 12), TownPlan.ground(0, b.y - 6.0, 6.0), 0.0)
			_add_box(Vector3(8.5, 1.0, 2.0), TownPlan.ground(0, b.y + 0.8, 0.1), 0.0)
		else:
			_row(Vector2(a.x, b.y), Vector2(b.x, b.y), depth, 0.0, true, true)
		_row(Vector2(b.x, a.y), Vector2(a.x, a.y), depth, PI, true, true)
		_row(Vector2(b.x, b.y - depth), Vector2(b.x, a.y + depth), depth, PI / 2.0, false, false)
		_row(Vector2(a.x, a.y + depth), Vector2(a.x, b.y - depth), depth, -PI / 2.0, false, false)
	# The outer rows.
	var west: float = -TownPlan.EDGE_X
	_row(Vector2(west, TownPlan.EDGE_NORTH), Vector2(-west, TownPlan.EDGE_NORTH), 11.0, 0.0, false, false)
	for side: float in [-1.0, 1.0]:
		var x: float = side * TownPlan.EDGE_X
		var from: float = TownPlan.EDGE_NORTH
		for yard: float in TownPlan.YARDS + ([TownPlan.QUAY + TownPlan.YARD_WIDTH * 0.5] as Array[float]):
			var to: float = yard - TownPlan.YARD_WIDTH * 0.5
			if side < 0.0:
				_row(Vector2(x, to), Vector2(x, from), 11.0, PI / 2.0, true, true)
			else:
				_row(Vector2(x, from), Vector2(x, to), 11.0, -PI / 2.0, true, true)
			from = yard + TownPlan.YARD_WIDTH * 0.5


## Fills a line with houses. Seen from the street, it runs from left to right.
func _row(from: Vector2, to: Vector2, depth: float, yaw: float, open_start: bool, open_end: bool) -> void:
	var length: float = from.distance_to(to)
	var count: int = maxi(roundi(length / 8.6), 1)
	var widths: Array[float] = []
	var total: float = 0.0
	for i: int in count:
		widths.append(_rng.randf_range(0.8, 1.2))
		total += widths[i]
	var along: Vector2 = (to - from) / length
	var position_on_line: float = 0.0
	var previous_wall := Color.BLACK
	var mesh := TownMesh.new()
	var shadow := TownMesh.new()
	for i: int in count:
		var width: float = widths[i] / total * length
		var middle: Vector2 = from + along * (position_on_line + width * 0.5)
		position_on_line += width
		var style: TownHouses.Style = TownHouses.random_style(_rng, width, previous_wall)
		previous_wall = style.wall
		style.depth = depth
		style.open_left = open_start and i == 0
		style.open_right = open_end and i == count - 1
		# The door is level with the higher end of the house, so nothing is buried.
		var a: Vector2 = middle - along * width * 0.3
		var b: Vector2 = middle + along * width * 0.3
		var y: float = maxf(TownPlan.height(a.x, a.y), TownPlan.height(b.x, b.y)) + TownPlan.CURB
		var place := Transform3D(Basis(Vector3.UP, yaw), Vector3(middle.x, y, middle.y))
		TownHouses.add(mesh, shadow, style, place, _rng)
		var center: Vector3 = place * Vector3(0, style.wall_height() * 0.5 - 1.0, -depth * 0.5)
		_add_box(Vector3(width, style.wall_height() + 4.0, depth), center, yaw)
		if not style.shop and _rng.randf() < 0.4:
			_place(&"planter", place * Vector3(width * 0.36, 0, 0.6) + Vector3.DOWN * 0.1, 0.0, 0.8)
	_add_mesh(mesh, "Row", false)
	_add_shadow(shadow)


func _build_square() -> void:
	var area: Rect2 = TownPlan.SQUARE
	var f: Vector2 = TownPlan.FOUNTAIN
	var mesh := TownMesh.new()
	mesh.sheet(area.position.x - 2, area.position.y - 2, area.end.x + 2, area.end.y + 2, TownPlan.CURB + LAYER, COBBLE, 3.0)
	for i: int in 3:
		mesh.disc(f, 14.5 - i * 4.0, TownPlan.CURB + LAYER * (1.6 + 0.6 * i), COBBLE_DARK if i % 2 == 0 else COBBLE)
	var base: Vector3 = TownPlan.ground(f.x, f.y, TownPlan.CURB)
	mesh.lathe(base, [Vector2(4.2, -0.8), Vector2(4.2, 0.35), Vector2(3.9, 0.35)], TownHouses.STONE, 24, false)
	mesh.lathe(base, [Vector2(3.6, 0.0), Vector2(3.6, 0.75), Vector2(3.25, 0.75), Vector2(3.25, 0.3)], TownHouses.STONE.lightened(0.15), 24, false)
	mesh.lathe(base, [Vector2(3.3, 0.55), Vector2(0, 0.56)], Color(0.5, 0.75, 0.75), 24, false)
	mesh.lathe(base, [Vector2(0.7, 0.3), Vector2(0.45, 0.9), Vector2(0.4, 1.5), Vector2(1.7, 1.9), Vector2(1.75, 2.05), Vector2(0.4, 1.95)], TownHouses.STONE.lightened(0.15), 16)
	mesh.lathe(base, [Vector2(1.6, 2.0), Vector2(0, 2.01)], Color(0.5, 0.75, 0.75), 16, false)
	# A stone fish on top.
	mesh.lathe(base, [Vector2(0.35, 1.9), Vector2(0.25, 2.5), Vector2(0.4, 3.0), Vector2(0.15, 3.6)], TownHouses.STONE.lightened(0.2), 12)
	mesh.ball(base + Vector3(0, 3.75, 0), Vector3(0.5, 0.8, 0.9), TownHouses.STONE.lightened(0.2), 12)
	mesh.triangle(base + Vector3(0, 4.0, 0.3), base + Vector3(0, 4.6, 0.75), base + Vector3(0, 4.0, 0.8), TownHouses.STONE.lightened(0.2))
	mesh.triangle(base + Vector3(0, 4.0, 0.8), base + Vector3(0, 4.6, 0.75), base + Vector3(0, 4.0, 0.3), TownHouses.STONE.lightened(0.2))
	# Pennants from lamp to lamp.
	var posts: Array[Vector2] = [Vector2(-15.5, 12), Vector2(15.5, 12), Vector2(15.5, 46), Vector2(-15.5, 46)]
	for i: int in 4:
		var from: Vector2 = posts[i]
		var to: Vector2 = posts[(i + 1) % 4]
		TownProps.bunting(mesh, TownPlan.ground(from.x, from.y, 4.2), TownPlan.ground(to.x, to.y, 4.2))
		_place_on_land(&"lamp", from, 0.0)
	_add_mesh(mesh, "Square", true)
	_add_cylinder(4.0, 1.6, base + Vector3.UP * 0.4)
	for i: int in 3:
		# The way through the middle (z = 29) stays free.
		var z: float = [17.5, 22.0, 35.5][i]
		_place_on_land([&"stall_red", &"stall_green", &"stall_yellow"][i], Vector2(-15.8, z + 1.0), PI / 2.0)
		_add_box(Vector3(1.4, 2.0, 2.9), TownPlan.ground(-15.8, z + 1.0, 1.0), 0.0)
		for x: float in [13.2, 16.2]:
			var at := Vector2(x, z + (x - 13.2) * 0.6)
			_place_on_land(&"cafe", at, i * 1.3 + x)
			_add_cylinder(0.6, 1.6, TownPlan.ground(at.x, at.y, 0.8))
	for at: Vector2 in [Vector2(-6, 47.5), Vector2(6, 47.5), Vector2(-6, 10.5), Vector2(6, 10.5)]:
		_place_on_land(&"bench", at, 0.0 if at.y < 30.0 else PI)
	for at: Vector2 in [Vector2(-13, 12), Vector2(13, 12), Vector2(-13, 46), Vector2(13, 46)]:
		_place_on_land(&"planter", at, 0.0, 1.3)
		_add_cylinder(0.8, 1.2, TownPlan.ground(at.x, at.y, 0.6))


func _build_park() -> void:
	var area: Rect2 = TownPlan.PARK
	var hill: Vector2 = TownPlan.PARK_HILL
	var mesh := TownMesh.new()
	mesh.sheet(area.position.x, area.position.y, area.end.x, area.end.y, TownPlan.CURB + LAYER, GRASS, 1.5)
	for i: int in 9:
		var spot := Vector2(_rng.randf_range(-65, -39), _rng.randf_range(-45, -13))
		mesh.disc(spot, _rng.randf_range(1.5, 3.2), TownPlan.CURB + LAYER * 1.6, GRASS_DARK)
	# Paths: a cross over the hill, and around the top.
	var y: float = TownPlan.CURB + LAYER * 2.4
	mesh.sheet(hill.x - 1.3, area.position.y, hill.x + 1.3, area.end.y, y, PATH, 1.3)
	mesh.sheet(area.position.x, hill.y - 1.3, area.end.x, hill.y + 1.3, y + 0.01, PATH, 1.3)
	mesh.disc(hill, 5.0, y + 0.03, PATH)
	# A little pavilion on the hill.
	var top: Vector3 = TownPlan.ground(hill.x, hill.y, TownPlan.CURB)
	for i: int in 6:
		var out := Vector3(sin(i * TAU / 6.0), 0, cos(i * TAU / 6.0)) * 2.7
		mesh.lathe(top + out, [Vector2(0.16, -0.4), Vector2(0.12, 0.3), Vector2(0.1, 2.9)], TownHouses.TRIM, 8)
		_add_cylinder(0.18, 3.0, top + out + Vector3.UP * 1.5)
	mesh.lathe(top, [Vector2(3.3, 2.75), Vector2(3.3, 3.0), Vector2(2.2, 3.9), Vector2(0.4, 4.9), Vector2(0, 5.6)], Color(0.34, 0.5, 0.48), 12, false)
	mesh.lathe(top, [Vector2(0, 2.9), Vector2(3.25, 2.76)], TownHouses.TRIM, 12, false)
	mesh.ball(top + Vector3(0, 5.7, 0), Vector3(0.4, 0.4, 0.4), Color(0.9, 0.75, 0.3), 8)
	_add_mesh(mesh, "Park", true)
	# Hedge around it, open where the paths come in.
	for i: int in 17:
		var x: float = area.position.x + 1.0 + i * 2.0
		if absf(x - hill.x) > 2.6:
			_hedge(Vector2(x, area.position.y), 0.0)
			_hedge(Vector2(x, area.end.y), 0.0)
	for i: int in 20:
		var z: float = area.position.y + 1.0 + i * 2.0
		if absf(z - hill.y) > 2.6:
			_hedge(Vector2(area.position.x, z), PI / 2.0)
			_hedge(Vector2(area.end.x, z), PI / 2.0)
	var trees: int = 0
	while trees < 22:
		var at := Vector2(_rng.randf_range(-66.5, -37.5), _rng.randf_range(-46.5, -11.5))
		var off_path: bool = absf(at.x - hill.x) > 3.4 and absf(at.y - hill.y) > 3.4
		var off_spots: bool = at.distance_to(Vector2(-60.5, -16)) > 7.0 and at.distance_to(Vector2(-42, -45)) > 7.0
		if off_path and off_spots:
			_tree(at, 1.0)
			trees += 1
	for i: int in 130:
		var at := Vector2(_rng.randf_range(-68, -36), _rng.randf_range(-48, -10))
		if absf(at.x - hill.x) > 1.8 and absf(at.y - hill.y) > 1.8 and at.distance_to(hill) > 5.4:
			_place_on_land(&"grass" if i % 3 > 0 else &"flowers", at, _rng.randf() * TAU, _rng.randf_range(0.8, 1.4))
	for at: Array in [[Vector2(-49.8, -18), -PI / 2.0], [Vector2(-54.2, -43), PI / 2.0], [Vector2(-42, -28.8), PI], [Vector2(-62, -33.2), 0.0]]:
		_place_on_land(&"bench", at[0], at[1])


func _build_yards() -> void:
	var mesh := TownMesh.new()
	for side: float in [-1.0, 1.0]:
		for z: float in TownPlan.YARDS:
			var near: float = side * TownPlan.EDGE_X
			var far: float = side * (TownPlan.EDGE_X + TownPlan.YARD_DEPTH)
			var half: float = TownPlan.YARD_WIDTH * 0.5
			mesh.sheet(minf(near, far), z - half, maxf(near, far), z + half, TownPlan.CURB + LAYER, COBBLE, 3.0)
			mesh.disc(Vector2(side * 91.0, z), 3.6, TownPlan.CURB + LAYER * 2.0, COBBLE_DARK)
			for i: int in 7:
				_hedge(Vector2(far - side * 0.6, z - 6.0 + i * 2.0), PI / 2.0)
			_tree(Vector2(far - side * 2.0, z - 5.2), 1.0)
			_tree(Vector2(far - side * 2.0, z + 5.2), 0.9)
			_place_on_land(&"planter", Vector2(near + side * 1.2, z - half + 1.0), 0.0, 1.0)
			_place_on_land(&"planter", Vector2(near + side * 1.2, z + half - 1.0), 0.0, 1.0)
			_place_on_land(&"bench", Vector2(far - side * 1.6, z), -side * PI / 2.0)
	_add_mesh(mesh, "Yards", false)


func _build_promenade() -> void:
	for i: int in 87:
		var x: float = -86.0 + i * 2.0
		_place_on_land(&"railing", Vector2(x, TownPlan.QUAY - 0.4), 0.0)
	for i: int in 10:
		var x: float = -81.0 + i * 18.0
		_place_on_land(&"lamp", Vector2(x, TownPlan.QUAY - 1.2), 0.0)
		_place_on_land(&"bench", Vector2(x + 5.0, TownPlan.QUAY - 2.0), 0.0)
		_place_on_land(&"planter", Vector2(x + 9.0, TownPlan.QUAY - 1.6), 0.0, 1.1)
	for x: float in [-78.0, -38.0, 2.0, 38.0, 78.0]:
		_tree(Vector2(x, 69.0), 0.9)
	for at: Vector3 in [Vector3(-60, 86, 0.4), Vector3(-34, 92, 1.8), Vector3(-5, 85, -0.6), Vector3(28, 96, 2.6), Vector3(52, 88, 0.2), Vector3(-80, 104, 1.1)]:
		var boat := MeshInstance3D.new()
		boat.mesh = TownProps.build(&"boat")
		boat.position = Vector3(at.x, TownPlan.WATER_Y, at.y)
		boat.rotation.y = at.z
		add_child(boat)
		_boats.append(boat)


## Trees, lamps and small things along every sidewalk.
func _line_streets() -> void:
	var lines: Array[Array] = []
	for block: Rect2 in TownPlan.blocks():
		var inner: Rect2 = block.grow(-0.95)
		lines.append([inner.position, Vector2(inner.end.x, inner.position.y), PI])
		lines.append([Vector2(inner.position.x, inner.end.y), inner.end, 0.0])
		lines.append([inner.position, Vector2(inner.position.x, inner.end.y), -PI / 2.0])
		lines.append([Vector2(inner.end.x, inner.position.y), inner.end, PI / 2.0])
	for side: float in [-1.0, 1.0]:
		lines.append([Vector2(side * 83.95, -58), Vector2(side * 83.95, 58), -side * PI / 2.0])
	lines.append([Vector2(-78, -63.95), Vector2(78, -63.95), 0.0])
	lines.append([Vector2(-78, 63.95), Vector2(78, 63.95), PI])
	var small: Array[StringName] = [&"bin", &"bench", &"hydrant", &"bollard", &"post_box", &"planter"]
	for line: Array in lines:
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		var length: float = from.distance_to(to)
		var count: int = floori((length - 14.0) / 6.5)
		for i: int in count + 1:
			var at: Vector2 = from.move_toward(to, 7.0 + (length - 14.0) * i / count)
			# Keep the ways into the park, the square and the yards open.
			if absf(at.x + 52.0) < 2.5 and at.y < 0.0 and at.y > -55.0:
				continue
			if _is_crosswalk_landing(at):
				continue
			match i % 4:
				0, 2:
					_tree(at, 0.85)
				1:
					_place_on_land(&"lamp", at, 0.0)
					_add_cylinder(0.2, 4.0, TownPlan.ground(at.x, at.y, 2.0))
				3:
					var kind: StringName = small[_rng.randi_range(0, small.size() - 1)]
					_place_on_land(kind, at, float(line[2]) + (PI if kind == &"bench" else 0.0))


## Crosswalks end on the outer sidewalks too, where no corner keeps them clear.
func _is_crosswalk_landing(at: Vector2) -> bool:
	const OFFSET: float = TownPlan.ROAD_HALF + TownPlan.WALK_LINE
	var along: float = at.x
	var streets: Array[float] = TownPlan.AVENUES
	if absf(at.x) > 80.0:
		along = at.y
		streets = TownPlan.STREETS
	elif absf(at.y) < 60.0:
		return false
	return streets.any(func(street: float) -> bool: return absf(absf(along - street) - OFFSET) < 2.2)


func _park_cars() -> void:
	const SHIFT: float = 4.05
	for x: float in TownPlan.AVENUES:
		for z: float in [-41.0, -35.0, -17.0, 14.0, 20.0, 39.0]:
			if _rng.randf() < 0.45:
				_parked_car(Vector2(x + (SHIFT if _rng.randf() < 0.5 else -SHIFT), z), 0.0)
	for z: float in TownPlan.STREETS:
		for x: float in [-60.0, -42.0, -12.0, 13.0, 40.0, 62.0]:
			if _rng.randf() < 0.45:
				_parked_car(Vector2(x, z + (SHIFT if _rng.randf() < 0.5 else -SHIFT)), PI / 2.0)


func _parked_car(at: Vector2, yaw: float) -> void:
	var paint: Color = CAR_PAINTS[_rng.randi_range(0, CAR_PAINTS.size() - 1)]
	var car := MeshInstance3D.new()
	car.mesh = FigureMeshes.vehicle(paint, TownProps.CREAM)
	car.transform = _on_land(at, yaw + (PI if _rng.randf() < 0.5 else 0.0), 0.0)
	car.visibility_range_end = 140.0
	add_child(car)
	_add_box(Vector3(1.9, 1.6, 4.2), TownPlan.ground(at.x, at.y, 0.8), yaw)


func _build_clouds() -> void:
	var mesh: ArrayMesh = TownProps.build(&"cloud")
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.985, 0.95)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	material.set_meta(ArtStyle.STYLED, true)
	for i: int in 11:
		var cloud := MeshInstance3D.new()
		cloud.mesh = mesh
		cloud.material_override = material
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var out := Vector2.from_angle(i * 2.4) * _rng.randf_range(170, 300)
		cloud.position = Vector3(out.x, _rng.randf_range(62, 100), out.y)
		cloud.rotation.y = _rng.randf() * TAU
		cloud.scale = Vector3.ONE * _rng.randf_range(0.9, 1.8)
		_clouds.add_child(cloud)
	add_child(_clouds)


## Invisible walls around the playable area.
func _build_bounds() -> void:
	_add_box(Vector3(200, 60, 1), Vector3(0, 10, TownPlan.QUAY), 0.0)
	_add_box(Vector3(200, 60, 1), Vector3(0, 10, -77), 0.0)
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(1, 60, 170), Vector3(side * 98.2, 10, 0), 0.0)


func _tree(at: Vector2, size: float) -> void:
	var kind: StringName = [&"tree_round", &"tree_round", &"tree_light", &"tree_autumn"][_rng.randi_range(0, 3)]
	_place_on_land(kind, at, _rng.randf() * TAU, size * _rng.randf_range(0.85, 1.15))
	_add_cylinder(0.25, 4.0, TownPlan.ground(at.x, at.y, 2.0))


func _hedge(at: Vector2, yaw: float) -> void:
	_place_on_land(&"hedge", at, yaw)
	_add_box(Vector3(2.0, 2.4, 0.8), TownPlan.ground(at.x, at.y, 0.8), yaw)


func _place(kind: StringName, at: Vector3, yaw: float, size: float = 1.0) -> void:
	if not _placed.has(kind):
		_placed[kind] = []
	_placed[kind].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at))


func _place_on_land(kind: StringName, at: Vector2, yaw: float, size: float = 1.0) -> void:
	_place(kind, TownPlan.ground(at.x, at.y, TownPlan.CURB), yaw, size)


func _on_land(at: Vector2, yaw: float, offset: float) -> Transform3D:
	var up: Vector3 = TownPlan.normal(at.x, at.y)
	var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, yaw)
	return Transform3D(basis, TownPlan.ground(at.x, at.y, offset))


## Equal props are drawn together, split into four quarters of the town.
func _place_all() -> void:
	const NO_SHADOW: Array[StringName] = [
		&"far_pine", &"far_tree", &"far_tree_light", &"grass", &"flowers", &"railing", &"bollard", &"hydrant",
	]
	for kind: StringName in _placed:
		var mesh: ArrayMesh = TownProps.build(kind)
		var quarters: Array[Array] = [[], [], [], []]
		for place: Transform3D in _placed[kind]:
			var quarter: int = (1 if place.origin.x > 0.0 else 0) + (2 if place.origin.z > 0.0 else 0)
			quarters[quarter].append(place)
		for places: Array in quarters:
			if places.is_empty():
				continue
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = mesh
			many.instance_count = places.size()
			for i: int in places.size():
				many.set_instance_transform(i, places[i])
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			if NO_SHADOW.has(kind):
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.name = String(kind).capitalize().replace(" ", "")
			add_child(node, true)
	_placed.clear()


func _add_mesh(mesh: TownMesh, node_name: String, casts_shadow: bool) -> void:
	if mesh.is_empty():
		return
	var node := MeshInstance3D.new()
	node.mesh = mesh.build()
	node.name = node_name
	if not casts_shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node, true)


func _add_shadow(mesh: TownMesh) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh.build()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(node)


func _add_box(size: Vector3, center: Vector3, yaw: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_add_shape(shape, Transform3D(Basis(Vector3.UP, yaw), center))


func _add_cylinder(radius: float, height: float, center: Vector3) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	_add_shape(shape, Transform3D(Basis.IDENTITY, center))


func _add_shape(shape: Shape3D, place: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = place
	_solid.add_child(node)
