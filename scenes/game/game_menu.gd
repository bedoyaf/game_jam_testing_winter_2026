class_name GameMenu
extends Control
## Title screen and lobby. PLACEHOLDER look and text until the team designs them.

signal host_pressed(player_name: String)
signal join_pressed(code: String, player_name: String)
signal start_pressed
signal leave_pressed

@onready var _status: Label = %Status
@onready var _connect_box: Control = %ConnectBox
@onready var _name_edit: LineEdit = %NameEdit
@onready var _host_button: Button = %HostButton
@onready var _code_edit: LineEdit = %CodeEdit
@onready var _join_button: Button = %JoinButton
@onready var _lobby_box: Control = %LobbyBox
@onready var _code_label: Label = %CodeLabel
@onready var _player_list: Label = %PlayerList
@onready var _start_button: Button = %StartButton
@onready var _leave_button: Button = %LeaveButton


func _ready() -> void:
	_name_edit.max_length = Session.MAX_NAME_LENGTH
	_host_button.pressed.connect(_on_host_pressed)
	_join_button.pressed.connect(_on_join_pressed)
	_code_edit.text_submitted.connect(func(_text: String) -> void: _on_join_pressed())
	_start_button.pressed.connect(start_pressed.emit)
	_leave_button.pressed.connect(leave_pressed.emit)


func show_connect(message: String) -> void:
	show()
	_connect_box.show()
	_lobby_box.hide()
	_set_busy(false)
	_status.text = message


func show_lobby(code: String, names: Dictionary[int, String], local_id: int, is_host: bool) -> void:
	show()
	_connect_box.hide()
	_lobby_box.show()
	_status.text = "" if is_host else "Waiting for the host to start..."
	_code_label.text = "Room code: %s" % code
	var lines: PackedStringArray = []
	for id: int in names:
		lines.append("%s%s" % [names[id], " (you)" if id == local_id else ""])
	_player_list.text = "\n".join(lines)
	_start_button.visible = is_host


func show_status(text: String) -> void:
	_status.text = text
	_set_busy(text.ends_with("..."))


func _set_busy(busy: bool) -> void:
	_host_button.disabled = busy
	_join_button.disabled = busy


func _on_host_pressed() -> void:
	host_pressed.emit(_name_edit.text)


func _on_join_pressed() -> void:
	join_pressed.emit(_code_edit.text, _name_edit.text)
