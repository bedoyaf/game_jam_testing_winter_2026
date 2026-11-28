class_name MeshBuilder
extends RefCounted
## Merges simple shapes into one vertex-coloured mesh, so a figure part is one draw call.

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
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return material


func box(center: Vector3, size: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> MeshBuilder:
	var shape := BoxMesh.new()
	shape.size = size
	return _append(shape, center, color, turn, Vector3.ONE)


func ball(center: Vector3, size: Vector3, color: Color) -> MeshBuilder:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 8
	shape.rings = 4
	return _append(shape, center, color, Vector3.ZERO, size)


func tube(
	center: Vector3, bottom: float, top: float, height: float, color: Color,
	turn: Vector3 = Vector3.ZERO
) -> MeshBuilder:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = 8
	shape.rings = 0
	return _append(shape, center, color, turn, Vector3.ONE)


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
	var basis := Basis.from_euler(turn)
	var first: int = _vertices.size()
	for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		_vertices.append(basis * (vertex * size) + center)
		_colors.append(color)
	for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
		_normals.append((basis * (normal / size)).normalized())
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		_indices.append(first + index)
	return self
