class_name Game
extends Node3D
## The whole game: lobby -> photo phase -> headlines, voting and results -> lobby.
## The host starts rounds; everything else follows from messages and the shared clock.

enum Phase { MENU, LOBBY, PHOTO, HEADLINES }

const PLAYER_SCENE: PackedScene = preload("res://scenes/game/net_player.tscn")
const BLANK_PHOTO_SIZE := Vector2i(640, 400)
## "I'm done taking photos". Added at runtime like the other actions, unless the Input Map has it.
const ACTION_DONE: StringName = &"photo_done"
const HIT_NOTICED_RADIUS: float = 14.0  # PLACEHOLDER: value TBD by team

## Photo phase length, set by the team: 2 minutes.
@export var photo_seconds: float = 120.0
# PLACEHOLDER tuning values, to be set by the team.
@export var writing_seconds: float = 60.0
@export var ranking_seconds: float = 60.0
@export var headline_style: HeadlineRound.Style = HeadlineRound.Style.NEWSPAPER
## How long the host waits for missing headlines and photos after the writing time.
@export var grace_seconds: float = 20.0
## How long the host waits for missing rankings after the ranking time.
@export var results_grace_seconds: float = 3.0
@export var spawn_spacing: float = 1.5

var phase: Phase = Phase.MENU

var _round_id: int = 0
var _round_players: Array[int] = []
var _photo_end: float = 0.0
## Shared-clock deadlines of the headline round; _ranking_end is 0 until ranking starts.
var _writing_end: float = 0.0
var _ranking_end: float = 0.0
var _player: NetPlayer
var _headlines: NetHeadlineRound
## Players who said they're done taking photos.
var _photo_done: Dictionary[int, bool] = {}
## What arrived from the others this round: player id -> value.
var _photos: Dictionary[int, Texture2D] = {}
var _texts: Dictionary[int, String] = {}
var _rankings: Dictionary[int, Array] = {}

@onready var _session: Session = $Session
@onready var _crowd: CrowdSync = $CrowdSync
@onready var _life: CityLife = $CityLife
@onready var _car_hits: CarHits = $CarHits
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
	_add_default_input_actions()
	_spawner.add_spawnable_scene(PLAYER_SCENE)
	_spawner.spawned.connect(_on_player_spawned)
	_crowd.life = _life
	_car_hits.life = _life
	_session.joined.connect(_on_joined)
	_session.left.connect(_on_left)
	_session.status_changed.connect(_menu.show_status)
	_session.room_list_changed.connect(_menu.show_rooms)
	_session.list_connection_changed.connect(_menu.show_list_connection)
	_session.roster_changed.connect(_on_roster_changed)
	_session.player_gone.connect(_on_player_gone)
	_session.host_changed.connect(_on_host_changed)
	_menu.host_pressed.connect(_session.host_game)
	_menu.join_pressed.connect(_session.join_game)
	_menu.start_pressed.connect(start_round)
	_menu.leave_pressed.connect(_session.leave)
	_pause.leave_pressed.connect(_session.leave)
	_pause.visibility_changed.connect(_on_pause_toggled)
	_photo_mode.aiming_changed.connect(_on_aiming_changed)
	_photo_mode.photo_taken.connect(_hud.flash)
	_photo_mode.album_changed.connect(_hud.show_album)
	_photo_share.photo_received.connect(_on_photo_received)
	_enter_menu("")


func _exit_tree() -> void:
	Fusion.unregister_broadcast_receiver(self)


func _process(_delta: float) -> void:
	match phase:
		Phase.PHOTO:
			var left: float = _photo_end - Fusion.get_network_time()
			_hud.set_time_left(left)
			if is_instance_valid(_player):
				_hud.set_stamina(_player.stamina, _player.is_exhausted)
			if left <= 0.0:
				_begin_headlines(_photo_end + writing_seconds)
			elif _session.is_host() and _all_have(_photo_done):
				_host_end_photo_early()
		Phase.HEADLINES:
			_update_headlines()


func _unhandled_input(event: InputEvent) -> void:
	if phase != Phase.PHOTO:
		return
	if event.is_action_pressed("ui_cancel"):
		_pause.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_DONE) and not _pause.visible:
		_mark_local_done()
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
	_session.browse()


func _enter_lobby() -> void:
	phase = Phase.LOBBY
	_crowd.stop()
	_end_photo()
	_end_headlines()
	_menu_camera.make_current()
	_session.set_room_open(true)
	_refresh_lobby()


func _refresh_lobby() -> void:
	_menu.show_lobby(
		_session.room_code, _session.names, _session.local_id(), _session.is_host(),
		_session.max_players, _session.is_room_public()
	)


func _begin_photo(round_id: int, player_ids: Array, end_time: float) -> void:
	_end_photo()
	_end_headlines()
	phase = Phase.PHOTO
	_round_id = round_id
	_round_players.assign(player_ids)
	_photo_end = end_time
	_photo_done.clear()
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
	_player.knocked_over.connect(_on_local_player_hit)
	_car_hits.player = _player
	_photo_mode.begin(_player)


func _spawn_position() -> Vector3:
	var spawn: Marker3D = $Town/PlayerSpawn
	var place: int = maxi(_round_players.find(_session.local_id()), 0)
	var at: Vector3 = spawn.position + Vector3(place * spawn_spacing, 0, 0)
	return TownPlan.ground(at.x, at.z, TownPlan.CURB + 0.1)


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
	_car_hits.player = null


func _begin_headlines(writing_end: float) -> void:
	var image: Image = _photo_mode.chosen_photo()
	if image == null:
		image = _blank_image()
	_end_photo()
	_crowd.stop()
	phase = Phase.HEADLINES
	_writing_end = writing_end
	_ranking_end = 0.0
	_menu_camera.make_current()
	_headlines = NetHeadlineRound.new()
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
	_headlines.set_seconds_left(_writing_end - Fusion.get_network_time())
	_photo_share.send(_round_id, image)
	# Others may have been faster.
	for id: int in _round_players:
		_try_add_submission(id)
		_try_add_ranking(id)


## Shows the shared-clock timers; the host also decides when everyone moves on.
func _update_headlines() -> void:
	var now: float = Fusion.get_network_time()
	if _ranking_end == 0.0:
		_headlines.set_seconds_left(_writing_end - now)
	else:
		_headlines.set_seconds_left(_ranking_end - now)
	if not _session.is_host():
		return
	if _ranking_end == 0.0:
		var all_in: bool = _all_have(_texts) and _all_photos_here()
		if all_in or now > _writing_end + grace_seconds:
			_host_start_ranking()
		return
	# Only from the ranking screens, so the results are sent once.
	var ranking_phases: Array[HeadlineRound.Phase] = [HeadlineRound.Phase.RANKING, HeadlineRound.Phase.WAITING_FOR_RANKINGS]
	if _headlines.phase not in ranking_phases:
		return
	if _all_have(_rankings) or now > _ranking_end + results_grace_seconds:
		_host_show_results()


## True when every player still in the round has an entry in the dictionary.
func _all_have(entries: Dictionary) -> bool:
	for id: int in _round_players:
		if not entries.has(id):
			return false
	return true


## Only the host's own view, but a good sign the others have the photos too.
func _all_photos_here() -> bool:
	for id: int in _round_players:
		if id != _session.local_id() and not _photos.has(id):
			return false
	return true


func _mark_local_done() -> void:
	var id: int = _session.local_id()
	if _photo_done.has(id):
		return
	_photo_done[id] = true
	Fusion.rpc(_receive_photo_done, _round_id)
	_show_done_count()


func _show_done_count() -> void:
	var done: int = 0
	for id: int in _round_players:
		if _photo_done.has(id):
			done += 1
	# PLACEHOLDER text.
	if _photo_done.has(_session.local_id()):
		_hud.set_done_text("Done - waiting for others (%d/%d)" % [done, _round_players.size()])
	elif done > 0:
		_hud.set_done_text("%d/%d done" % [done, _round_players.size()])
	else:
		_hud.set_done_text("")


func _host_end_photo_early() -> void:
	var writing_end: float = Fusion.get_network_time() + writing_seconds
	Fusion.rpc(_receive_photo_end, _round_id, writing_end)
	_begin_headlines(writing_end)


## Host only: everyone ranks the same headlines, so the host sends them.
func _host_start_ranking() -> void:
	var ids: Array = []
	var texts: Array = []
	for id: int in _round_players:
		ids.append(id)
		texts.append(_texts.get(id, ""))
	var ranking_end: float = Fusion.get_network_time() + ranking_seconds
	Fusion.rpc(_receive_ranking_start, _round_id, ids, texts, ranking_end)
	_start_ranking(ids, texts, ranking_end)


func _start_ranking(ids: Array, texts: Array, ranking_end: float) -> void:
	if _headlines == null or _ranking_end != 0.0:
		return
	_ranking_end = ranking_end
	for i: int in ids.size():
		var id: int = ids[i]
		_texts[id] = texts[i]
		if id != _session.local_id() and not _photos.has(id):
			_photos[id] = ImageTexture.create_from_image(_blank_image())
		_try_add_submission(id)
	_headlines.advance_to_ranking()


## Host only: everyone sees the results of the same rankings.
## Sent flat: voter, count, ranked ids..., voter, count, ...
func _host_show_results() -> void:
	var flat: Array = []
	for voter: int in _rankings:
		if voter in _round_players:
			flat.append(voter)
			flat.append(_rankings[voter].size())
			flat.append_array(_rankings[voter])
	Fusion.rpc(_receive_results, _round_id, flat)
	_show_results(flat)


func _show_results(flat: Array) -> void:
	if _headlines == null or _ranking_end == 0.0:
		return
	var rankings: Dictionary = {}
	var i: int = 0
	while i + 1 < flat.size():
		var voter: int = flat[i]
		var count: int = flat[i + 1]
		var ranking: Array[int] = []
		ranking.assign(Array(flat.slice(i + 2, i + 2 + count)))
		rankings[voter] = ranking
		i += 2 + count
	_headlines.advance_to_results(rankings)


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
			_photo_done.erase(id)
			_show_done_count()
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


func _on_aiming_changed(aiming: bool) -> void:
	_hud.set_aiming(aiming)
	if is_instance_valid(_player):
		_player.sprint_allowed = not aiming


func _on_local_player_hit() -> void:
	_hud.show_message("Ouch!")  # PLACEHOLDER text.
	Fusion.rpc(_receive_player_hit)
	_show_hit_to_crowd(_player)


## The host's crowd notices a player lying in the street.
func _show_hit_to_crowd(player: NetPlayer) -> void:
	if _session.is_host() and _life.is_running():
		var at: Vector3 = _life.layout.flattened(player.global_position)
		_life.emit_stimulus(&"spectacle", at, HIT_NOTICED_RADIUS)


func _on_headline_submitted(headline: String) -> void:
	# Kept locally too: if this client becomes the host, it sends everyone's headlines.
	_texts[_session.local_id()] = headline.replace("\n", " ").left(80)
	Fusion.rpc(_receive_headline, _round_id, headline)


func _on_ranking_submitted(ranking: Array[int]) -> void:
	_rankings[_session.local_id()] = Array(ranking)
	Fusion.rpc(_receive_ranking, _round_id, Array(ranking))


func _sent_by_host() -> bool:
	var room: FusionRoom = Fusion.get_room()
	return room != null and Fusion.get_rpc_sender() == room.master_client_id


## Like PhotoMode: actions already in Project Settings > Input Map are left untouched.
func _add_default_input_actions() -> void:
	if InputMap.has_action(ACTION_DONE):
		return
	InputMap.add_action(ACTION_DONE)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ENTER  # PLACEHOLDER: key TBD by team.
	InputMap.action_add_event(ACTION_DONE, key)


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


@rpc("any_peer", "call_remote")
func _receive_player_hit() -> void:
	if phase != Phase.PHOTO:
		return
	for child: Node in _players.get_children():
		var player := child as NetPlayer
		if player != null and player.owner_id() == Fusion.get_rpc_sender():
			player.show_stun()
			_show_hit_to_crowd(player)


@rpc("any_peer", "call_remote")
func _receive_photo_done(round_id: int) -> void:
	if round_id == _round_id and phase == Phase.PHOTO:
		_photo_done[Fusion.get_rpc_sender()] = true
		_show_done_count()


@rpc("any_peer", "call_remote")
func _receive_photo_end(round_id: int, writing_end: float) -> void:
	if _sent_by_host() and round_id == _round_id and phase == Phase.PHOTO:
		_begin_headlines(writing_end)


@rpc("any_peer", "call_remote")
func _receive_ranking_start(round_id: int, ids: Array, texts: Array, ranking_end: float) -> void:
	if not _sent_by_host() or round_id != _round_id or ids.size() != texts.size():
		return
	if phase == Phase.PHOTO:
		# Our photo clock is behind the host's; catch up.
		_begin_headlines(Fusion.get_network_time())
	if phase == Phase.HEADLINES:
		_start_ranking(ids, texts, ranking_end)


@rpc("any_peer", "call_remote")
func _receive_results(round_id: int, flat: Array) -> void:
	if _sent_by_host() and round_id == _round_id and phase == Phase.HEADLINES:
		_show_results(flat)
