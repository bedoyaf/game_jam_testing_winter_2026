class_name GameHud
extends Control
## Timer, control hints and photo album. PLACEHOLDER look and text.

const HINT_WALKING: String = "Click: look around    WASD: walk    Shift: run    F: use the phone    Enter: I'm done    Esc: pause"
const HINT_AIMING: String = "Click or Space: take photo    1-3: pick photo    F: put the phone away    Enter: I'm done"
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
@onready var _stamina: ProgressBar = %Stamina
@onready var _flash: ColorRect = %Flash


func _ready() -> void:
	theme = UiTheme.get_theme()


func begin() -> void:
	show()
	set_aiming(false)
	_message.hide()
	_done_text = ""
	_stamina.modulate.a = 0.0


func set_time_left(seconds: float) -> void:
	var whole: int = maxi(ceili(seconds), 0)
	_timer.text = "%d:%02d" % [whole / 60, whole % 60]
	if not _done_text.is_empty():
		_timer.text += "    " + _done_text


func set_done_text(text: String) -> void:
	_done_text = text


func set_aiming(aiming: bool) -> void:
	_frame.visible = aiming
	# The album takes its place.
	_stamina.visible = not aiming
	_hint.text = HINT_AIMING if aiming else HINT_WALKING


## The bar only shows while stamina isn't full, and reddens when it ran out.
func set_stamina(amount: float, exhausted: bool) -> void:
	_stamina.value = amount
	var wanted: float = 1.0 if amount < 0.999 else 0.0
	var faded: float = move_toward(_stamina.modulate.a, wanted, get_process_delta_time() * 4.0)
	_stamina.modulate = Color(1.0, 0.55, 0.5, faded) if exhausted else Color(1, 1, 1, faded)


func flash() -> void:
	_flash.modulate.a = 0.85
	create_tween().tween_property(_flash, "modulate:a", 0.0, 0.35)


func show_message(text: String) -> void:
	_message.text = text
	_message.show()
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
		var frame := PanelContainer.new()
		frame.theme_type_variation = UiTheme.PRINT
		frame.modulate.a = 1.0 if i == selected else 0.6
		frame.add_child(photo)
		var label := Label.new()
		label.theme_type_variation = UiTheme.ON_SCENE
		label.text = "%d%s" % [i + 1, " (picked)" if i == selected else ""]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(frame)
		column.add_child(label)
		_album.add_child(column)


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.hide()
