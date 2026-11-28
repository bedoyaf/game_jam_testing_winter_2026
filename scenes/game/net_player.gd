class_name NetPlayer
extends Player
## The player (scenes/player/player.gd) shared over Photon. Only its owner moves it;
## the FusionSharedReplicator sends position and velocity to everyone else.

## Own body and name tags, so the player's own photo camera can leave them out.
const HIDDEN_FROM_PHOTOS_LAYER: int = 20
## Remote players are drawn this far in the past, so there are always two updates to move between.
## Photon sends about 11 updates a second; this must stay above that gap (~0.09 s).
const INTERPOLATION_DELAY: float = 0.12
## A jump bigger than this between two updates is a teleport (e.g. spawning): don't slide.
const TELEPORT_DISTANCE: float = 3.0
## Updates older than this are dropped.
const BUFFER_SECONDS: float = 1.0

var display_name: String = "": set = _set_display_name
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

@onready var _sync: FusionSharedReplicator = $FusionSharedReplicator
@onready var _name_tag: Label3D = $NameTag


func _ready() -> void:
	is_local_player = _sync.has_authority()
	super()
	_model_base = _model.position
	_name_tag_base = _name_tag.position
	_sync.authority_changed.connect(_on_authority_changed)
	_name_tag.layers = 1 << (HIDDEN_FROM_PHOTOS_LAYER - 1)
	_set_display_name(display_name)
	_apply_locality()


func _physics_process(delta: float) -> void:
	_update_accent()
	if not is_local_player:
		_show_remote(delta)
		return
	if controls_enabled:
		super(delta)
	else:
		velocity = Vector3.ZERO
		_animate_walk(delta)


func _process(delta: float) -> void:
	if is_local_player:
		return
	_clock += delta
	_record_update()
	# Model and name tag are top_level on remote players: Photon can move the body after
	# this runs in the same frame, which would otherwise drag them along for one frame.
	var drawn: Vector3 = _drawn_position()
	_model.global_position = drawn + global_transform.basis * _model_base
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


func _show_remote(delta: float) -> void:
	var flat := Vector2(velocity.x, velocity.z)
	if flat.length() > 0.3:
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
