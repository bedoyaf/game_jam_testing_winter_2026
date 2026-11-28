class_name CrowdSync
extends Node
## The host sends the whole crowd several times a second; everyone else shows it.

const SEND_INTERVAL: float = 0.125

## Set by Game.
var life: CityLife

var _send_left: float = 0.0
var _active: bool = false


func _ready() -> void:
	Fusion.register_broadcast_receiver(self)


func _exit_tree() -> void:
	Fusion.unregister_broadcast_receiver(self)


func start() -> void:
	_active = true
	if Fusion.is_master_client():
		life.start(CityMapLayout.build(), randi())
	else:
		life.start_remote(CityMapLayout.build())
	if not life.props.dropped.is_connected(_on_prop_dropped):
		life.props.dropped.connect(_on_prop_dropped)


## Stops sharing. Every client shows its own crowd behind the menus.
func stop() -> void:
	_active = false
	life.start(CityMapLayout.build(), randi())


## Call when the host left: the new host carries on with the crowd it was shown.
func check_takeover() -> void:
	if Fusion.is_master_client():
		life.take_over()


func _process(delta: float) -> void:
	if not _is_sending():
		return
	_send_left -= delta
	if _send_left <= 0.0:
		_send_left = SEND_INTERVAL
		Fusion.rpc(_receive_snapshot, life.take_snapshot())


func _is_sending() -> bool:
	return _active and life.is_running() and life.simulating and Fusion.is_in_room()


func _on_prop_dropped(kind: StringName, at: Vector3) -> void:
	if _is_sending():
		Fusion.rpc(_receive_prop, PropLibrary.KINDS.find(kind), at)


func _is_from_host() -> bool:
	var room: FusionRoom = Fusion.get_room()
	return room != null and Fusion.get_rpc_sender() == room.master_client_id


@rpc("any_peer", "call_remote")
func _receive_snapshot(bytes: PackedByteArray) -> void:
	if _is_from_host():
		life.apply_snapshot(bytes)


@rpc("any_peer", "call_remote")
func _receive_prop(kind: int, at: Vector3) -> void:
	if _is_from_host() and not life.simulating and kind >= 0 and kind < PropLibrary.KINDS.size():
		life.props.drop(PropLibrary.KINDS[kind], at)
