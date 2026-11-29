class_name Session
extends Node
## Connects to Photon, lists public rooms, creates or joins a room, and knows everyone's names.
## Based on scenes/network/net_test.gd.

signal joined
signal left(reason: String)
signal status_changed(text: String)
signal roster_changed
signal player_gone(player_id: int)
signal host_changed
## Array of RoomInfo: public rooms that can be joined right now.
signal room_list_changed(rooms: Array[RoomInfo])
## False while the room list can't be loaded.
signal list_connection_changed(connected: bool)

# PLACEHOLDER: room code format TBD by team.
const CODE_CHARS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ"
const CODE_LENGTH: int = 4
const MAX_NAME_LENGTH: int = 16
## Photon doesn't keep messages for players who are still joining, so names are repeated.
const ANNOUNCE_INTERVAL: float = 2.0
## Public room property with the host's nickname.
const HOST_PROPERTY: String = "host"
## Waits before connecting (again) for the room list.
const LIST_FIRST_WAIT: float = 0.5
const LIST_RETRY_WAIT: float = 4.0
const MAX_LISTED: int = 30

# PLACEHOLDER: player count TBD by team.
@export var max_players: int = 4

var room_code: String = ""
var names: Dictionary[int, String] = {}
var local_name: String = ""

var _is_creating: bool = false
var _is_public: bool = false
## Keep a connection open to show the room list.
var _browsing: bool = false
var _connect_wait: float = LIST_FIRST_WAIT
var _leaving: bool = false
## Leaving can be reported by several Photon signals; only the first one counts.
var _active: bool = false
var _announce_left: float = 0.0


func _ready() -> void:
	Fusion.register_broadcast_receiver(self)
	Fusion.connected_to_photon.connect(_on_connected)
	Fusion.room_list_updated.connect(_on_room_list_updated)
	Fusion.connection_failed.connect(_on_connection_failed)
	Fusion.room_joined.connect(_on_room_joined)
	Fusion.room_left.connect(_on_room_left)
	Fusion.connection_status_changed.connect(_on_connection_status_changed)
	Fusion.player_left.connect(_on_player_left)
	Fusion.master_client_changed.connect(_on_master_client_changed)


func _exit_tree() -> void:
	Fusion.unregister_broadcast_receiver(self)


func _process(delta: float) -> void:
	_keep_list_connection(delta)
	if not Fusion.is_in_room() or not names.has(local_id()):
		return
	_announce_left -= delta
	if _announce_left <= 0.0:
		_announce_left = ANNOUNCE_INTERVAL
		Fusion.rpc(_announce, local_name)


## Connects in the background to show the public rooms, until a room is joined.
func browse() -> void:
	_browsing = true
	_connect_wait = LIST_FIRST_WAIT
	if Fusion.is_connected_to_photon() and not Fusion.is_in_room():
		list_connection_changed.emit(true)
		_on_room_list_updated(Fusion.get_room_list())
	else:
		list_connection_changed.emit(false)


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


## Public rooms are listed for everyone; private ones can only be joined with the code.
func host_game(player_name: String, is_public: bool) -> void:
	_is_public = is_public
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


func is_room_public() -> bool:
	return Fusion.is_in_room() and Fusion.get_room().is_visible()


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
	match Fusion.get_connection_status():
		Fusion.STATUS_CONNECTED_TO_PHOTON:
			_enter_room()
		Fusion.STATUS_CONNECTING_TO_PHOTON:
			# Already connecting for the room list; _on_connected() goes on from there.
			pass
		_:
			Fusion.connect_to_photon()


func _on_connected() -> void:
	if _active:
		_enter_room()
	elif _browsing:
		list_connection_changed.emit(true)
		# Photon sends the first list just before it reports the connection.
		_on_room_list_updated(Fusion.get_room_list())


func _enter_room() -> void:
	var options := FusionRoomOptions.new()
	options.max_players = max_players
	options.is_visible = _is_public
	if _is_creating and _is_public:
		var listed: PackedStringArray = [HOST_PROPERTY]
		options.custom_properties = {HOST_PROPERTY: local_name if not local_name.is_empty() else "Player 1"}
		options.lobby_properties = listed
	if _is_creating:
		status_changed.emit("Creating room %s..." % room_code)
		Fusion.create_room(room_code, options)
	else:
		status_changed.emit("Joining room %s..." % room_code)
		Fusion.join_room(room_code, options)


## Reconnects in the background while the menu shows the room list.
func _keep_list_connection(delta: float) -> void:
	if not _browsing or _active:
		return
	var status: Fusion.ConnectionStatus = Fusion.get_connection_status()
	if status != Fusion.STATUS_DISCONNECTED and status != Fusion.STATUS_ERROR:
		return
	_connect_wait -= delta
	if _connect_wait <= 0.0:
		_connect_wait = LIST_RETRY_WAIT
		Fusion.connect_to_photon()


func _on_room_list_updated(listings: Array) -> void:
	if not _browsing:
		return
	var rooms: Array[RoomInfo] = []
	for listing: FusionRoomListing in listings:
		var is_full: bool = listing.max_players > 0 and listing.player_count >= listing.max_players
		# Anyone can create rooms with odd names; only show ones this game made.
		if not listing.is_open or is_full or not _is_code(listing.name):
			continue
		var room := RoomInfo.new()
		room.code = listing.name
		room.host_name = str(listing.custom_properties.get(HOST_PROPERTY, "?")).strip_edges().left(MAX_NAME_LENGTH)
		room.players = listing.player_count
		room.max_players = listing.max_players
		rooms.append(room)
		if rooms.size() >= MAX_LISTED:
			break
	room_list_changed.emit(rooms)


func _is_code(text: String) -> bool:
	if text.length() != CODE_LENGTH:
		return false
	for character: String in text:
		if not CODE_CHARS.contains(character):
			return false
	return true


func _on_room_joined() -> void:
	_browsing = false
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
		if _browsing:
			list_connection_changed.emit(false)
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
	if is_room_public() and is_host():
		Fusion.get_room().set_property(HOST_PROPERTY, local_name)
	host_changed.emit()


@rpc("any_peer", "call_remote")
func _announce(player_name: String) -> void:
	var sender: int = Fusion.get_rpc_sender()
	var clean: String = player_name.strip_edges().left(MAX_NAME_LENGTH)
	if clean.is_empty() or names.get(sender, "") == clean:
		return
	names[sender] = clean
	roster_changed.emit()


class RoomInfo:
	var code: String
	var host_name: String
	var players: int
	var max_players: int
