class_name PhotoMode
extends Node3D
## Lets the local player look through the phone, take photos and pick the one to print.
## Controls are PLACEHOLDER until the team decides them.

signal aiming_changed(aiming: bool)
signal photo_taken
signal album_changed(album: Array[Texture2D], selected: int)

const PHOTO_SIZE := Vector2i(640, 400)
const ACTION_AIM: StringName = &"photo_aim"
const ACTION_SHOOT: StringName = &"photo_shoot"

## Set by the team: 3 photos. A new one replaces the oldest.
@export var album_size: int = 3
# PLACEHOLDER tuning values, to be set by the team.
@export var field_of_view: float = 55.0
@export var shoot_cooldown: float = 0.6

var player: NetPlayer
var is_aiming: bool = false

var _images: Array[Image] = []
var _textures: Array[Texture2D] = []
var _selected: int = -1
var _cooldown_left: float = 0.0

@onready var _view_camera: Camera3D = $ViewCamera
@onready var _viewport: SubViewport = $SubViewport
@onready var _photo_camera: Camera3D = $SubViewport/PhotoCamera


func _ready() -> void:
	_add_default_input_actions()
	_viewport.size = PHOTO_SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for camera: Camera3D in [_view_camera, _photo_camera]:
		camera.fov = field_of_view
		camera.set_cull_mask_value(NetPlayer.HIDDEN_FROM_PHOTOS_LAYER, false)
	set_process(false)


func begin(local_player: NetPlayer) -> void:
	player = local_player
	_images.clear()
	_textures.clear()
	_selected = -1
	album_changed.emit(_textures, _selected)
	set_process(true)


func end() -> void:
	_set_aiming(false)
	player = null
	set_process(false)


## The chosen photo, or null if none was taken.
func chosen_photo() -> Image:
	return _images[_selected] if _selected >= 0 else null


func shoot() -> void:
	if player == null or _cooldown_left > 0.0:
		return
	_cooldown_left = shoot_cooldown
	photo_taken.emit()
	_photo_camera.global_transform = player.eye_transform()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image: Image = _viewport.get_texture().get_image()
	if image == null or player == null:
		return
	image.convert(Image.FORMAT_RGB8)
	_images.append(image)
	_textures.append(ImageTexture.create_from_image(image))
	if _images.size() > album_size:
		_images.pop_front()
		_textures.pop_front()
	_selected = _images.size() - 1
	album_changed.emit(_textures, _selected)


func select(index: int) -> void:
	if index >= 0 and index < _images.size():
		_selected = index
		album_changed.emit(_textures, _selected)


func _process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if not is_instance_valid(player):
		end()
		return
	if is_aiming and player.is_stunned():
		_set_aiming(false)
	if is_aiming:
		_view_camera.global_transform = player.eye_transform()
		player.face_look_direction()


func _unhandled_input(event: InputEvent) -> void:
	if player == null or not player.controls_enabled or player.is_stunned():
		return
	if event.is_action_pressed(ACTION_AIM):
		_set_aiming(not is_aiming)
	elif event.is_action_pressed(ACTION_SHOOT) and is_aiming:
		# The first click only captures the mouse.
		if not event is InputEventMouseButton or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			shoot()
	for i: int in album_size:
		if event.is_action_pressed(_select_action(i)):
			select(i)


func _set_aiming(aiming: bool) -> void:
	if is_aiming == aiming:
		return
	is_aiming = aiming
	if aiming:
		_view_camera.global_transform = player.eye_transform()
		_view_camera.make_current()
	elif is_instance_valid(player):
		player.set_third_person(true)
	aiming_changed.emit(aiming)


func _select_action(index: int) -> StringName:
	return StringName("photo_select_%d" % (index + 1))


## Like Player: actions already in Project Settings > Input Map are left untouched.
func _add_default_input_actions() -> void:
	var aim_key := InputEventKey.new()
	aim_key.physical_keycode = KEY_F
	_add_action(ACTION_AIM, [aim_key])
	var shoot_key := InputEventKey.new()
	shoot_key.physical_keycode = KEY_SPACE
	var shoot_click := InputEventMouseButton.new()
	shoot_click.button_index = MOUSE_BUTTON_LEFT
	_add_action(ACTION_SHOOT, [shoot_key, shoot_click])
	for i: int in album_size:
		var key := InputEventKey.new()
		key.physical_keycode = (KEY_1 + i) as Key
		_add_action(_select_action(i), [key])


func _add_action(action: StringName, events: Array[InputEvent]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)
