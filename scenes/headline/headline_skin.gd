class_name HeadlineSkin
extends Control
## Base class for a visual style of the headline round.
## HeadlineRound owns the rules and timers; a skin only draws and reports player input.
## Each show_*() call rebuilds the screen from scratch.

signal headline_confirmed(text: String)
## Player ids, best first.
signal ranking_confirmed(ranking: Array[int])
signal continue_pressed

const ANTON: FontFile = preload("res://assets/fonts/Anton-Regular.ttf")
const BLACKLETTER: FontFile = preload("res://assets/fonts/UnifrakturMaguntia-Book.ttf")
const SERIF: FontFile = preload("res://assets/fonts/OldStandard-Regular.ttf")
const SERIF_BOLD: FontFile = preload("res://assets/fonts/OldStandard-Bold.ttf")
const INTER: FontFile = preload("res://assets/fonts/Inter-Variable.ttf")

var max_headline_length: int = 80
var local_player_id: int = 0
var local_player_name: String = ""

var _headline_edit: TextEdit
## Submissions shown in the ranking screen, in display order.
var _rank_candidates: Array[HeadlineSubmission] = []
## Player ids the player has clicked so far, best first.
var _rank_order: Array[int] = []


# --- Overridden by each skin -------------------------------------------------

func show_writing(_photo: Texture2D) -> void:
	pass


## done_ids: players that already submitted (headline, or ranking when voting is true).
func show_waiting(_players: Dictionary, _done_ids: Array, _voting: bool) -> void:
	pass


func show_ranking(submissions: Array[HeadlineSubmission]) -> void:
	_rank_candidates = submissions
	_rank_order.clear()


## standings: see HeadlineRound._build_standings().
func show_results(_standings: Array[Dictionary]) -> void:
	pass


func set_time_left(_seconds: float) -> void:
	pass


## Called whenever _rank_order changes, so the skin can update rank badges.
func _refresh_rank_marks() -> void:
	pass


# --- Shared behaviour ---------------------------------------------------------

func get_headline_text() -> String:
	return _headline_edit.text if _headline_edit else ""


## The player's ranking; anything not clicked yet goes last, in display order.
func get_ranking() -> Array[int]:
	var result: Array[int] = _rank_order.duplicate()
	for sub: HeadlineSubmission in _rank_candidates:
		if sub.player_id not in result:
			result.append(sub.player_id)
	return result


func is_ranking_complete() -> bool:
	return _rank_order.size() == _rank_candidates.size()


## Click once to give the next free rank; click again to take it back.
func _toggle_rank(player_id: int) -> void:
	if player_id in _rank_order:
		_rank_order.erase(player_id)
	else:
		_rank_order.append(player_id)
	_refresh_rank_marks()


func _confirm_ranking() -> void:
	ranking_confirmed.emit(get_ranking())


func _confirm_headline() -> void:
	headline_confirmed.emit(get_headline_text())


func _clear() -> void:
	_headline_edit = null
	for child: Node in get_children():
		child.queue_free()


# --- Small UI helpers ---------------------------------------------------------

## A wrapping headline editor: Enter submits, length is capped.
func _make_headline_editor(font: Font, font_size: int, color: Color, placeholder: String, uppercase: bool) -> TextEdit:
	var edit := TextEdit.new()
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.placeholder_text = placeholder
	edit.scroll_fit_content_height = true
	edit.add_theme_font_override("font", font)
	edit.add_theme_font_size_override("font_size", font_size)
	edit.add_theme_color_override("font_color", color)
	edit.add_theme_color_override("font_placeholder_color", Color(color, 0.35))
	edit.add_theme_color_override("caret_color", color)
	edit.add_theme_constant_override("line_spacing", -font_size / 4)
	edit.add_theme_color_override("selection_color", Color(color, 0.2))
	var empty := StyleBoxEmpty.new()
	for state: String in ["normal", "focus", "read_only"]:
		edit.add_theme_stylebox_override(state, empty)
	edit.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("ui_text_newline") or event.is_action_pressed("ui_text_newline_blank"):
			edit.accept_event()
			_confirm_headline()
	)
	edit.text_changed.connect(func() -> void:
		var fixed: String = edit.text.replace("\n", " ")
		if uppercase:
			fixed = fixed.to_upper()
		fixed = fixed.left(max_headline_length)
		if fixed != edit.text:
			var col: int = edit.get_caret_column()
			edit.text = fixed
			edit.set_caret_column(mini(col, fixed.length()))
	)
	_headline_edit = edit
	edit.ready.connect(func() -> void: edit.grab_focus.call_deferred())
	return edit


static func _label(text: String, font: Font, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func _box(bg: Color, radius: int = 0, border: int = 0, border_color: Color = Color.BLACK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = border_color
	sb.anti_aliasing = true
	return sb


static func _photo_rect(photo: Texture2D, min_size: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = photo
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.custom_minimum_size = min_size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func _wrapping(label: Label) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 1  # let the container decide the width
	label.add_theme_constant_override("line_spacing", -label.get_theme_font_size("font_size") / 4)
	return label


static func _headline_or_blank(headline: String, blank_text: String) -> String:
	return headline if not headline.is_empty() else blank_text


static func _format_time(seconds: float) -> String:
	var s: int = ceili(seconds)
	return "%d:%02d" % [s / 60, s % 60]


static func _ordinal(n: int) -> String:
	if n % 100 in [11, 12, 13]:
		return "%dth" % n
	match n % 10:
		1: return "%dst" % n
		2: return "%dnd" % n
		3: return "%drd" % n
	return "%dth" % n


static func _set_mouse_ignore_recursive(node: Node) -> void:
	for child: Node in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_mouse_ignore_recursive(child)
