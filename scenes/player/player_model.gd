class_name PlayerModel
extends Node3D
## The potato reporter's body, built from primitive meshes when it enters the tree, and its
## walk and idle animation. Faces -Z, feet at the origin. Jaromir's design (white potato,
## black top hat, stick limbs, phone), with a press card, a tie and an accent colour per player.

# PLACEHOLDER tuning values, to be set by the team.
@export var step_frequency: float = 2.2
@export var leg_swing_degrees: float = 40.0
@export var body_bob_height: float = 0.04
## Forward lean at full speed, in degrees.
@export var run_lean_degrees: float = 7.0
## Sideways lean into turns, in degrees at most.
@export var turn_lean_degrees: float = 12.0

## One colour per player for the hat band, tie and phone case, picked by player id so every
## client agrees. PLACEHOLDER colours until the team chooses them.
const ACCENTS: Array[Color] = [
	Color(0.86, 0.2, 0.2), Color(0.2, 0.45, 0.9), Color(0.25, 0.7, 0.3), Color(0.95, 0.6, 0.1),
	Color(0.6, 0.3, 0.8), Color(0.95, 0.85, 0.2), Color(0.15, 0.7, 0.7), Color(0.95, 0.45, 0.7),
]
const POTATO := Color(0.984, 0.984, 0.96)
const INK := Color(0.106, 0.106, 0.122)
const SCREEN := Color(0.56, 0.89, 1.0)
const HIP_HEIGHT: float = 0.47
## Half sizes of the potato; its centre sits this high above the hips.
const BODY_SIZE := Vector3(0.31, 0.41, 0.27)
const BODY_CENTER := Vector3(0, 0.37, 0)
const HAT_TILT: float = 0.14
const EYE_SIZE := Vector3(0.06, 0.09, 0.05)
## The phone arm: shoulder swing forward, turn inward, elbow bend (radians).
const PHONE_SHOULDER: float = 0.35
const PHONE_TURN: float = 0.4
const PHONE_ELBOW: float = 1.6

static var _materials: Dictionary[Color, StandardMaterial3D] = {}
static var _ball_mesh: SphereMesh
static var _potato_mesh: ArrayMesh

var _accent := ACCENTS[0]
var _walk_phase: float = 0.0
var _time: float = 0.0
var _last_yaw: float = 0.0
var _lean_side: float = 0.0
var _next_blink: float = 2.0

var _upper_body := Node3D.new()
var _potato: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []
var _hat := Node3D.new()
var _leg_left: Node3D
var _leg_right: Node3D
var _shoulder_left: Node3D
var _elbow_left: Node3D
var _shoulder_right: Node3D
var _elbow_right: Node3D
var _accent_parts: Array[MeshInstance3D] = []


func _ready() -> void:
	_build()
	_last_yaw = rotation.y


## Colours the hat band, tie and phone case.
func set_accent(color: Color) -> void:
	_accent = color
	for part: MeshInstance3D in _accent_parts:
		part.material_override = _material(color)


static func accent_for(player_id: int) -> Color:
	return ACCENTS[posmod(player_id, ACCENTS.size())]


## Called every physics tick by the player. speed_ratio is 0 standing still, 1 at full speed.
func animate(delta: float, speed_ratio: float) -> void:
	if delta <= 0.0:
		return
	_time += delta
	_walk_phase = fmod(_walk_phase + delta * step_frequency * TAU * speed_ratio, TAU)
	var swing: float = sin(_walk_phase) * deg_to_rad(leg_swing_degrees) * speed_ratio
	var idle: float = 1.0 - speed_ratio
	var breath: float = sin(_time * 2.4)

	_leg_left.rotation.x = swing
	_leg_right.rotation.x = -swing

	# Highest when the legs pass each other, lowest with the legs apart.
	_upper_body.position.y = HIP_HEIGHT + absf(cos(_walk_phase)) * body_bob_height * speed_ratio
	# Breathing: a slow squash and stretch while standing.
	var squash: float = 0.018 * breath * idle
	_potato.scale = Vector3(1.0 - squash * 0.5, 1.0 + squash, 1.0 - squash * 0.5)

	# Lean forward with speed and sideways into turns.
	var turn_rate: float = wrapf(rotation.y - _last_yaw, -PI, PI) / delta
	_last_yaw = rotation.y
	var lean_limit: float = deg_to_rad(turn_lean_degrees)
	var lean_target: float = clampf(turn_rate * 0.05, -lean_limit, lean_limit) * speed_ratio
	_lean_side = lerpf(_lean_side, lean_target, 1.0 - exp(-8.0 * delta))
	_upper_body.rotation = Vector3(
		-deg_to_rad(run_lean_degrees) * speed_ratio + 0.02 * breath * idle,
		0.06 * sin(_walk_phase) * speed_ratio,
		_lean_side,
	)

	# Free arm swings against its leg; the phone arm bobs a little.
	_shoulder_left.rotation = Vector3(-swing * 0.9 + 0.05 * breath * idle, 0, -0.2)
	_elbow_left.rotation.x = 0.25 + 0.3 * speed_ratio
	_shoulder_right.rotation.x = PHONE_SHOULDER + 0.06 * sin(_walk_phase * 2.0) * speed_ratio
	_hat.rotation = Vector3(
		0.03 * breath * idle + 0.06 * speed_ratio,
		0,
		HAT_TILT + 0.05 * sin(_walk_phase) * speed_ratio - _lean_side * 0.4,
	)
	_blink()


func _blink() -> void:
	var closing: bool = _time > _next_blink
	for eye: MeshInstance3D in _eyes:
		eye.scale.y = EYE_SIZE.y * (0.15 if closing else 1.0)
	if _time > _next_blink + 0.12:
		_next_blink = _time + randf_range(2.5, 5.0)


func _build() -> void:
	_leg_left = _build_leg(-0.12)
	_leg_right = _build_leg(0.12)

	_upper_body.position.y = HIP_HEIGHT
	add_child(_upper_body)
	_potato = _mesh(_potato_shape(), _upper_body, BODY_CENTER, POTATO)

	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = _ball(_upper_body, Vector3(side * 0.09, 0.53, -0.245), EYE_SIZE, INK)
		_eyes.append(eye)
		var shine: MeshInstance3D = _ball(eye, Vector3(0.12, 0.2, -0.45), Vector3(0.35, 0.25, 0.3), Color.WHITE)
		shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_build_tie()
	_build_hat()
	_shoulder_left = _build_arm(-1.0)
	_shoulder_right = _build_arm(1.0)
	_elbow_left = _shoulder_left.get_child(1)
	_elbow_right = _shoulder_right.get_child(1)
	_shoulder_right.rotation = Vector3(PHONE_SHOULDER, PHONE_TURN, 0.1)
	_elbow_right.rotation.x = PHONE_ELBOW
	_build_phone(_elbow_right)
	set_accent(_accent)


func _build_leg(x: float) -> Node3D:
	var hip := Node3D.new()
	hip.position = Vector3(x, HIP_HEIGHT, 0)
	add_child(hip)
	_mesh(_capsule(0.035, 0.47), hip, Vector3(0, -0.22, 0), INK)
	_ball(hip, Vector3(0, -0.43, -0.045), Vector3(0.13, 0.08, 0.22), INK)
	return hip


## Shoulder pivot > upper arm, elbow pivot > forearm, hand. Positive x swings forward.
func _build_arm(side: float) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.position = Vector3(side * 0.29, 0.4, -0.02)
	_upper_body.add_child(shoulder)
	_mesh(_capsule(0.028, 0.22), shoulder, Vector3(0, -0.095, 0), INK)
	var elbow := Node3D.new()
	elbow.position = Vector3(0, -0.19, 0)
	shoulder.add_child(elbow)
	_mesh(_capsule(0.026, 0.22), elbow, Vector3(0, -0.1, 0), INK)
	_ball(elbow, Vector3(0, -0.2, 0), Vector3(0.085, 0.085, 0.085), INK)
	return shoulder


func _build_tie() -> void:
	# Follows the front of the potato down from just under the eyes.
	var knot: MeshInstance3D = _ball(_upper_body, Vector3(0, 0.38, -0.285), Vector3(0.08, 0.065, 0.05), _accent)
	var blade: MeshInstance3D = _mesh(_box(Vector3(0.075, 0.2, 0.02)), _upper_body, Vector3(0, 0.265, -0.275), _accent)
	blade.rotation.x = -0.19
	var tip: MeshInstance3D = _mesh(_box(Vector3(0.053, 0.053, 0.02)), _upper_body, Vector3(0, 0.165, -0.256), _accent)
	tip.rotation = Vector3(-0.19, 0, PI / 4)
	_accent_parts.append_array([knot, blade, tip])


func _build_hat() -> void:
	_hat.position = Vector3(0.01, 0.73, 0)
	_hat.rotation.z = HAT_TILT
	_upper_body.add_child(_hat)
	_mesh(_cylinder(0.27, 0.27, 0.03), _hat, Vector3.ZERO, INK)
	_mesh(_cylinder(0.17, 0.18, 0.32), _hat, Vector3(0, 0.16, 0), INK)
	_accent_parts.append(_mesh(_cylinder(0.183, 0.184, 0.06), _hat, Vector3(0, 0.05, 0), _accent))
	# Press card tucked into the band, front right.
	var card: MeshInstance3D = _mesh(_box(Vector3(0.12, 0.075, 0.006)), _hat, Vector3(0.105, 0.1, -0.152), Color.WHITE)
	card.rotation = Vector3(0, deg_to_rad(-35.0), 0.18)
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label := Label3D.new()
	label.text = "PRESS"
	label.font_size = 32
	label.pixel_size = 0.0011
	label.outline_size = 0
	label.modulate = INK
	label.double_sided = false
	label.position = Vector3(0, 0, -0.0035)
	label.rotation.y = PI
	card.add_child(label)


## Held upright in front of the chest: screen towards the potato's eyes, lens forward.
func _build_phone(elbow: Node3D) -> void:
	var phone := Node3D.new()
	phone.position = Vector3(0, -0.21, -0.02)
	# Undo the arm's bend so the phone stands up, then tip its top back towards the eyes.
	phone.rotation.x = -(PHONE_SHOULDER + PHONE_ELBOW) - 0.4
	elbow.add_child(phone)
	var case: MeshInstance3D = _mesh(_box(Vector3(0.11, 0.19, 0.022)), phone, Vector3(0, 0.07, 0), _accent)
	_accent_parts.append(case)
	var screen: MeshInstance3D = _mesh(_box(Vector3(0.094, 0.165, 0.004)), phone, Vector3(0, 0.07, 0.012), SCREEN)
	screen.material_override = _screen_material()
	var lens: MeshInstance3D = _mesh(_cylinder(0.018, 0.018, 0.01), phone, Vector3(-0.03, 0.135, -0.013), INK)
	lens.rotation.x = PI / 2


func _mesh(mesh: Mesh, parent: Node3D, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = _material(color)
	parent.add_child(node)
	return node


func _ball(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	if _ball_mesh == null:
		_ball_mesh = SphereMesh.new()
		_ball_mesh.radius = 0.5
		_ball_mesh.height = 1.0
		_ball_mesh.radial_segments = 16
		_ball_mesh.rings = 8
	var node: MeshInstance3D = _mesh(_ball_mesh, parent, at, color)
	node.scale = size
	return node


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 2
	return mesh


static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 28
	mesh.rings = 1
	return mesh


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


## A smooth egg with a few gentle bumps, so it reads as a potato.
static func _potato_shape() -> ArrayMesh:
	if _potato_mesh != null:
		return _potato_mesh
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	var arrays: Array = sphere.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i: int in vertices.size():
		var d: Vector3 = vertices[i].normalized()
		var bump: float = 1.0 + 0.035 * sin(3.1 * d.x + 1.3) * sin(2.7 * d.y + 0.4) \
			+ 0.025 * sin(4.3 * d.z + 2.1 * d.x)
		# A little wider at the bottom than at the top.
		var taper: float = 1.0 - 0.06 * d.y
		vertices[i] = Vector3(d.x * taper, d.y, d.z * taper) * bump * BODY_SIZE
		normals[i] = (normals[i] / BODY_SIZE).normalized()
	var mesh_arrays: Array = []
	mesh_arrays.resize(Mesh.ARRAY_MAX)
	mesh_arrays[Mesh.ARRAY_VERTEX] = vertices
	mesh_arrays[Mesh.ARRAY_NORMAL] = normals
	mesh_arrays[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	_potato_mesh = ArrayMesh.new()
	_potato_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh_arrays)
	return _potato_mesh


## Matte, no shine: the same settings as the original model's materials.
static func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_materials[color] = material
	return _materials[color]


static func _screen_material() -> StandardMaterial3D:
	var material: StandardMaterial3D = _material(SCREEN).duplicate()
	material.emission_enabled = true
	material.emission = SCREEN
	material.emission_energy_multiplier = 0.8
	return material
