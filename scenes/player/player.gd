class_name Player
extends CharacterBody3D
## Third-person player: the potato journalist.
## Moves relative to the camera, turns the model toward the movement direction,
## and animates the legs procedurally (no AnimationPlayer). The model faces -Z.

## Only the local player reads input and owns the active camera. Set to false
## for copies of other players (multiplayer authority is a team decision).
@export var is_local_player: bool = true
# PLACEHOLDER tuning values, to be set by the team.
@export var move_speed: float = 5.0
@export var acceleration: float = 30.0
@export var turn_speed: float = 12.0
## Highest ledge the player walks up without jumping (curbs are 0.15 m).
@export var max_step_height: float = 0.3
@export var mouse_sensitivity: float = 0.003
@export_range(-89.0, 0.0) var min_pitch_degrees: float = -60.0
@export_range(0.0, 89.0) var max_pitch_degrees: float = 25.0
@export var step_frequency: float = 2.2
@export var leg_swing_degrees: float = 40.0
@export var body_bob_height: float = 0.04

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _walk_phase: float = 0.0

@onready var _model: Node3D = $Model
@onready var _upper_body: Node3D = $Model/UpperBody
@onready var _leg_left: Node3D = $Model/LegLeft
@onready var _leg_right: Node3D = $Model/LegRight
@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D


func _ready() -> void:
	_add_default_input_actions()
	_spring_arm.add_excluded_object(get_rid())
	_camera.current = is_local_player
	set_process_unhandled_input(is_local_player)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		# Browsers only allow pointer lock after a click.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_camera_pivot.rotation.y -= motion.relative.x * mouse_sensitivity
		_spring_arm.rotation.x = clampf(_spring_arm.rotation.x - motion.relative.y * mouse_sensitivity,
				deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees))


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var direction := Vector3.ZERO
	if is_local_player:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		direction = Basis(Vector3.UP, _camera_pivot.rotation.y) * Vector3(input.x, 0.0, input.y)

	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(direction * move_speed, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	if is_on_floor() and is_on_wall():
		_try_step_up(horizontal * delta, horizontal)

	if direction.length_squared() > 0.01:
		var target_yaw := atan2(-direction.x, -direction.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))
	_animate_walk(delta)


## Climbs low ledges such as the 15 cm curbs, which a capsule can't get onto by
## itself: lift, move forward, then drop onto the ledge if it's walkable floor.
func _try_step_up(motion: Vector3, horizontal_velocity: Vector3) -> void:
	if motion.length_squared() < 0.000001:
		return
	var lift := Vector3.UP * max_step_height
	var start := global_transform
	if test_move(start, lift):
		return
	var raised := start.translated(lift)
	if test_move(raised, motion):
		return
	var ahead := raised.translated(motion)
	var landing := KinematicCollision3D.new()
	if not test_move(ahead, -lift, landing):
		return
	if landing.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return
	global_position = ahead.origin + landing.get_travel()
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z


func _animate_walk(delta: float) -> void:
	var speed_ratio := clampf(Vector2(velocity.x, velocity.z).length() / move_speed, 0.0, 1.0)
	_walk_phase = fmod(_walk_phase + delta * step_frequency * TAU * speed_ratio, TAU)
	var swing := sin(_walk_phase) * deg_to_rad(leg_swing_degrees) * speed_ratio
	_leg_left.rotation.x = swing
	_leg_right.rotation.x = -swing
	_upper_body.position.y = absf(sin(_walk_phase)) * body_bob_height * speed_ratio


## Default controls (PLACEHOLDER until the team decides controls). Actions that
## already exist in Project Settings > Input Map are left untouched.
func _add_default_input_actions() -> void:
	var defaults := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
	}
	for action: String in defaults:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode: Key in defaults[action]:
			var key_event := InputEventKey.new()
			key_event.physical_keycode = keycode
			InputMap.action_add_event(action, key_event)
