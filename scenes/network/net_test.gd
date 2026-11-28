extends Node2D
## Photon Fusion connection test (Shared-Authority).
## Host: connect, create a hidden room under a random code. Join: connect, join a room by code.
## Each client spawns and owns one square; FusionSpawner replicates it to the others.

const PLAYER_SCENE: PackedScene = preload("res://scenes/network/net_test_player.tscn")
# PLACEHOLDER: room code format TBD by team.
const CODE_CHARS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ"
const CODE_LENGTH: int = 4

# PLACEHOLDER: player count TBD by team (design log #9).
@export var max_players: int = 4

var _room_code: String = ""
var _is_host: bool = false
var _leaving: bool = false

@onready var _spawner: FusionSpawner = $FusionSpawner
@onready var _players: Node2D = $Players
@onready var _status: Label = %Status
@onready var _menu: Control = %Menu
@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton
@onready var _code_input: LineEdit = %RoomCodeInput
@onready var _in_room: Control = %InRoom
@onready var _room_label: Label = %RoomLabel
@onready var _leave_button: Button = %LeaveButton


func _ready() -> void:
	# All clients must register the same spawnable scenes in the same order.
	_spawner.add_spawnable_scene(PLAYER_SCENE)

	Fusion.connected_to_photon.connect(_on_connected_to_photon)
	Fusion.connection_failed.connect(_on_connection_failed)
	Fusion.room_joined.connect(_on_room_joined)
	Fusion.room_left.connect(_on_room_left)
	# This SDK build has no disconnected_from_photon signal (the docs list one); use the status instead.
	Fusion.connection_status_changed.connect(_on_connection_status_changed)

	_host_button.pressed.connect(_on_host_pressed)
	_join_button.pressed.connect(_on_join_pressed)
	_code_input.text_submitted.connect(func(_text: String) -> void: _on_join_pressed())
	_leave_button.pressed.connect(_on_leave_pressed)

	_show_menu("Not connected")


func _on_host_pressed() -> void:
	_start(_generate_code(), true)


func _on_join_pressed() -> void:
	var code: String = _code_input.text.strip_edges().to_upper()
	if code.is_empty():
		# join_room("") would join a random room, so require a code.
		_status.text = "Enter a room code"
		return
	_start(code, false)


func _on_leave_pressed() -> void:
	_leaving = true
	_set_busy("Leaving...")
	Fusion.disconnect_from_photon()


func _on_connected_to_photon() -> void:
	_enter_room()


func _on_connection_failed(error: String) -> void:
	_show_menu("Failed: %s" % error)


func _on_room_joined() -> void:
	_menu.hide()
	_in_room.show()
	_status.text = "Connected (player %d)" % Fusion.get_local_player_id()
	_room_label.text = "Room code: %s%s" % [_room_code, " (host)" if _is_host else ""]
	# Arrow keys are also UI navigation actions; drop focus so they don't drive the menu.
	get_viewport().gui_release_focus()

	var player: Node2D = _spawner.spawn() as Node2D
	var center: Vector2 = get_viewport_rect().size / 2.0
	player.position = center + Vector2(randf_range(-150.0, 150.0), randf_range(-100.0, 100.0))


func _on_room_left() -> void:
	# Our view of remote squares is stale once we're out of the room.
	for child: Node in _players.get_children():
		child.queue_free()
	if not _leaving and Fusion.is_connected_to_photon():
		_show_menu("Left room")


func _on_connection_status_changed(status: int) -> void:
	if status == Fusion.STATUS_DISCONNECTED:
		_leaving = false
		_show_menu("Not connected")


func _start(code: String, is_host: bool) -> void:
	_room_code = code
	_is_host = is_host
	_set_busy("Connecting...")
	if Fusion.is_connected_to_photon():
		_enter_room()
	else:
		Fusion.connect_to_photon()


func _enter_room() -> void:
	_status.text = "Creating room %s..." % _room_code if _is_host else "Joining room %s..." % _room_code
	var options: FusionRoomOptions = FusionRoomOptions.new()
	options.max_players = max_players
	# Hidden from lobby listings: only reachable by typing the code.
	options.is_visible = false
	if _is_host:
		Fusion.create_room(_room_code, options)
	else:
		Fusion.join_room(_room_code, options)


func _generate_code() -> String:
	var code: String = ""
	for i: int in CODE_LENGTH:
		code += CODE_CHARS[randi() % CODE_CHARS.length()]
	return code


func _show_menu(status: String) -> void:
	_status.text = status
	_in_room.hide()
	_menu.show()
	_host_button.disabled = false
	_join_button.disabled = false


func _set_busy(status: String) -> void:
	_status.text = status
	_host_button.disabled = true
	_join_button.disabled = true
