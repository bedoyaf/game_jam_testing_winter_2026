class_name Figure
extends Node3D
## The visible body of an agent. Shows `action`, worn extras and a tint.

const VISIBLE_RANGE: float = 110.0
## Beyond this distance poses update only every few frames.
const DETAIL_RANGE: float = 45.0
const HIDDEN: StringName = &"hidden"
## Every pose. The position in this list is what goes over the network.
const POSES: Array[StringName] = [
	&"idle", &"walk", &"run", &"fly", &"downed", &"launched", &"flail", &"clench", &"squat",
	&"puke", &"knock", &"cower", &"shock", &"flex", &"twerk", &"tpose", &"point", &"kick", &"pee",
	&"selfie", &"kneel", &"cry", &"punch", &"cheer", &"laugh", &"preach", &"sit", &"spin",
	&"dance", &"push", &"stare", &"hump", &"scream", &"peck", &"bounce", &"swerve", &"shake",
	&"shake_no", &"tipped", &"hidden",
]

var action: StringName = &"idle"

var _look: FigureLook
var _salt: int
var _time: float = 0.0
var _rig := Node3D.new()
var _body: MeshInstance3D
var _arm_l: MeshInstance3D
var _arm_r: MeshInstance3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D
var _extras: Dictionary[StringName, MeshInstance3D] = {}
var _tint: Color = Color.WHITE


func setup(look: FigureLook, agent_id: int) -> void:
	_look = look
	_salt = agent_id
	_time = agent_id * 0.37
	scale = look.scale
	add_child(_rig)
	match look.body:
		FigureLook.Body.PERSON:
			_build_person()
		FigureLook.Body.FOUR_LEGS:
			_build_animal()
		FigureLook.Body.BIRD:
			_build_bird()
		FigureLook.Body.VEHICLE:
			var paint: Color = FigureMeshes.resolve(look.top, FigureMeshes.TOPS, _salt)
			_body = _part(FigureMeshes.vehicle(paint, paint.darkened(0.15)), _rig, Vector3.ZERO)
			_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		FigureLook.Body.THING:
			_body = _part(PropLibrary.mesh(look.thing), _rig, Vector3.ZERO)
	for extra: StringName in look.extras:
		add_extra(extra)


func add_extra(kind: StringName) -> void:
	if _extras.has(kind):
		return
	var slot: PropLibrary.Slot = PropLibrary.slot_of(kind)
	var node: MeshInstance3D
	if slot == PropLibrary.Slot.HAND and _arm_r != null:
		node = _part(PropLibrary.mesh(kind), _arm_r, Vector3(0, -0.56, 0))
	elif slot == PropLibrary.Slot.BODY:
		node = _part(PropLibrary.mesh(kind), _body, Vector3.ZERO)
	else:
		node = _part(PropLibrary.mesh(kind), _rig, Vector3.ZERO)
	_extras[kind] = node
	if kind == &"underpants":
		_set_leg_mesh(true)


func remove_extra(kind: StringName) -> void:
	if not _extras.has(kind) or _look.extras.has(kind):
		return
	_extras[kind].queue_free()
	_extras.erase(kind)
	if kind == &"underpants":
		_set_leg_mesh(false)


## Colours the whole figure, e.g. after a sewage shower. White = normal.
func set_tint(tint: Color) -> void:
	_tint = tint
	for node: MeshInstance3D in [_body, _arm_l, _arm_r, _leg_l, _leg_r]:
		if node != null:
			node.material_override = (
				null if tint == Color.WHITE else MeshBuilder.tinted_material(tint)
			)


func _process(delta: float) -> void:
	_time += delta
	visible = action != HIDDEN
	if not visible:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		var far: bool = camera.global_position.distance_to(global_position) > DETAIL_RANGE
		if far and (Engine.get_process_frames() + _salt) % 4 != 0:
			return
	_reset_pose()
	match _look.body:
		FigureLook.Body.PERSON:
			_pose_person()
		FigureLook.Body.FOUR_LEGS:
			_pose_animal()
		FigureLook.Body.BIRD:
			_pose_bird()
		_:
			_pose_thing()


func _build_person() -> void:
	var skin: Color = FigureMeshes.resolve(_look.skin, FigureMeshes.SKINS, _salt * 7 + 1)
	var top: Color = FigureMeshes.resolve(_look.top, FigureMeshes.TOPS, _salt * 11 + 2)
	var hair: Color = FigureMeshes.resolve(_look.hair, FigureMeshes.HAIRS, _salt * 13 + 3)
	var hips := Vector3(0, FigureMeshes.HIP_HEIGHT, 0)
	var thick: float = _look.arm_thickness
	_body = _part(FigureMeshes.person_body(skin, top, hair, thick), _rig, hips)
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var shoulder: float = 0.19 + 0.09 * thick
	var arm_mesh: Mesh = FigureMeshes.arm(skin, top, thick)
	_arm_l = _part(arm_mesh, _body, Vector3(-shoulder, 0.56, 0))
	_arm_r = _part(arm_mesh, _body, Vector3(shoulder, 0.56, 0))
	_leg_l = _part(null, _rig, hips + Vector3(-0.1, 0, 0))
	_leg_r = _part(null, _rig, hips + Vector3(0.1, 0, 0))
	_set_leg_mesh(false)


func _set_leg_mesh(bare: bool) -> void:
	if _look.body != FigureLook.Body.PERSON:
		return
	var color: Color = FigureMeshes.resolve(_look.bottom, FigureMeshes.BOTTOMS, _salt * 17 + 4)
	if bare:
		color = FigureMeshes.resolve(_look.skin, FigureMeshes.SKINS, _salt * 7 + 1)
	var leg_mesh: Mesh = FigureMeshes.leg(color, Color(0.15, 0.12, 0.12))
	_leg_l.mesh = leg_mesh
	_leg_r.mesh = leg_mesh


func _build_animal() -> void:
	_body = _part(FigureMeshes.animal_body(_look.top, _look.bottom), _rig, Vector3(0, 0.44, 0))
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_leg_l = _part(FigureMeshes.animal_legs(_look.top, true), _rig, Vector3(0, 0.46, 0))
	_leg_r = _part(FigureMeshes.animal_legs(_look.top, false), _rig, Vector3(0, 0.46, 0))


func _build_bird() -> void:
	_body = _part(FigureMeshes.bird_body(_look.top, _look.bottom), _rig, Vector3.ZERO)
	_arm_l = _part(FigureMeshes.wing(_look.top, -1.0), _body, Vector3(-0.12, 0.36, 0))
	_arm_r = _part(FigureMeshes.wing(_look.top, 1.0), _body, Vector3(0.12, 0.36, 0))


func _part(mesh: Mesh, parent: Node3D, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.visibility_range_end = VISIBLE_RANGE
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _reset_pose() -> void:
	_rig.transform = Transform3D.IDENTITY
	for node: MeshInstance3D in [_body, _arm_l, _arm_r, _leg_l, _leg_r]:
		if node != null:
			node.rotation = Vector3.ZERO
	if _look.body == FigureLook.Body.PERSON:
		_body.position.y = FigureMeshes.HIP_HEIGHT


## Arms and legs: positive x swings forward. Outward is -z for left, +z for right.
func _arms(forward: float, outward: float) -> void:
	_arm_l.rotation = Vector3(forward, 0, -outward)
	_arm_r.rotation = Vector3(forward, 0, outward)


func _stride(rate: float, amount: float) -> void:
	var swing: float = sin(_time * rate) * amount
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_l.rotation.x = -swing
	_arm_r.rotation.x = swing


func _crouch(depth: float, lean: float) -> void:
	_rig.position.y = -depth
	_leg_l.rotation.x = depth * 2.2
	_leg_r.rotation.x = depth * 2.2
	_body.rotation.x = lean


func _pose_person() -> void:
	var fast: float = sin(_time * 18.0)
	var slow: float = sin(_time * 5.0)
	match action:
		&"idle":
			_arms(0.05 * slow, 0.05)
		&"walk":
			_stride(7.0, 0.5)
		&"run":
			_stride(13.0, 0.95)
			_body.rotation.x = -0.2
		&"flail":
			_stride(14.0, 0.95)
			_arms(0.0, 2.6 + 0.4 * fast)
		&"downed":
			_rig.rotation.x = PI / 2
			_rig.position.y = 0.18
			_arms(0.0, 1.3)
			_leg_l.rotation.z = -0.35
			_leg_r.rotation.z = 0.35
		&"launched":
			_rig.position.y = 0.6
			_rig.rotation = Vector3(_time * 9.0, _time * 3.0, 0)
			_arms(0.5 * fast, 2.0)
		&"clench":
			_stride(20.0, 0.35)
			_arms(-0.9, -0.25)
			_body.rotation.x = -0.35 + 0.04 * fast
		&"squat":
			_crouch(0.4, -0.45 + 0.04 * fast)
			_arms(1.2, 0.2)
		&"puke":
			_body.rotation.x = -0.9 + 0.12 * fast
			_arms(0.5, 0.2)
		&"knock":
			_arm_r.rotation.x = 1.6 + 0.4 * fast
			_crouch(0.12, -0.1)
		&"cower":
			_crouch(0.3, -0.6)
			_arms(2.6, 0.2)
		&"shock":
			_arms(2.3, 0.5)
		&"flex":
			_arms(0.0, 1.9 + 0.5 * slow)
			_body.rotation.z = 0.12 * slow
		&"twerk":
			_crouch(0.28, -0.85)
			_body.rotation.x += 0.35 * sin(_time * 22.0)
			_arms(1.0, 0.2)
		&"tpose":
			_arms(0.0, PI / 2)
		&"point":
			_arm_r.rotation.x = PI / 2
		&"kick":
			_leg_r.rotation.x = 0.7 + 0.6 * fast
			_arms(0.0, 0.9)
		&"pee":
			_body.rotation.x = 0.15
			_arms(0.6, -0.25)
		&"selfie":
			_arm_r.rotation = Vector3(2.0, 0, 0.1)
			_body.rotation.z = 0.1 * slow
		&"kneel":
			_crouch(0.36, 0.0)
			_leg_r.rotation.x = -1.2
			_arms(1.3, 0.0)
		&"cry":
			_crouch(0.36, -0.7 + 0.08 * fast)
			_arms(2.2, -0.3)
		&"punch":
			_arm_l.rotation.x = 1.5 + 0.7 * fast
			_arm_r.rotation.x = 1.5 - 0.7 * fast
			_rig.position.z = 0.15 * fast
		&"cheer":
			_rig.position.y = 0.18 * absf(sin(_time * 8.0))
			_arms(0.0, 2.7 + 0.2 * fast)
		&"laugh":
			_body.rotation.x = 0.2 + 0.1 * fast
			_arms(0.8, -0.1)
		&"preach":
			_rig.position.y = 0.4
			_arm_r.rotation = Vector3(2.9, 0, 0.1 + 0.1 * slow)
			_arm_l.rotation = Vector3(0.8 + 0.6 * slow, 0, -0.5)
		&"sit":
			_rig.position.y = -0.35
			_leg_l.rotation.x = 1.45
			_leg_r.rotation.x = 1.45
			_arms(0.9, 0.1)
		&"spin":
			_rig.rotation.y = _time * 7.0
			_arms(0.0, 1.0)
		&"dance":
			_rig.position.y = 0.12 * absf(sin(_time * 9.0))
			_body.rotation.z = 0.25 * sin(_time * 9.0)
			_arms(1.0 + 0.8 * sin(_time * 9.0), 0.6)
		&"push":
			_stride(8.0, 0.5)
			_arms(1.4, 0.0)
		&"stare":
			_body.rotation.x = 0.06


func _pose_animal() -> void:
	var fast: float = sin(_time * 18.0)
	match action:
		&"walk", &"run":
			var rate: float = 8.0 if action == &"walk" else 16.0
			_leg_l.rotation.x = 0.5 * sin(_time * rate)
			_leg_r.rotation.x = -0.5 * sin(_time * rate)
			_rig.position.y = 0.05 * absf(sin(_time * rate))
		&"hump":
			_rig.rotation.x = 0.75
			_rig.position = Vector3(0, 0.25, 0.1 + 0.14 * fast)
		&"sit":
			_rig.rotation.x = 0.6
			_rig.position.y = 0.1
		&"downed":
			_rig.rotation.z = PI / 2
			_rig.position.y = 0.2
		&"launched":
			_rig.rotation = Vector3(_time * 9.0, 0, _time * 4.0)
		&"scream":
			_rig.rotation.x = 0.2 + 0.1 * fast


func _pose_bird() -> void:
	var fast: float = sin(_time * 18.0)
	_arm_l.rotation.z = 1.3
	_arm_r.rotation.z = -1.3
	match action:
		&"walk":
			_body.rotation.x = -0.1 + 0.1 * fast
		&"run":
			_body.rotation.x = -0.45
			_arm_l.rotation.z = 0.3 * fast
			_arm_r.rotation.z = -0.3 * fast
		&"fly":
			_arm_l.rotation.z = 0.7 * fast
			_arm_r.rotation.z = -0.7 * fast
		&"peck":
			_body.rotation.x = -0.5 - 0.4 * fast
		&"scream":
			_body.rotation.x = 0.35
			_arm_l.rotation.z = -0.3 + 0.3 * fast
			_arm_r.rotation.z = 0.3 - 0.3 * fast
		&"downed":
			_rig.rotation.x = PI
			_rig.position.y = 0.4
		&"launched":
			_rig.rotation.x = _time * 12.0


func _pose_thing() -> void:
	match action:
		&"bounce":
			_rig.position.y = 0.45 * absf(sin(_time * 10.0))
			_rig.rotation.z = 0.12 * sin(_time * 10.0)
		&"swerve":
			_rig.rotation.y = 0.45 * sin(_time * 6.0)
			_rig.rotation.z = 0.12 * sin(_time * 6.0)
		&"shake":
			_rig.rotation.z = 0.1 * sin(_time * 24.0)
		&"shake_no":
			_rig.rotation.y = 0.7 * sin(_time * 8.0)
		&"tipped":
			_rig.rotation.x = -PI / 2
			_rig.position.y = 0.6
