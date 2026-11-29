class_name MeshBuilder
extends RefCounted
## Merges simple rounded shapes into one vertex-coloured mesh, so a figure part is one draw call.
## Colours are given as normal colours and muted to the game's style here.

## Boxes thinner than this keep sharp edges, nobody would see the difference.
const MIN_ROUNDED: float = 0.07
const MAX_CORNER: float = 0.16
const LOFT_SIDES: int = 10

static var _material: StandardMaterial3D
static var _see_through: StandardMaterial3D
static var _tinted: Dictionary[Color, StandardMaterial3D] = {}

var _vertices: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _colors: PackedColorArray = []
var _indices: PackedInt32Array = []


static func shared_material() -> StandardMaterial3D:
	if _material == null:
		_material = _make_material(Color.WHITE)
	return _material


static func see_through_material() -> StandardMaterial3D:
	if _see_through == null:
		_see_through = _make_material(Color(1.0, 1.0, 1.0, 0.55))
		_see_through.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return _see_through


## Same look as the shared material, multiplied by a colour.
static func tinted_material(tint: Color) -> StandardMaterial3D:
	if not _tinted.has(tint):
		_tinted[tint] = _make_material(tint)
	return _tinted[tint]


static func _make_material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	ArtStyle.make_flat(material)
	return material


## A box with rounded edges.
func box(center: Vector3, size: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> MeshBuilder:
	var thinnest: float = minf(size.x, minf(size.y, size.z))
	if thinnest >= MIN_ROUNDED:
		return _rounded_box(center, size, minf(thinnest * 0.32, MAX_CORNER), color, turn)
	var shape := BoxMesh.new()
	shape.size = size
	return _append(shape, center, color, turn, Vector3.ONE)


## A box whose top is smaller (or shifted): top and bottom are sizes in X and Z.
func wedge(
	center: Vector3, bottom: Vector2, top: Vector2, height: float, shift: float, color: Color
) -> MeshBuilder:
	var soft: Color = ArtStyle.soften(color)
	var low: float = center.y - height * 0.5
	var corners: Array[Vector2] = [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
	for i: int in 4:
		var a: Vector2 = corners[i] * 0.5
		var b: Vector2 = corners[(i + 1) % 4] * 0.5
		var first: int = _vertices.size()
		var points: Array[Vector3] = [
			Vector3(center.x + a.x * bottom.x, low, center.z + a.y * bottom.y),
			Vector3(center.x + b.x * bottom.x, low, center.z + b.y * bottom.y),
			Vector3(center.x + b.x * top.x, low + height, center.z + b.y * top.y + shift),
			Vector3(center.x + a.x * top.x, low + height, center.z + a.y * top.y + shift),
		]
		var normal: Vector3 = (points[1] - points[0]).cross(points[3] - points[0]).normalized()
		for point: Vector3 in points:
			_vertices.append(point)
			_normals.append(normal)
			_colors.append(soft)
		for index: int in [0, 3, 2, 0, 2, 1]:
			_indices.append(first + index)
	return self


func ball(center: Vector3, size: Vector3, color: Color) -> MeshBuilder:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	var is_big: bool = maxf(size.x, maxf(size.y, size.z)) > 0.5
	shape.radial_segments = 20 if is_big else 10
	shape.rings = 10 if is_big else 5
	return _append(shape, center, color, Vector3.ZERO, size)


func tube(
	center: Vector3, bottom: float, top: float, height: float, color: Color,
	turn: Vector3 = Vector3.ZERO
) -> MeshBuilder:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = 20 if maxf(bottom, top) > 0.3 else 10
	shape.rings = 0
	return _append(shape, center, color, turn, Vector3.ONE)


## A smooth upright body through elliptical slices, from bottom to top.
## Each slice is (height, half width, half depth). Slices without width close the shape.
func loft(slices: PackedVector3Array, color: Color, center: Vector3 = Vector3.ZERO) -> MeshBuilder:
	var soft: Color = ArtStyle.soften(color)
	var first: int = _vertices.size()
	for i: int in slices.size():
		var slice: Vector3 = slices[i]
		var below: Vector3 = slices[maxi(i - 1, 0)]
		var above: Vector3 = slices[mini(i + 1, slices.size() - 1)]
		var rise: float = maxf(above.x - below.x, 0.0001)
		var widening: float = (above.y + above.z - below.y - below.z) * 0.5 / rise
		for side: int in LOFT_SIDES + 1:
			var angle: float = TAU * side / LOFT_SIDES
			var out := Vector3(sin(angle), 0.0, cos(angle))
			_vertices.append(center + Vector3(out.x * slice.y, slice.x, out.z * slice.z))
			_normals.append(Vector3(out.x, -widening, out.z).normalized())
			_colors.append(soft)
	_stitch(first, slices.size(), LOFT_SIDES + 1)
	return self


func build() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, shared_material())
	return mesh


func _append(
	shape: PrimitiveMesh, center: Vector3, color: Color, turn: Vector3, size: Vector3
) -> MeshBuilder:
	var arrays: Array = shape.get_mesh_arrays()
	var soft: Color = ArtStyle.soften(color)
	var basis := Basis.from_euler(turn)
	var first: int = _vertices.size()
	for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		_vertices.append(basis * (vertex * size) + center)
		_colors.append(soft)
	for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
		_normals.append((basis * (normal / size)).normalized())
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		_indices.append(first + index)
	return self


## Each of the eight corners is reduced to its three outermost points, shaded smoothly.
func _rounded_box(
	center: Vector3, size: Vector3, corner: float, color: Color, turn: Vector3
) -> MeshBuilder:
	var basis := Basis.from_euler(turn)
	var inner: Vector3 = size * 0.5 - Vector3.ONE * corner
	var soft: Color = ArtStyle.soften(color)
	var first: int = _vertices.size()
	for row: int in 4:
		for column: int in 9:
			# Two columns per corner: where it meets one side, and where it meets the next.
			@warning_ignore("integer_division")
			var quarter: int = (column / 2) % 4
			var angle: float = (quarter + column % 2) * PI / 2.0
			var middle: float = (quarter + 0.5) * PI / 2.0
			var half: float = -1.0 if row < 2 else 1.0
			var out := Vector3(sin(angle), 0.0, cos(angle))
			if row == 0 or row == 3:
				out = Vector3(0.0, half, 0.0)
			var offset := Vector3(signf(sin(middle)), half, signf(cos(middle)))
			_vertices.append(basis * (offset * inner + out * corner) + center)
			_normals.append(basis * out)
			_colors.append(soft)
	_stitch(first, 4, 9)
	var top: int = first + 3 * 9
	for index: int in [0, 4, 2, 0, 6, 4]:
		_indices.append(top + index)
	for index: int in [0, 2, 4, 0, 4, 6]:
		_indices.append(first + index)
	return self


## Connects rows of vertices (bottom to top) into a skin. Godot's front faces wind clockwise.
func _stitch(first: int, rows: int, columns: int) -> void:
	for row: int in rows - 1:
		for column: int in columns - 1:
			var a: int = first + row * columns + column
			var b: int = a + columns
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				_indices.append(index)
