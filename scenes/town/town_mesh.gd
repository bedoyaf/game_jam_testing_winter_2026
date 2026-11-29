class_name TownMesh
extends RefCounted
## Merges many simple shapes into one vertex-coloured mesh, so a whole house is one draw call.
## Colours are muted to the game's style here. Set `at` to place and turn what follows.

const SHADE_AT_GROUND: float = 0.86

static var _soft: Dictionary[Color, Color] = {}

var at := Transform3D.IDENTITY

var _vertices: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _colors: PackedColorArray = []
var _indices: PackedInt32Array = []


static func soft(color: Color) -> Color:
	if not _soft.has(color):
		_soft[color] = ArtStyle.soften(color)
	return _soft[color]


## Corners seen from the front: bottom left, bottom right, top right, top left.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, low: Color = color) -> void:
	var first: int = _vertices.size()
	var normal: Vector3 = (at.basis * (b - a).cross(d - a)).normalized()
	var top_color: Color = soft(color)
	var low_color: Color = top_color if low == color else soft(low)
	for corner: Vector3 in [a, b, c, d]:
		_vertices.append(at * corner)
		_normals.append(normal)
	_colors.append(low_color)
	_colors.append(low_color)
	_colors.append(top_color)
	_colors.append(top_color)
	for index: int in [0, 3, 2, 0, 2, 1]:
		_indices.append(first + index)


## Corners seen from the front, counter-clockwise.
func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var first: int = _vertices.size()
	var normal: Vector3 = (at.basis * (b - a).cross(c - a)).normalized()
	for corner: Vector3 in [a, b, c]:
		_vertices.append(at * corner)
		_normals.append(normal)
		_colors.append(soft(color))
	for index: int in [0, 2, 1]:
		_indices.append(first + index)


## An upright rectangle facing +Z.
func panel(left: float, bottom: float, right: float, top: float, z: float, color: Color, low: Color = color) -> void:
	quad(
		Vector3(left, bottom, z), Vector3(right, bottom, z),
		Vector3(right, top, z), Vector3(left, top, z), color, low
	)


## A box without its underside. `low` colours the bottom of the sides.
func box(center: Vector3, size: Vector3, color: Color, low: Color = color, has_bottom: bool = false) -> void:
	var h: Vector3 = size * 0.5
	var a: Vector3 = center - h
	var b: Vector3 = center + h
	quad(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z), color, low)
	quad(Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z), Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), color, low)
	quad(Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), color, low)
	quad(Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), color, low)
	quad(Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), color)
	if has_bottom:
		quad(Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), color)


## An upright round shape through (radius, height) points from bottom to top, smoothly shaded.
func lathe(center: Vector3, profile: Array[Vector2], color: Color, sides: int = 10, smooth: bool = true) -> void:
	for row: int in profile.size() - 1:
		var low: Vector2 = profile[row]
		var high: Vector2 = profile[row + 1]
		var slope: Vector2 = Vector2(high.y - low.y, low.x - high.x)
		var slope_low: Vector2 = slope
		var slope_high: Vector2 = slope
		if smooth and row > 0:
			slope_low += Vector2(low.y - profile[row - 1].y, profile[row - 1].x - low.x)
		if smooth and row < profile.size() - 2:
			slope_high += Vector2(profile[row + 2].y - high.y, high.x - profile[row + 2].x)
		var first: int = _vertices.size()
		for side: int in sides + 1:
			var angle: float = TAU * side / sides
			var out := Vector3(sin(angle), 0, cos(angle))
			_vertices.append(at * (center + out * low.x + Vector3.UP * low.y))
			_vertices.append(at * (center + out * high.x + Vector3.UP * high.y))
			_normals.append((at.basis * (out * slope_low.x + Vector3.UP * slope_low.y)).normalized())
			_normals.append((at.basis * (out * slope_high.x + Vector3.UP * slope_high.y)).normalized())
			_colors.append(soft(color))
			_colors.append(soft(color))
		for side: int in sides:
			var a: int = first + side * 2
			for index: int in [a, a + 1, a + 2, a + 2, a + 1, a + 3]:
				_indices.append(index)


func ball(center: Vector3, size: Vector3, color: Color, sides: int = 10) -> void:
	@warning_ignore("integer_division")
	var rows: int = maxi(sides / 2, 3)
	var first: int = _vertices.size()
	for row: int in rows + 1:
		var tilt: float = -PI / 2.0 + PI * row / rows
		for side: int in sides + 1:
			var angle: float = TAU * side / sides
			var out := Vector3(sin(angle) * cos(tilt), sin(tilt), cos(angle) * cos(tilt))
			_vertices.append(at * (center + out * size * 0.5))
			_normals.append((at.basis * (out / size)).normalized())
			_colors.append(soft(color))
	for row: int in rows:
		for side: int in sides:
			var a: int = first + row * (sides + 1) + side
			var b: int = a + sides + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				_indices.append(index)


## A piece of ground that follows the land.
func sheet(left: float, north: float, right: float, south: float, offset: float, color: Color, step: float = 2.0) -> void:
	var columns: int = maxi(ceili((right - left) / step), 1)
	var rows: int = maxi(ceili((south - north) / step), 1)
	var first: int = _vertices.size()
	for row: int in rows + 1:
		var z: float = lerpf(north, south, float(row) / rows)
		for column: int in columns + 1:
			_ground_vertex(lerpf(left, right, float(column) / columns), z, offset, color)
	for row: int in rows:
		for column: int in columns:
			var a: int = first + row * (columns + 1) + column
			var b: int = a + columns + 1
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				_indices.append(index)


## A round piece of ground, or a slice of it.
func disc(center: Vector2, radius: float, offset: float, color: Color, from: float = 0.0, to: float = TAU) -> void:
	var sides: int = maxi(ceili((to - from) / TAU * 28.0), 3)
	var rings: int = maxi(ceili(radius / 2.5), 1)
	var first: int = _vertices.size()
	for ring: int in rings + 1:
		for side: int in sides + 1:
			var angle: float = lerpf(from, to, float(side) / sides)
			var point: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius * ring / rings
			_ground_vertex(point.x, point.y, offset, color)
	for ring: int in rings:
		for side: int in sides:
			var a: int = first + ring * (sides + 1) + side
			var b: int = a + sides + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				_indices.append(index)


## A low wall along a line on the ground. Its visible side is on the left of the line.
func edge(line: PackedVector2Array, low: float, high: float, color: Color) -> void:
	for i: int in line.size() - 1:
		var steps: int = maxi(ceili(line[i].distance_to(line[i + 1]) / 2.0), 1)
		for step: int in steps:
			var a: Vector2 = line[i].lerp(line[i + 1], float(step) / steps)
			var b: Vector2 = line[i].lerp(line[i + 1], float(step + 1) / steps)
			quad(
				TownPlan.ground(a.x, a.y, low), TownPlan.ground(b.x, b.y, low),
				TownPlan.ground(b.x, b.y, high), TownPlan.ground(a.x, a.y, high), color
			)


## A gentle slope from the ground up to `high`, on the right of a closed line. Only for
## collision: it lets the player walk over a curb without a bump.
func ramp(line: PackedVector2Array, width: float, high: float) -> void:
	var count: int = line.size() - 1
	var outs: PackedVector2Array = []
	for i: int in count:
		var before: Vector2 = (line[i] - line[posmod(i - 1, count)]).normalized()
		var after: Vector2 = (line[(i + 1) % count] - line[i]).normalized()
		var out: Vector2 = (before + after).normalized()
		outs.append(Vector2(-out.y, out.x) * width / maxf(absf(out.dot(after)), 0.5))
	for i: int in count:
		var next: int = (i + 1) % count
		var steps: int = maxi(ceili(line[i].distance_to(line[next]) / 4.0), 1)
		for step: int in steps:
			var from: float = float(step) / steps
			var to: float = float(step + 1) / steps
			var a: Vector2 = line[i].lerp(line[next], from)
			var b: Vector2 = line[i].lerp(line[next], to)
			var low_a: Vector2 = a + outs[i].lerp(outs[next], from)
			var low_b: Vector2 = b + outs[i].lerp(outs[next], to)
			quad(
				TownPlan.ground(low_a.x, low_a.y), TownPlan.ground(low_b.x, low_b.y),
				TownPlan.ground(b.x, b.y, high), TownPlan.ground(a.x, a.y, high), Color.WHITE
			)


func is_empty() -> bool:
	return _vertices.is_empty()


func faces() -> PackedVector3Array:
	var found: PackedVector3Array = []
	for index: int in _indices:
		found.append(_vertices[index])
	return found


func build(material: Material = null) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material if material != null else MeshBuilder.shared_material())
	return mesh


func _ground_vertex(x: float, z: float, offset: float, color: Color) -> void:
	_vertices.append(TownPlan.ground(x, z, offset))
	_normals.append(TownPlan.normal(x, z))
	_colors.append(soft(color))
