class_name GameMenu
extends Control
## Title screen and lobby. PLACEHOLDER look and text until the team designs them.

signal host_pressed(player_name: String, is_public: bool)
signal join_pressed(code: String, player_name: String)
signal start_pressed
signal leave_pressed

var _busy: bool = false

@onready var _status: Label = %Status
@onready var _connect_box: Control = %ConnectBox
@onready var _name_edit: LineEdit = %NameEdit
@onready var _host_button: Button = %HostButton
@onready var _private_button: Button = %PrivateButton
@onready var _room_list: VBoxContainer = %RoomList
@onready var _rooms_hint: Label = %RoomsHint
@onready var _code_caption: Label = %CodeCaption
@onready var _code_edit: LineEdit = %CodeEdit
@onready var _join_button: Button = %JoinButton
@onready var _lobby_box: Control = %LobbyBox
@onready var _code_label: Label = %CodeLabel
@onready var _players_header: Label = %PlayersHeader
@onready var _player_list: Label = %PlayerList
@onready var _start_button: Button = %StartButton
@onready var _leave_button: Button = %LeaveButton


func _ready() -> void:
	theme = UiTheme.get_theme()
	_name_edit.max_length = Session.MAX_NAME_LENGTH
	_code_edit.max_length = Session.CODE_LENGTH
	_host_button.pressed.connect(_on_host_pressed.bind(true))
	_private_button.pressed.connect(_on_host_pressed.bind(false))
	_join_button.pressed.connect(_on_join_pressed)
	# Enter in the name field moves on: to Join if a code is typed, otherwise to Host.
	_name_edit.text_submitted.connect(func(_text: String) -> void: _focus_next_action())
	_code_edit.text_changed.connect(_on_code_changed)
	_code_edit.text_submitted.connect(func(_text: String) -> void: _on_join_pressed())
	_start_button.pressed.connect(start_pressed.emit)
	_leave_button.pressed.connect(leave_pressed.emit)
	_update_buttons()


func show_connect(message: String) -> void:
	show()
	_connect_box.show()
	_lobby_box.hide()
	_set_busy(false)
	_set_status(message)
	if _name_edit.text.strip_edges().is_empty():
		_name_edit.grab_focus()
	else:
		_focus_next_action()


func show_lobby(
	code: String, names: Dictionary[int, String], local_id: int, is_host: bool,
	max_players: int = 0, is_public: bool = false
) -> void:
	show()
	_connect_box.hide()
	_lobby_box.show()
	_set_status("" if is_host else "Waiting for the host to start...")
	_code_label.text = code
	# PLACEHOLDER texts.
	_code_caption.text = (
		"Public game - anyone can join, or share the code" if is_public
		else "Private game - share the code with your friends"
	)
	if max_players > 0:
		_players_header.text = "Players (%d/%d)" % [names.size(), max_players]
	else:
		_players_header.text = "Players (%d)" % names.size()
	var lines: PackedStringArray = []
	for id: int in names:
		lines.append("%s%s" % [names[id], "  (you)" if id == local_id else ""])
	_player_list.text = "\n".join(lines)
	_start_button.visible = is_host
	if is_host:
		_start_button.grab_focus()
	else:
		_leave_button.grab_focus()


## Fills the list of public games.
func show_rooms(rooms: Array[Session.RoomInfo]) -> void:
	for child: Node in _room_list.get_children():
		child.queue_free()
	_rooms_hint.visible = rooms.is_empty()
	_rooms_hint.text = "No public games right now.\nHost one!"
	for room: Session.RoomInfo in rooms:
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 44)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s's game   %d/%d" % [room.host_name, room.players, room.max_players]
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.disabled = _busy
		button.pressed.connect(_on_room_pressed.bind(room.code))
		_room_list.add_child(button)


func show_list_connection(connected: bool) -> void:
	show_rooms([])
	_rooms_hint.text = "Looking for games..." if connected else "Connecting..."


func show_status(text: String) -> void:
	_set_status(text)
	_set_busy(text.ends_with("..."))


func _set_busy(busy: bool) -> void:
	_busy = busy
	_name_edit.editable = not busy
	_code_edit.editable = not busy
	_update_buttons()


func _update_buttons() -> void:
	_host_button.disabled = _busy
	_private_button.disabled = _busy
	for child: Node in _room_list.get_children():
		(child as Button).disabled = _busy
	_join_button.disabled = _busy or _code_edit.text.strip_edges().is_empty()


func _focus_next_action() -> void:
	if _code_edit.text.strip_edges().is_empty():
		_host_button.grab_focus()
	else:
		_join_button.grab_focus()


## Room codes are upper-case letters; fix what is typed so players don't have to.
func _on_code_changed(text: String) -> void:
	var clean: String = ""
	for character: String in text.to_upper():
		if character >= "A" and character <= "Z":
			clean += character
	if clean != text:
		var caret: int = _code_edit.caret_column
		_code_edit.text = clean
		_code_edit.caret_column = mini(caret, clean.length())
	_update_buttons()


func _on_host_pressed(is_public: bool) -> void:
	host_pressed.emit(_name_edit.text, is_public)


func _on_room_pressed(code: String) -> void:
	if not _busy:
		join_pressed.emit(code, _name_edit.text)


func _on_join_pressed() -> void:
	if _join_button.disabled:
		return
	join_pressed.emit(_code_edit.text, _name_edit.text)


## An empty status line is hidden, so it doesn't leave a gap under the title.
func _set_status(text: String) -> void:
	_status.text = text
	_status.visible = not text.is_empty()
