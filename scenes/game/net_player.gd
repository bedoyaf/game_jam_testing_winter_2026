class_name NetPlayer
extends Player
## The player (scenes/player/player.gd) shared over Photon. Only its owner moves it;
## the FusionSharedReplicator sends position and velocity to everyone else.

## Own body and name tags, so the player's own photo camera can leave them out.
const HIDDEN_FROM_PHOTOS_LAYER: int = 20

var display_name: String = "": set = _set_display_name
## Set false while a menu is open.
var controls_enabled: bool = true

@onready var _sync: FusionSharedReplicator = $FusionSharedReplicator
@onready var _name_tag: Label3D = $NameTag


func _ready() -> void:
	is_local_player = _sync.has_authority()
	super()
	_sync.authority_changed.connect(_on_authority_changed)
	_name_tag.layers = 1 << (HIDDEN_FROM_PHOTOS_LAYER - 1)
	_set_display_name(display_name)
	_apply_locality()


func _physics_process(delta: float) -> void:
	if not is_local_player:
		_show_remote(delta)
		return
	if controls_enabled:
		super(delta)
	else:
		velocity = Vector3.ZERO
		_animate_walk(delta)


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
	if is_local_player:
		for mesh: Node in _model.find_children("*", "GeometryInstance3D", true, false):
			(mesh as GeometryInstance3D).layers = 1 << (HIDDEN_FROM_PHOTOS_LAYER - 1)


func _set_display_name(value: String) -> void:
	display_name = value
	if _name_tag != null:
		_name_tag.text = value
