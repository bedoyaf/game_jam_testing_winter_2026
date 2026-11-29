class_name CrowdShadows
extends MultiMeshInstance3D
## A soft round shadow under every agent, all in one draw call, so nobody seems to float.

const LIFT: float = 0.06
const CAPACITY: int = 260
const RANGE: float = 60.0

static var _disc: ArrayMesh
static var _shadow_material: StandardMaterial3D


static func disc_mesh() -> ArrayMesh:
	if _disc == null:
		var vertices := PackedVector3Array([Vector3.ZERO])
		var colors := PackedColorArray([Color(0.1, 0.1, 0.16, 0.34)])
		var indices := PackedInt32Array()
		const SIDES: int = 16
		for ring: int in 2:
			for i: int in SIDES:
				var angle: float = TAU * i / SIDES
				vertices.append(Vector3(cos(angle), 0, sin(angle)) * (0.6 if ring == 0 else 1.0))
				colors.append(Color(0.1, 0.1, 0.16, 0.3 if ring == 0 else 0.0))
		for i: int in SIDES:
			var next: int = (i + 1) % SIDES
			var inner: int = 1 + i
			var outer: int = 1 + SIDES + i
			indices.append_array([0, inner, 1 + next])
			indices.append_array([inner, outer, 1 + next, outer, 1 + SIDES + next, 1 + next])
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		_disc = ArrayMesh.new()
		_disc.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _disc


static func material() -> StandardMaterial3D:
	if _shadow_material == null:
		_shadow_material = StandardMaterial3D.new()
		_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_material.vertex_color_use_as_albedo = true
		_shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shadow_material.set_meta(ArtStyle.STYLED, true)
	return _shadow_material


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = disc_mesh()
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	material_override = material()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shadows are everywhere; never cull them as a whole.
	custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 80, 400))


func update(agents: Array[CityAgent], layout: CityLayout) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var shown: int = 0
	for agent: CityAgent in agents:
		if shown >= CAPACITY:
			break
		if agent.action_name == Figure.HIDDEN or agent.definition.flies:
			continue
		var at: Vector3 = agent.position
		if at.distance_squared_to(camera.global_position) > RANGE * RANGE:
			continue
		at.y = (0.15 if at.y > 0.1 else 0.0) + LIFT
		var up: Vector3 = layout.ground_normal.call(at.x, at.z)
		var basis := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, agent.rotation.y)
		multimesh.set_instance_transform(
			shown, Transform3D(basis.scaled_local(agent.shadow_size()), layout.on_land(at))
		)
		shown += 1
	multimesh.visible_instance_count = shown
