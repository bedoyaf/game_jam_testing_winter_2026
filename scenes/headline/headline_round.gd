class_name HeadlineRound
extends Control
## The post-photo part of a round: write headline → wait → rank others → results.
##
## Networking hooks (for whoever wires up multiplayer):
##   Call down:  start_round(), add_submission(), add_ranking()
##   Signal up:  headline_submitted, ranking_submitted, round_finished, continue_requested
## The local player's own submission/ranking is added automatically; the network layer
## only needs to forward the local signals to others and feed remote data back in.

signal phase_changed(new_phase: Phase)
signal headline_submitted(headline: String)
## Player ids of the OTHER players, best first.
signal ranking_submitted(ranking: Array[int])
signal round_finished(standings: Array[Dictionary])
## Player pressed the "next" button on the results screen.
signal continue_requested

enum Phase { IDLE, WRITING, WAITING_FOR_HEADLINES, RANKING, WAITING_FOR_RANKINGS, RESULTS }
enum Style { NEWSPAPER, PHONE }

@export var style: Style = Style.NEWSPAPER
@export var writing_time_sec: float = 60.0
@export var ranking_time_sec: float = 60.0
@export var max_headline_length: int = 80

var phase: Phase = Phase.IDLE

var _local_id: int = -1
var _players: Dictionary = {}  # player_id -> display name
var _local_photo: Texture2D
var _submissions: Dictionary = {}  # player_id -> HeadlineSubmission
var _rankings: Dictionary = {}  # voter_id -> Array[int]
var _time_left: float = 0.0
var _skin: HeadlineSkin


func _process(delta: float) -> void:
	if phase in [Phase.WRITING, Phase.RANKING, Phase.WAITING_FOR_RANKINGS]:
		_time_left = maxf(_time_left - delta, 0.0)
		_skin.set_time_left(_time_left)
		if _time_left <= 0.0:
			_on_time_up()


## players: player_id -> display name (includes the local player).
func start_round(local_id: int, players: Dictionary, photo: Texture2D) -> void:
	_local_id = local_id
	_players = players.duplicate()
	_local_photo = photo
	_submissions.clear()
	_rankings.clear()
	_make_skin()
	_set_phase(Phase.WRITING)


## Feed in a remote player's photo + headline. Safe to call at any time during the round.
func add_submission(player_id: int, headline: String, photo: Texture2D) -> void:
	if not _players.has(player_id) or _submissions.has(player_id):
		return
	_submissions[player_id] = HeadlineSubmission.new(player_id, _players[player_id], photo, headline)
	if phase == Phase.WAITING_FOR_HEADLINES:
		_skin.show_waiting(_players, _submissions.keys(), false)
	_check_all_headlines_in()


## Feed in a remote player's ranking (player ids, best first).
func add_ranking(voter_id: int, ranking: Array[int]) -> void:
	if not _players.has(voter_id) or _rankings.has(voter_id):
		return
	_rankings[voter_id] = ranking
	if phase == Phase.WAITING_FOR_RANKINGS:
		_skin.show_waiting(_players, _rankings.keys(), true)
	_check_all_rankings_in()


func _make_skin() -> void:
	if _skin:
		_skin.queue_free()
	_skin = NewspaperSkin.new() if style == Style.NEWSPAPER else PhoneSkin.new()
	_skin.max_headline_length = max_headline_length
	_skin.local_player_id = _local_id
	_skin.local_player_name = _players[_local_id]
	_skin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_skin)
	_skin.headline_confirmed.connect(_submit_local_headline)
	_skin.ranking_confirmed.connect(_submit_local_ranking)
	_skin.continue_pressed.connect(continue_requested.emit)


func _set_phase(new_phase: Phase) -> void:
	phase = new_phase
	match phase:
		Phase.WRITING:
			_time_left = writing_time_sec
			_skin.show_writing(_local_photo)
		Phase.WAITING_FOR_HEADLINES:
			_skin.show_waiting(_players, _submissions.keys(), false)
		Phase.RANKING:
			_time_left = ranking_time_sec
			_skin.show_ranking(_others_submissions())
		Phase.WAITING_FOR_RANKINGS:
			_skin.show_waiting(_players, _rankings.keys(), true)
		Phase.RESULTS:
			var standings: Array[Dictionary] = _build_standings()
			_skin.show_results(standings)
			round_finished.emit(standings)
	if phase in [Phase.WRITING, Phase.RANKING, Phase.WAITING_FOR_RANKINGS]:
		_skin.set_time_left(_time_left)
	phase_changed.emit(phase)


func _on_time_up() -> void:
	match phase:
		Phase.WRITING:
			_submit_local_headline(_skin.get_headline_text())
		Phase.RANKING:
			_submit_local_ranking(_skin.get_ranking())
		Phase.WAITING_FOR_RANKINGS:
			_set_phase(Phase.RESULTS)  # missing voters just don't count


func _submit_local_headline(text: String) -> void:
	if phase != Phase.WRITING:
		return
	var headline: String = text.strip_edges()
	_submissions[_local_id] = HeadlineSubmission.new(_local_id, _players[_local_id], _local_photo, headline)
	headline_submitted.emit(headline)
	_set_phase(Phase.WAITING_FOR_HEADLINES)
	_check_all_headlines_in()


func _submit_local_ranking(ranking: Array[int]) -> void:
	if phase != Phase.RANKING:
		return
	_rankings[_local_id] = ranking
	ranking_submitted.emit(ranking)
	_set_phase(Phase.WAITING_FOR_RANKINGS)
	_check_all_rankings_in()


func _check_all_headlines_in() -> void:
	if phase == Phase.WAITING_FOR_HEADLINES and _submissions.size() >= _players.size():
		_set_phase(Phase.RANKING)


func _check_all_rankings_in() -> void:
	if phase == Phase.WAITING_FOR_RANKINGS and _rankings.size() >= _players.size():
		_set_phase(Phase.RESULTS)


func _others_submissions() -> Array[HeadlineSubmission]:
	var result: Array[HeadlineSubmission] = []
	for id: int in _submissions:
		if id != _local_id:
			result.append(_submissions[id])
	result.shuffle()  # don't reveal who submitted first
	return result


func _build_standings() -> Array[Dictionary]:
	var ids: Array[int] = []
	ids.assign(_players.keys())
	var standings: Array[Dictionary] = HeadlineScoring.compute_standings(ids, _rankings)
	for entry: Dictionary in standings:
		var sub: HeadlineSubmission = _submissions.get(entry.player_id)
		entry.player_name = _players[entry.player_id]
		entry.headline = sub.headline if sub else ""
		entry.photo = sub.photo if sub else null
		entry.is_local = entry.player_id == _local_id
	return standings
