class_name PauseMenu
extends Control
## The round keeps running behind this menu. PLACEHOLDER look and text.

signal leave_pressed

@onready var _resume_button: Button = %ResumeButton
@onready var _fullscreen_button: Button = %FullscreenButton
@onready var _volume: HSlider = %Volume
@onready var _leave_button: Button = %PauseLeaveButton


func _ready() -> void:
	theme = UiTheme.get_theme()
	hide()
	_resume_button.pressed.connect(hide)
	_leave_button.pressed.connect(leave_pressed.emit)
	_fullscreen_button.pressed.connect(_on_fullscreen_pressed)
	_volume.value_changed.connect(_on_volume_changed)


func toggle() -> void:
	visible = not visible
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_fullscreen_pressed() -> void:
	var is_full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if is_full else DisplayServer.WINDOW_MODE_FULLSCREEN
	)


func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(value))
