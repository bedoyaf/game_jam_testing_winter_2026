class_name Game
extends Node3D
## The whole game: lobby -> photo phase -> headlines, voting and results -> lobby.
## The host starts rounds; everything else follows from messages and the shared clock.

enum Phase { MENU, LOBBY, PHOTO, HEADLINES }

const PLAYER_SCENE: PackedScene = preload("res://scenes/game/net_player.tscn")
const BLANK_PHOTO_SIZE := Vector2i(640, 400)

# PLACEHOLDER tuning values, to be set by the team.
@export var photo_seconds: float = 300.0
@export var writing_seconds: float = 60.0
@export var ranking_seconds: float = 60.0
@export var headline_style: HeadlineRound.Style = HeadlineRound.Style.NEWSPAPER
## How long to wait for missing headlines and photos after the writing time.
@export var grace_seconds: float = 20.0
@export var spawn_spacing: float = 1.5

var phase: Phase = Phase.MENU

var _round_id: int = 0
var _round_players: Array[int] = []
var _photo_end: float = 0.0
var _player: NetPlayer
var _headlines: HeadlineRound
var _headlines_age: float = 0.0
## What arrived from the others this round: player id -> value.
var _photos: Dictionary[int, Texture2D] = {}
var _texts: Dictionary[int, String] = {}
var _rankings: Dictionary[int, Array] = {}

@onready var _session: Session = $Session
@onready var _crowd: CrowdSync = $CrowdSync
@onready var _photo_share: PhotoShare = $PhotoShare
@onready var _photo_mode: PhotoMode = $PhotoMode
@onready var _spawner: FusionSpawner = $FusionSpawner
@onready var _players: Node3D = $Players
@onready var _menu_camera: Camera3D = $MenuCamera
@onready var _menu: GameMenu = %GameMenu
@onready var _hud: GameHud = %GameHud
@onready var _pause: PauseMenu = %PauseMenu
@onready var _headline_holder: Control = %HeadlineHolder


func _ready() -> void:
	Fusion.register_broadcast_receiver(self)
	_spawner.add_spawnable_scene(PLAYER_SCENE)
	_spawner.spawned.connect(_on_player_spawned)
	_crowd.life = $CityLife
	_session.joined.connect(_on_joined)
	_session.left.connect(_on_left)
	_session.status_changed.connect(_menu.show_status)
	_session.roster_changed.connect(_on_roster_changed)
	_session.player_gone.connect(_on_player_gone)
	_session.host_changed.connect(_on_host_changed)
	_menu.host_pressed.connect(_session.host_game)
	_menu.join_pressed.connect(_session.join_game)
	_menu.start_pressed.connect(start_round)
	_menu.leave_pressed.connect(_session.leave)
	_pause.leave_pressed.connect(_session.leave)
	_pause.visibility_changed.connect(_on_pause_toggled)
	_photo_mode.aiming_changed.connect(_hud.set_aiming)
	_photo_mode.album_changed.connect(_hud.show_album)
	_photo_share.photo_received.connect(_on_photo_received)
	_enter_menu("")


func _exit_tree() -> void:
	Fusion.unregister_broadcast_receiver(self)


func _process(delta: float) -> void:
	match phase:
		Phase.PHOTO:
			var left: float = _photo_end - Fusion.get_network_time()
			_hud.set_time_left(left)
			if left <= 0.0:
				_begin_headlines()
		Phase.HEADLINES:
			_headlines_age += delta
			if _headlines_age > writing_seconds + grace_seconds:
				_fill_missing_submissions()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and phase == Phase.PHOTO:
		_pause.toggle()
		get_viewport().set_input_as_handled()


## Host only: starts a round for everyone in the room.
func start_round() -> void:
	if not _session.is_host() or phase != Phase.LOBBY:
		return
	_session.set_room_open(false)
	var ids: Array = Array(_session.player_ids(), TYPE_NIL, &"", null)
	var end_time: float = Fusion.get_network_time() + photo_seconds
	Fusion.rpc(_receive_round, _round_id + 1, ids, end_time)
	_begin_photo(_round_id + 1, ids, end_time)


func _enter_menu(message: String) -> void:
	phase = Phase.MENU
	_crowd.stop()
	_end_photo()
	_end_headlines()
	_menu_camera.make_current()
	_menu.show_connect(message)


func _enter_lobby() -> void:
	phase = Phase.LOBBY
	_crowd.stop()
	_end_photo()
	_end_headlines()
	_menu_camera.make_current()
	_session.set_room_open(true)
	_refresh_lobby()


func _refresh_lobby() -> void:
	_menu.show_lobby(_session.room_code, _session.names, _session.local_id(), _session.is_host())


func _begin_photo(round_id: int, player_ids: Array, end_time: float) -> void:
	_end_photo()
	_end_headlines()
	phase = Phase.PHOTO
	_round_id = round_id
	_round_players.assign(player_ids)
	_photo_end = end_time
	_photos.clear()
	_texts.clear()
	_rankings.clear()
	_photo_share.clear()
	_menu.hide()
	_hud.begin()
	_crowd.start()
	# Photon overwrites a position set before spawning, so place the player afterwards.
	_player = _spawner.spawn(PLAYER_SCENE) as NetPlayer
	_player.position = _spawn_position()
	_player.display_name = _session.local_name
	_photo_mode.begin(_player)


func _spawn_position() -> Vector3:
	var spawn: Marker3D = $CityMap/PlayerSpawn
	var place: int = maxi(_round_players.find(_session.local_id()), 0)
	return spawn.position + Vector3(0, 0.1, -place * spawn_spacing)


func _end_photo() -> void:
	_photo_mode.end()
	_hud.hide()
	_pause.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(_player):
		if Fusion.is_in_room():
			_spawner.despawn(_player)
		else:
			_player.queue_free()
	_player = null


func _begin_headlines() -> void:
	var image: Image = _photo_mode.chosen_photo()
	if image == null:
		image = _blank_image()
	_end_photo()
	_crowd.stop()
	phase = Phase.HEADLINES
	_headlines_age = 0.0
	_menu_camera.make_current()
	_headlines = HeadlineRound.new()
	_headlines.style = headline_style
	_headlines.writing_time_sec = writing_seconds
	_headlines.ranking_time_sec = ranking_seconds
	_headlines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_headline_holder.add_child(_headlines)
	_headlines.headline_submitted.connect(_on_headline_submitted)
	_headlines.ranking_submitted.connect(_on_ranking_submitted)
	_headlines.continue_requested.connect(_enter_lobby)
	var players: Dictionary = {}
	for id: int in _round_players:
		players[id] = _session.name_of(id)
	_headlines.start_round(_session.local_id(), players, ImageTexture.create_from_image(image))
	_photo_share.send(_round_id, image)
	# Others may have been faster.
	for id: int in _round_players:
		_try_add_submission(id)
		_try_add_ranking(id)


func _end_headlines() -> void:
	if is_instance_valid(_headlines):
		_headlines.queue_free()
	_headlines = null


func _try_add_submission(id: int) -> void:
	if _headlines != null and _texts.has(id) and _photos.has(id):
		_headlines.add_submission(id, _texts[id], _photos[id])


func _try_add_ranking(id: int) -> void:
	if _headlines != null and _rankings.has(id):
		var ranking: Array[int] = []
		ranking.assign(_rankings[id])
		_headlines.add_ranking(id, ranking)


func _fill_missing_submissions() -> void:
	for id: int in _round_players:
		if id != _session.local_id():
			_fill_missing(id)


func _fill_missing(id: int) -> void:
	if not _photos.has(id):
		_photos[id] = ImageTexture.create_from_image(_blank_image())
	if not _texts.has(id):
		_texts[id] = ""
	_try_add_submission(id)


func _blank_image() -> Image:
	var image := Image.create(BLANK_PHOTO_SIZE.x, BLANK_PHOTO_SIZE.y, false, Image.FORMAT_RGB8)
	image.fill(Color(0.25, 0.25, 0.25))  # PLACEHOLDER: look of a missing photo TBD by team
	return image


func _on_joined() -> void:
	_enter_lobby()


func _on_left(reason: String) -> void:
	_round_id = 0
	for child: Node in _players.get_children():
		child.queue_free()
	_enter_menu(reason)


func _on_roster_changed() -> void:
	if phase == Phase.LOBBY:
		_refresh_lobby()
	for child: Node in _players.get_children():
		_name_player(child as NetPlayer)


func _on_player_spawned(node: Node) -> void:
	_name_player(node as NetPlayer)


func _name_player(player: NetPlayer) -> void:
	if player != null and player.is_node_ready():
		player.display_name = _session.name_of(player.owner_id())


func _on_player_gone(id: int) -> void:
	match phase:
		Phase.PHOTO:
			_round_players.erase(id)
			_hud.show_message("A player left")
		Phase.HEADLINES:
			_fill_missing(id)
			_rankings[id] = []
			_try_add_ranking(id)


func _on_host_changed() -> void:
	if phase == Phase.PHOTO:
		_crowd.check_takeover()
	elif phase == Phase.LOBBY:
		_session.set_room_open(true)
		_refresh_lobby()


func _on_pause_toggled() -> void:
	if is_instance_valid(_player):
		_player.controls_enabled = not _pause.visible


func _on_headline_submitted(headline: String) -> void:
	Fusion.rpc(_receive_headline, _round_id, headline)


func _on_ranking_submitted(ranking: Array[int]) -> void:
	Fusion.rpc(_receive_ranking, _round_id, Array(ranking))


func _on_photo_received(player_id: int, round_id: int, photo: Texture2D) -> void:
	if round_id == _round_id and not _photos.has(player_id):
		_photos[player_id] = photo
		_try_add_submission(player_id)


@rpc("any_peer", "call_remote")
func _receive_round(round_id: int, player_ids: Array, end_time: float) -> void:
	if Fusion.get_rpc_sender() == Fusion.get_room().master_client_id and phase != Phase.MENU:
		_begin_photo(round_id, player_ids, end_time)


@rpc("any_peer", "call_remote")
func _receive_headline(round_id: int, headline: String) -> void:
	var sender: int = Fusion.get_rpc_sender()
	if round_id == _round_id and not _texts.has(sender):
		_texts[sender] = headline.replace("\n", " ").left(80)
		_try_add_submission(sender)


@rpc("any_peer", "call_remote")
func _receive_ranking(round_id: int, ranking: Array) -> void:
	var sender: int = Fusion.get_rpc_sender()
	if round_id == _round_id and not _rankings.has(sender):
		_rankings[sender] = ranking.filter(func(id: Variant) -> bool: return id is int)
		_try_add_ranking(sender)
