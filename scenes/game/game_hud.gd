class_name GameHud
extends Control
## Timer, control hints and photo album. PLACEHOLDER look and text.

const HINT_WALKING: String = "Click: look around    WASD: walk    F: use the phone    Enter: I'm done    Esc: pause"
const HINT_AIMING: String = "Click or Space: take photo    1-5: pick photo    F: put the phone away    Enter: I'm done"
const THUMBNAIL_SIZE := Vector2(112, 70)
const MESSAGE_SECONDS: float = 4.0

var _message_left: float = 0.0
## Shown next to the timer, e.g. "2/3 done".
var _done_text: String = ""

@onready var _timer: Label = %Timer
@onready var _hint: Label = %Hint
@onready var _message: Label = %Message
@onready var _frame: Control = %Frame
@onready var _album: HBoxContainer = %Album


func begin() -> void:
	show()
	set_aiming(false)
	_message.text = ""
	_done_text = ""


func set_time_left(seconds: float) -> void:
	var whole: int = maxi(ceili(seconds), 0)
	_timer.text = "%d:%02d" % [whole / 60, whole % 60]
	if not _done_text.is_empty():
		_timer.text += "    " + _done_text


func set_done_text(text: String) -> void:
	_done_text = text


func set_aiming(aiming: bool) -> void:
	_frame.visible = aiming
	_hint.text = HINT_AIMING if aiming else HINT_WALKING


func show_message(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS


func show_album(album: Array[Texture2D], selected: int) -> void:
	for child: Node in _album.get_children():
		child.queue_free()
	for i: int in album.size():
		var column := VBoxContainer.new()
		var photo := TextureRect.new()
		photo.texture = album[i]
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.custom_minimum_size = THUMBNAIL_SIZE
		photo.modulate.a = 1.0 if i == selected else 0.5
		var label := Label.new()
		label.text = "%d%s" % [i + 1, " (picked)" if i == selected else ""]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(photo)
		column.add_child(label)
		_album.add_child(column)


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.text = ""
