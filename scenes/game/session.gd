class_name Session
extends Node
## Connects to Photon, creates or joins a room, and knows everyone's names.
## Based on scenes/network/net_test.gd.

signal joined
signal left(reason: String)
signal status_changed(text: String)
signal roster_changed
signal player_gone(player_id: int)
signal host_changed

# PLACEHOLDER: room code format TBD by team.
const CODE_CHARS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ"
const CODE_LENGTH: int = 4
const MAX_NAME_LENGTH: int = 16
## Photon doesn't keep messages for players who are still joining, so names are repeated.
const ANNOUNCE_INTERVAL: float = 2.0

# PLACEHOLDER: player count TBD by team.
@export var max_players: int = 4

var room_code: String = ""
var names: Dictionary[int, String] = {}
var local_name: String = ""

var _is_creating: bool = false
var _leaving: bool = false
## Leaving can be reported by several Photon signals; only the first one counts.
var _active: bool = false
var _announce_left: float = 0.0


func _ready() -> void:
	Fusion.register_broadcast_receiver(self)
	Fusion.connected_to_photon.connect(_enter_room)
	Fusion.connection_failed.connect(_on_connection_failed)
	Fusion.room_joined.connect(_on_room_joined)
	Fusion.room_left.connect(_on_room_left)
	Fusion.connection_status_changed.connect(_on_connection_status_changed)
	Fusion.player_left.connect(_on_player_left)
	Fusion.master_client_changed.connect(_on_master_client_changed)


func _exit_tree() -> void:
	Fusion.unregister_broadcast_receiver(self)


func _process(delta: float) -> void:
	if not Fusion.is_in_room() or not names.has(local_id()):
		return
	_announce_left -= delta
	if _announce_left <= 0.0:
		_announce_left = ANNOUNCE_INTERVAL
		Fusion.rpc(_announce, local_name)


## Everyone in the room, named or not.
func player_ids() -> Array[int]:
	var ids: Array[int] = []
	for player: FusionPlayer in Fusion.get_room().players:
		if not player.is_inactive:
			ids.append(player.number)
	ids.sort()
	return ids


func name_of(player_id: int) -> String:
	return names.get(player_id, "Player %d" % player_id)


func local_id() -> int:
	return Fusion.get_local_player_id()


func is_host() -> bool:
	return Fusion.is_in_room() and Fusion.is_master_client()


func host_game(player_name: String) -> void:
	var code: String = ""
	for i: int in CODE_LENGTH:
		code += CODE_CHARS[randi() % CODE_CHARS.length()]
	_start(code, player_name, true)


func join_game(code: String, player_name: String) -> void:
	var clean: String = code.strip_edges().to_upper()
	if clean.is_empty():
		# join_room("") would join a random room, so require a code.
		status_changed.emit("Enter a room code")
		return
	_start(clean, player_name, false)


func leave() -> void:
	_leaving = true
	status_changed.emit("Leaving...")
	Fusion.disconnect_from_photon()


## Closed rooms can't be joined. Only the host may call this.
func set_room_open(open: bool) -> void:
	if is_host():
		Fusion.get_room().set_open(open)


func _start(code: String, player_name: String, creating: bool) -> void:
	room_code = code
	local_name = player_name.strip_edges().left(MAX_NAME_LENGTH)
	_is_creating = creating
	_leaving = false
	_active = true
	status_changed.emit("Connecting...")
	if Fusion.is_connected_to_photon():
		_enter_room()
	else:
		Fusion.connect_to_photon()


func _enter_room() -> void:
	var options := FusionRoomOptions.new()
	options.max_players = max_players
	# Hidden from lobby listings: only reachable by typing the code.
	options.is_visible = false
	if _is_creating:
		status_changed.emit("Creating room %s..." % room_code)
		Fusion.create_room(room_code, options)
	else:
		status_changed.emit("Joining room %s..." % room_code)
		Fusion.join_room(room_code, options)


func _on_room_joined() -> void:
	if local_name.is_empty():
		local_name = "Player %d" % local_id()
	names.clear()
	names[local_id()] = local_name
	_announce_left = 0.0
	joined.emit()
	roster_changed.emit()


func _on_room_left() -> void:
	_report_left("Disconnected")


func _on_connection_failed(error: String) -> void:
	_report_left("Connection failed: %s" % error)


func _on_connection_status_changed(status: int) -> void:
	if status == Fusion.STATUS_DISCONNECTED:
		_report_left("Disconnected")


func _report_left(reason: String) -> void:
	names.clear()
	if _active:
		_active = false
		left.emit("" if _leaving else reason)


func _on_player_left(player_id: int, _is_inactive: bool) -> void:
	names.erase(player_id)
	player_gone.emit(player_id)
	roster_changed.emit()


func _on_master_client_changed(_new_id: int, _old_id: int) -> void:
	host_changed.emit()


@rpc("any_peer", "call_remote")
func _announce(player_name: String) -> void:
	var sender: int = Fusion.get_rpc_sender()
	var clean: String = player_name.strip_edges().left(MAX_NAME_LENGTH)
	if clean.is_empty() or names.get(sender, "") == clean:
		return
	names[sender] = clean
	roster_changed.emit()
