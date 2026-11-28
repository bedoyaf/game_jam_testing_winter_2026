extends Control
## Offline playtest for the headline round: fakes the other players with bots.
## TEST ONLY. The real multiplayer layer replaces this script.
## Run: godot --path . res://scenes/headline/headline_playtest.tscn

const TEST_PHOTO_DIR := "res://assets/sprites/test_photos/"
## Test data: bot headlines paired with the generated test photos.
const BOT_ENTRIES: Array[Dictionary] = [
	{"photo": "pigeon_on_car", "headline": "Local pigeon claims sedan. Owner 'too scared' to argue"},
	{"photo": "giant_mosquito", "headline": "Scientists baffled: mosquito now taller than City Hall"},
	{"photo": "cat_on_lamp", "headline": "Cat seizes control of streetlight. Mayor 'monitoring situation'"},
	{"photo": "ducks_traffic", "headline": "Duck mafia brings downtown to its knees"},
	{"photo": "dog_chasing_bus", "headline": "Dog finally catches bus. What happens next will shock you"},
	{"photo": "banana_fountain", "headline": "Banana peel strikes again! Experts warn of fruit epidemic"},
]
const BOT_NAMES: Array[String] = ["Nosy Nora", "Scoop Steve", "Paparazzi Pat", "Gossip Gil", "Flash Fiona", "Rumor Rudy"]
const LOCAL_ID := 1

@export var style: HeadlineRound.Style = HeadlineRound.Style.NEWSPAPER
@export_range(1, 6) var bot_count: int = 3
@export var writing_time_sec: float = 60.0
@export var ranking_time_sec: float = 60.0
## Bots act at a random moment within this many seconds, so testing stays quick.
@export var bot_max_delay_sec: float = 12.0

var _round: HeadlineRound
var _bot_ids: Array[int] = []

@onready var _style_button: Button = %StyleButton
@onready var _restart_button: Button = %RestartButton


func _ready() -> void:
	_style_button.pressed.connect(_on_style_pressed)
	_restart_button.pressed.connect(_start)
	_start()


func _start() -> void:
	if _round:
		_round.queue_free()
	_round = HeadlineRound.new()
	_round.style = style
	_round.writing_time_sec = writing_time_sec
	_round.ranking_time_sec = ranking_time_sec
	_round.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_round)
	move_child(_round, 0)  # keep the debug buttons on top
	_round.phase_changed.connect(_on_phase_changed)
	_round.continue_requested.connect(_start)
	_style_button.text = "Style: %s" % HeadlineRound.Style.keys()[style].capitalize()

	var entries: Array[Dictionary] = BOT_ENTRIES.duplicate()
	entries.shuffle()
	var players: Dictionary = {LOCAL_ID: "Ace Reporter"}
	_bot_ids.clear()
	for i: int in bot_count:
		var id: int = LOCAL_ID + 1 + i
		players[id] = BOT_NAMES[i]
		_bot_ids.append(id)
	var local_photo: Texture2D = _load_photo(entries[bot_count].photo)
	_round.start_round(LOCAL_ID, players, local_photo)

	# Bots file their headlines at random times during the writing phase.
	for i: int in bot_count:
		var entry: Dictionary = entries[i]
		_after(randf_range(2.0, bot_max_delay_sec), _round.add_submission.bind(_bot_ids[i], entry.headline, _load_photo(entry.photo)))


## Bots start voting as soon as the ranking phase begins.
func _on_phase_changed(phase: HeadlineRound.Phase) -> void:
	if phase != HeadlineRound.Phase.RANKING:
		return
	for id: int in _bot_ids:
		var others: Array[int] = []
		for other: int in [LOCAL_ID] + _bot_ids:
			if other != id:
				others.append(other)
		others.shuffle()
		_after(randf_range(2.0, bot_max_delay_sec), _round.add_ranking.bind(id, others))


func _after(seconds: float, callback: Callable) -> void:
	var round_at_start: HeadlineRound = _round
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if is_instance_valid(round_at_start) and round_at_start == _round:
			callback.call()
	)


func _on_style_pressed() -> void:
	style = HeadlineRound.Style.PHONE if style == HeadlineRound.Style.NEWSPAPER else HeadlineRound.Style.NEWSPAPER
	_start()


static func _load_photo(photo_name: String) -> Texture2D:
	return load(TEST_PHOTO_DIR + photo_name + ".jpg")
