class_name NetPlayer
extends Player
## The player (scenes/player/player.gd) shared over Photon. Only its owner moves it;
## the FusionSharedReplicator sends position and velocity to everyone else.

signal knocked_over

## Own body and name tags, so the player's own photo camera can leave them out.
const HIDDEN_FROM_PHOTOS_LAYER: int = 20
## Remote players are drawn this far in the past, so there are always two updates to move between.
## Photon sends about 11 updates a second; this must stay above that gap (~0.09 s).
const INTERPOLATION_DELAY: float = 0.12
## A jump bigger than this between two updates is a teleport (e.g. spawning): don't slide.
const TELEPORT_DISTANCE: float = 3.0
## Updates older than this are dropped.
const BUFFER_SECONDS: float = 1.0

## How a knocked-over player spends the time: flying, lying, and getting up again.
const TUMBLE_SECONDS: float = 0.75
const GET_UP_SECONDS: float = 0.45
const LIE_HEIGHT: float = 0.32
const ACTION_SPRINT: StringName = &"sprint"

# PLACEHOLDER tuning values, to be set by the team.
@export_group("Sprint")
@export var sprint_speed: float = 8.5
## Seconds of sprinting with full stamina, and seconds to get it all back.
@export var stamina_seconds: float = 4.0
@export var recover_seconds: float = 6.0
## Wait this long after sprinting before stamina comes back.
@export var recover_delay: float = 0.8
## After running out, stamina must come back to this much before sprinting again.
@export_range(0.0, 1.0) var exhausted_until: float = 0.35
@export_group("Knocked over")
@export var stun_seconds: float = 3.0
## Can't be knocked over again for this long after getting up.
@export var safe_seconds: float = 2.0

var display_name: String = "": set = _set_display_name
## 0 = none left, 1 = full.
var stamina: float = 1.0
var is_exhausted: bool = false
## Set by Game while looking through the phone.
var sprint_allowed: bool = true
## Set false while a menu is open.
var controls_enabled: bool = true

## Photon's own smoothing is off for this node (root_interpolation_mode = None in the scene):
## the body sits at the latest update and the model and name tag are drawn between updates.
## Each entry: position in xyz, local arrival time in w.
var _updates: Array[Vector4] = []
var _clock: float = 0.0
var _model_base: Vector3
var _name_tag_base: Vector3
## Whose colour the model shows; the owner id can arrive after spawning.
var _accent_owner: int = -1
var _walk_speed: float
var _base_step_frequency: float
var _base_lean: float
var _base_fov: float
var _recover_wait: float = 0.0
var _stun_left: float = 0.0
var _safe_left: float = 0.0
var _shake: float = 0.0
var _effects := PlayerEffects.new()

@onready var _sync: FusionSharedReplicator = $FusionSharedReplicator
@onready var _name_tag: Label3D = $NameTag


func _ready() -> void:
	is_local_player = _sync.has_authority()
	super()
	_add_sprint_action()
	_walk_speed = move_speed
	_base_step_frequency = _model.step_frequency
	_base_lean = _model.run_lean_degrees
	_base_fov = _camera.fov
	_camera.near = 0.1
	add_child(_effects)
	_effects.top_level = true
	_model_base = _model.position
	_name_tag_base = _name_tag.position
	_sync.authority_changed.connect(_on_authority_changed)
	_name_tag.layers = 1 << (HIDDEN_FROM_PHOTOS_LAYER - 1)
	_set_display_name(display_name)
	_apply_locality()


func _physics_process(delta: float) -> void:
	_update_accent()
	_stun_left = maxf(_stun_left - delta, 0.0)
	if _stun_left > 0.0:
		_safe_left = safe_seconds
	_safe_left = maxf(_safe_left - delta, 0.0)
	if not is_local_player:
		_show_remote(delta)
		return
	_update_stamina(delta)
	if _stun_left > 0.0:
		_slide_stunned(delta)
	elif controls_enabled:
		super(delta)
	else:
		velocity = Vector3.ZERO
		_animate_walk(delta)


func _process(delta: float) -> void:
	_show_body(delta)
	if is_local_player:
		_update_camera(delta)
		return
	_clock += delta
	_record_update()
	# Model and name tag are top_level on remote players: Photon can move the body after
	# this runs in the same frame, which would otherwise drag them along for one frame.
	var drawn: Vector3 = _drawn_position()
	_model.global_position = drawn + global_transform.basis * _model_base + _lift()
	_name_tag.global_position = drawn + global_transform.basis * _name_tag_base


func _record_update() -> void:
	var at: Vector3 = global_position
	if not _updates.is_empty():
		var last := Vector3(_updates[-1].x, _updates[-1].y, _updates[-1].z)
		if at == last:
			return
		if at.distance_to(last) > TELEPORT_DISTANCE:
			_updates.clear()
	_updates.append(Vector4(at.x, at.y, at.z, _clock))
	while _updates.size() > 2 and _updates[0].w < _clock - BUFFER_SECONDS:
		_updates.pop_front()


## Where the player was INTERPOLATION_DELAY ago, between the two updates around that time.
func _drawn_position() -> Vector3:
	if _updates.is_empty():
		return global_position
	var time: float = _clock - INTERPOLATION_DELAY
	for i: int in range(_updates.size() - 1, 0, -1):
		var older: Vector4 = _updates[i - 1]
		var newer: Vector4 = _updates[i]
		if older.w <= time:
			var weight: float = clampf((time - older.w) / maxf(newer.w - older.w, 0.001), 0.0, 1.0)
			var point: Vector4 = older.lerp(newer, weight)
			return Vector3(point.x, point.y, point.z)
	return Vector3(_updates[0].x, _updates[0].y, _updates[0].z)


func _unhandled_input(event: InputEvent) -> void:
	if controls_enabled:
		super(event)


func is_stunned() -> bool:
	return _stun_left > 0.0


func is_sprinting() -> bool:
	return Vector2(velocity.x, velocity.z).length() > _walk_speed + 0.7 and _stun_left <= 0.0


## Throws the local player. The others are told through the knocked_over signal.
func knock_over(push: Vector3) -> void:
	if _stun_left > 0.0 or _safe_left > 0.0 or not is_local_player:
		return
	velocity = push
	_shake = 1.0
	show_stun()
	knocked_over.emit()


## Shows the tumble; on the owner's screen it also takes away control.
func show_stun() -> void:
	_stun_left = stun_seconds


func owner_id() -> int:
	return _sync.get_owner_id()


## Where the photo camera looks from.
func eye_transform() -> Transform3D:
	var look := Basis(Vector3.UP, _camera_pivot.global_rotation.y)
	look = look * Basis(Vector3.RIGHT, _spring_arm.rotation.x)
	return Transform3D(look, global_position + Vector3.UP * 1.35)


func set_third_person(enabled: bool) -> void:
	_camera.current = enabled


## Turns the body the way the player looks, so the phone points at the subject.
func face_look_direction() -> void:
	_model.rotation.y = _camera_pivot.rotation.y


## Drains while sprinting and comes back afterwards.
func _update_stamina(delta: float) -> void:
	var moving: bool = Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.1
	var wants: bool = (
		controls_enabled and sprint_allowed and _stun_left <= 0.0
		and moving and Input.is_action_pressed(ACTION_SPRINT)
	)
	if wants and not is_exhausted:
		stamina = maxf(stamina - delta / stamina_seconds, 0.0)
		_recover_wait = recover_delay
		if stamina <= 0.0:
			is_exhausted = true
	else:
		_recover_wait -= delta
		if _recover_wait <= 0.0:
			stamina = minf(stamina + delta / recover_seconds, 1.0)
		if stamina >= exhausted_until:
			is_exhausted = false
	move_speed = sprint_speed if wants and not is_exhausted else _walk_speed


## Flies and slides after a hit, without control.
func _slide_stunned(delta: float) -> void:
	velocity.y -= _gravity * delta
	if is_on_floor():
		var flat := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, 14.0 * delta)
		velocity = Vector3(flat.x, velocity.y, flat.z)
	move_and_slide()
	_animate_walk(delta)


## Tumble, sprint lean and effects, the same on every screen.
func _show_body(delta: float) -> void:
	var fast: float = clampf(Vector2(velocity.x, velocity.z).length() / _walk_speed, 1.0, 2.0)
	_model.step_frequency = _base_step_frequency * fast
	_model.run_lean_degrees = _base_lean * (1.0 + 1.6 * (fast - 1.0))
	var lying: float = _lying()
	var spin: float = 0.0
	if _stun_left > 0.0:
		var flown: float = clampf((stun_seconds - _stun_left) / TUMBLE_SECONDS, 0.0, 1.0)
		spin = TAU * (1.0 - ease(flown, 0.5))
	_model.rotation.x = PI / 2.0 * lying + spin
	if is_local_player:
		_model.position = _model_base + _lift()
	var feet: Vector3 = _model.global_position - _lift()
	var head: Vector3 = _model.global_position + _model.global_basis.y * 1.35
	_effects.follow(feet, head + Vector3.UP * 0.25 * lying, _stun_left > 0.0, delta)
	_effects.set_dust(is_sprinting() and (not is_local_player or is_on_floor()))


## 0 = standing, 1 = flat on the ground.
func _lying() -> float:
	if _stun_left <= 0.0:
		return 0.0
	var down: float = smoothstep(0.0, TUMBLE_SECONDS, stun_seconds - _stun_left)
	return down * smoothstep(0.0, GET_UP_SECONDS, _stun_left)


func _lift() -> Vector3:
	return Vector3.UP * LIE_HEIGHT * _lying()


## A wider view while sprinting and a short shake after a hit.
func _update_camera(delta: float) -> void:
	var wanted: float = _base_fov + (7.0 if is_sprinting() else 0.0)
	_camera.fov = lerpf(_camera.fov, wanted, 1.0 - exp(-6.0 * delta))
	_shake = move_toward(_shake, 0.0, delta * 2.2)
	var amount: float = 0.14 * _shake * _shake
	_camera.h_offset = randf_range(-amount, amount)
	_camera.v_offset = randf_range(-amount, amount)


func _add_sprint_action() -> void:
	if InputMap.has_action(ACTION_SPRINT):
		return
	InputMap.add_action(ACTION_SPRINT)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SHIFT  # PLACEHOLDER: key TBD by team.
	InputMap.action_add_event(ACTION_SPRINT, key)


func _show_remote(delta: float) -> void:
	var flat := Vector2(velocity.x, velocity.z)
	if flat.length() > 0.3 and _stun_left <= 0.0:
		var yaw: float = atan2(-velocity.x, -velocity.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, yaw, 1.0 - exp(-turn_speed * delta))
	_animate_walk(delta)


func _on_authority_changed(has_authority: bool) -> void:
	is_local_player = has_authority
	_apply_locality()


func _apply_locality() -> void:
	_camera.current = is_local_player
	set_process_unhandled_input(is_local_player)
	_name_tag.visible = not is_local_player
	_model.top_level = not is_local_player
	_name_tag.top_level = not is_local_player
	if is_local_player:
		_model.position = _model_base
		_name_tag.position = _name_tag_base
		for mesh: Node in _model.find_children("*", "GeometryInstance3D", true, false):
			(mesh as GeometryInstance3D).layers = 1 << (HIDDEN_FROM_PHOTOS_LAYER - 1)


func _set_display_name(value: String) -> void:
	display_name = value
	if _name_tag != null:
		_name_tag.text = value


func _update_accent() -> void:
	var id: int = owner_id()
	if id != _accent_owner:
		_accent_owner = id
		_model.set_accent(PlayerModel.accent_for(id))
		ArtStyle.restyle(_model)
