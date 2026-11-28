class_name NewspaperSkin
extends HeadlineSkin
## Old-school printed tabloid on an editor's desk.

const DESK := Color("2b2119")
const PAPER := Color("f1e9d6")
const INK := Color("1a1714")
const FADED_INK := Color("5e574d")
const STAMP_RED := Color("c4161c")
const NOTE_YELLOW := Color("f6e27a")
const PAPER_NAME := "The Daily Mosquito"
const MOTTO := "\"All the News That's Fit to Blow Out of Proportion\""
const WEEKDAYS: Array[String] = ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]
const MONTHS: Array[String] = ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST",
	"SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]

var _timer_label: Label
var _progress_label: Label
var _confirm_button: Button
var _cards: Dictionary = {}  # player_id -> { "paper": Control, "stamp": Control, "stamp_label": Label }


func show_writing(photo: Texture2D) -> void:
	_clear()
	var row: HBoxContainer = _desk_with_row()

	var note: PanelContainer = _sticky_note("FROM THE EDITOR:\n\nMake it LOUD.\nMake it HUGE.\nA mosquito is a camel\nif you say it is.\n\n[Enter] sends it to print.")
	row.add_child(_centered(note, true))

	var page: PanelContainer = _paper(720)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	page.add_child(col)
	_add_front_page_header(col, 56)
	col.add_child(_make_headline_editor(ANTON, 44, INK, "TYPE YOUR SHOCKING HEADLINE...", true))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	var photo_col := VBoxContainer.new()
	photo_col.add_child(_framed_photo(photo, Vector2(420, 270)))
	photo_col.add_child(_label("Staff photo. Unretouched, allegedly.", SERIF, 12, FADED_INK))
	body.add_child(photo_col)
	body.add_child(_greek_text(1))
	row.add_child(page)

	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 40)
	side.add_child(_make_timer("PRESS DEADLINE"))
	side.add_child(_stamp_button("SEND TO\nPRINT", _confirm_headline))
	row.add_child(_centered(side, true))


func show_waiting(players: Dictionary, done_ids: Array, voting: bool) -> void:
	_clear()
	var row: HBoxContainer = _desk_with_row()
	var page: PanelContainer = _paper(520)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	page.add_child(col)
	col.add_child(_label(PAPER_NAME, BLACKLETTER, 34, INK, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_rule(3))
	col.add_child(_label("THE EDITORS ARE DELIBERATING" if voting else "STOP THE PRESSES!", ANTON, 38, INK, HORIZONTAL_ALIGNMENT_CENTER))
	var sub: String = "Waiting for every reporter to cast a vote..." if voting \
		else "Waiting for the other reporters to file their stories..."
	col.add_child(_label(sub, SERIF, 16, FADED_INK, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_rule(1))
	for id: int in players:
		var line := HBoxContainer.new()
		line.add_child(_label(players[id], SERIF_BOLD, 22, INK))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(spacer)
		var done: bool = id in done_ids
		var status_text: String = ("VOTED" if voting else "FILED") if done else ("deciding..." if voting else "still writing...")
		var status: Label = _label(status_text, ANTON if done else SERIF, 22 if done else 18, STAMP_RED if done else FADED_INK)
		line.add_child(status)
		col.add_child(line)
	row.add_child(_centered(page, true))


func show_ranking(submissions: Array[HeadlineSubmission]) -> void:
	super(submissions)
	_clear()
	_cards.clear()
	var root: VBoxContainer = _desk_with_column()

	var top := HBoxContainer.new()
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(_label("Pick Tomorrow's Front Page", BLACKLETTER, 44, PAPER))
	titles.add_child(_label("Click the papers from BEST to WORST. Click again to take a stamp back.", SERIF, 18, Color(PAPER, 0.8)))
	top.add_child(titles)
	top.add_child(_make_timer("DEADLINE"))
	root.add_child(top)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var grid := GridContainer.new()
	grid.columns = mini(submissions.size(), 4)
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 28)
	center.add_child(grid)
	var card_width: int = 300 if submissions.size() <= 3 else 240
	for sub: HeadlineSubmission in submissions:
		grid.add_child(_ranking_card(sub, card_width))

	var bottom := HBoxContainer.new()
	_progress_label = _label("", SERIF_BOLD, 20, PAPER)
	_progress_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_progress_label)
	_confirm_button = _stamp_button("PUBLISH VERDICT", _confirm_ranking)
	bottom.add_child(_confirm_button)
	root.add_child(bottom)
	_refresh_rank_marks()


func show_results(standings: Array[Dictionary]) -> void:
	_clear()
	var row: HBoxContainer = _desk_with_row()
	row.add_child(Control.new())
	row.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var winner: Dictionary = standings[0]
	var tie: bool = standings.size() > 1 and standings[1].place == 1
	var page: PanelContainer = _paper(780)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	page.add_child(col)
	_add_front_page_header(col, 50)
	var kicker: String = "EXTRA! EXTRA! IT'S A TIE AT THE TOP!" if tie \
		else "EXTRA! EXTRA! READERS CROWN %s REPORTER OF THE DAY" % winner.player_name.to_upper()
	col.add_child(_label(kicker, SERIF_BOLD, 16, STAMP_RED))

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	col.add_child(body)
	var story := VBoxContainer.new()
	story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story.size_flags_stretch_ratio = 2.0
	body.add_child(story)
	story.add_child(_wrapping(_label(_headline_or_blank(winner.headline, "NO COMMENT.").to_upper(), ANTON, 36, INK)))
	story.add_child(_framed_photo(winner.photo, Vector2(460, 250)))
	story.add_child(_label("Story & photo: %s  ·  %d pts" % [winner.player_name, winner.points], SERIF, 13, FADED_INK))

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	body.add_child(side)
	side.add_child(_label("FINAL STANDINGS", ANTON, 24, INK))
	side.add_child(_rule(2))
	for entry: Dictionary in standings:
		var line := HBoxContainer.new()
		var color: Color = STAMP_RED if entry.is_local else INK
		var place: Label = _label(_ordinal(entry.place), ANTON, 20, color)
		place.custom_minimum_size.x = 46
		line.add_child(place)
		var name_label: Label = _label(entry.player_name + (" (you)" if entry.is_local else ""), SERIF_BOLD, 17, color)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		line.add_child(name_label)
		line.add_child(_label("%d pts" % entry.points, SERIF_BOLD, 17, color))
		side.add_child(line)
	side.add_child(_rule(1))
	side.add_child(_greek_text(2))
	row.add_child(page)

	var right := CenterContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(_stamp_button("NEXT\nEDITION", continue_pressed.emit))
	row.add_child(right)


func set_time_left(seconds: float) -> void:
	if not is_instance_valid(_timer_label):
		return
	_timer_label.text = _format_time(seconds)
	_timer_label.add_theme_color_override("font_color", STAMP_RED if seconds <= 10.0 else PAPER)


func _refresh_rank_marks() -> void:
	for id: int in _cards:
		var card: Dictionary = _cards[id]
		var index: int = _rank_order.find(id)
		card.stamp.visible = index >= 0
		if index >= 0:
			card.stamp_label.text = _ordinal(index + 1)
	_progress_label.text = "Stamped %d of %d" % [_rank_order.size(), _rank_candidates.size()]
	_confirm_button.disabled = not is_ranking_complete()


# --- Building blocks -----------------------------------------------------------

func _desk_background() -> void:
	var desk := DeskBackground.new()
	desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(desk)


func _desk_with_row() -> HBoxContainer:
	_desk_background()
	var margin: MarginContainer = _full_margin(20)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	margin.add_child(row)
	return row


func _desk_with_column() -> VBoxContainer:
	_desk_background()
	var margin: MarginContainer = _full_margin(20)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)
	return col


func _full_margin(px: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, px)
	add_child(margin)
	return margin


func _centered(child: Control, expand: bool) -> CenterContainer:
	var center := CenterContainer.new()
	if expand:
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(child)
	return center


func _paper(width: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	var sb: StyleBoxFlat = _box(PAPER, 2)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(4, 6)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	return panel


func _rule(thickness: int) -> ColorRect:
	var line := ColorRect.new()
	line.color = INK
	line.custom_minimum_size.y = thickness
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _add_front_page_header(col: VBoxContainer, masthead_size: int) -> void:
	var top := HBoxContainer.new()
	top.add_child(_label("LATE EDITION", SERIF_BOLD, 11, INK))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	top.add_child(_label("Vol. XLVIII · No. 48", SERIF_BOLD, 11, INK))
	col.add_child(top)
	col.add_child(_label(PAPER_NAME, BLACKLETTER, masthead_size, INK, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_rule(3))
	var date_row := HBoxContainer.new()
	var today: Dictionary = Time.get_date_dict_from_system()
	date_row.add_child(_label("%s, %s %d, %d" % [WEEKDAYS[today.weekday], MONTHS[today.month - 1], today.day, today.year], SERIF_BOLD, 11, INK))
	var motto: Label = _label(MOTTO, SERIF, 11, INK, HORIZONTAL_ALIGNMENT_CENTER)
	motto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	date_row.add_child(motto)
	date_row.add_child(_label("FIVE CENTS", SERIF_BOLD, 11, INK))
	col.add_child(date_row)
	col.add_child(_rule(1))


func _framed_photo(photo: Texture2D, min_size: Vector2) -> PanelContainer:
	var frame := PanelContainer.new()
	var sb: StyleBoxFlat = _box(INK)
	sb.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", sb)
	var rect: TextureRect = _photo_rect(photo, min_size)
	rect.material = _newsprint_material()
	frame.add_child(rect)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return frame


## Slightly desaturated, warm, low-contrast photo — like cheap newsprint.
func _newsprint_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = NEWSPRINT_SHADER
	return mat


func _greek_text(seed_value: int) -> Control:
	var greek := GreekText.new()
	greek.seed_value = seed_value
	greek.custom_minimum_size = Vector2(120, 120)
	greek.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	greek.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return greek


func _sticky_note(text: String) -> PanelContainer:
	var note := PanelContainer.new()
	var sb: StyleBoxFlat = _box(NOTE_YELLOW)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(3, 4)
	sb.set_content_margin_all(16)
	note.add_theme_stylebox_override("panel", sb)
	note.custom_minimum_size.x = 170
	note.rotation_degrees = -4.0
	var label: Label = _label(text, SERIF_BOLD, 15, INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_child(label)
	return note


func _make_timer(caption: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_child(_label(caption, SERIF_BOLD, 14, Color(PAPER, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	_timer_label = _label("0:00", ANTON, 64, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_timer_label)
	return box


func _stamp_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", ANTON)
	button.add_theme_font_size_override("font_size", 28)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, STAMP_RED)
	button.add_theme_color_override("font_disabled_color", Color(STAMP_RED, 0.35))
	var normal: StyleBoxFlat = _box(Color(STAMP_RED, 0.0), 6, 4, STAMP_RED)
	normal.set_content_margin_all(14)
	normal.content_margin_left = 24
	normal.content_margin_right = 24
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(STAMP_RED, 0.18)
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.border_color = Color(STAMP_RED, 0.35)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", disabled)
	button.rotation_degrees = -4.0
	button.pressed.connect(on_pressed)
	return button


func _ranking_card(sub: HeadlineSubmission, width: int) -> Control:
	var paper: PanelContainer = _paper(width)
	(paper.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(12)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	paper.add_child(col)
	col.add_child(_label(PAPER_NAME, BLACKLETTER, 22, INK, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_rule(2))
	var headline: Label = _wrapping(_label(_headline_or_blank(sub.headline, "NO COMMENT.").to_upper(), ANTON, 22 if width >= 300 else 18, INK))
	headline.custom_minimum_size.y = 62
	col.add_child(headline)
	col.add_child(_framed_photo(sub.photo, Vector2(width - 28, (width - 28) * 0.62)))
	col.add_child(_label("By %s, staff reporter" % sub.player_name, SERIF, 13, FADED_INK))

	# Overlay layer for the rank stamp; PanelContainer stretches it over the whole card.
	var overlay := Control.new()
	paper.add_child(overlay)
	var stamp := PanelContainer.new()
	var sb: StyleBoxFlat = _box(Color(PAPER, 0.75), 50, 5, STAMP_RED)
	stamp.add_theme_stylebox_override("panel", sb)
	stamp.custom_minimum_size = Vector2(96, 96)
	stamp.size = stamp.custom_minimum_size
	stamp.pivot_offset = stamp.size / 2.0
	stamp.rotation_degrees = -14.0
	stamp.position = Vector2(width - 120, 70)
	var stamp_label: Label = _label("1st", ANTON, 38, STAMP_RED, HORIZONTAL_ALIGNMENT_CENTER)
	stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.add_child(stamp_label)
	overlay.add_child(stamp)

	_set_mouse_ignore_recursive(paper)
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	paper.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	paper.rotation_degrees = randf_range(-2.0, 2.0)
	paper.resized.connect(func() -> void: paper.pivot_offset = paper.size / 2.0)
	paper.mouse_entered.connect(func() -> void: paper.scale = Vector2.ONE * 1.03)
	paper.mouse_exited.connect(func() -> void: paper.scale = Vector2.ONE)
	paper.gui_input.connect(func(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_toggle_rank(sub.player_id)
	)
	_cards[sub.player_id] = {"paper": paper, "stamp": stamp, "stamp_label": stamp_label}
	return paper



const NEWSPRINT_SHADER: Shader = preload("res://scenes/headline/newsprint.gdshader")


## Wooden desk: flat colour with faint grain lines.
class DeskBackground:
	extends Control

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), DESK)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var y: float = 0.0
		while y < size.y:
			y += rng.randf_range(6.0, 22.0)
			draw_line(Vector2(0, y), Vector2(size.x, y + rng.randf_range(-6, 6)), Color(0, 0, 0, rng.randf_range(0.05, 0.18)), rng.randf_range(1.0, 3.0))


## Grey bars standing in for columns of body text.
class GreekText:
	extends Control

	var seed_value: int = 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var columns: int = 2 if size.x > 220 else 1
		var gap: float = 14.0
		var col_w: float = (size.x - gap * (columns - 1)) / columns
		for c: int in columns:
			var x: float = c * (col_w + gap)
			var y: float = 4.0
			while y + 6.0 < size.y:
				var paragraph_end: bool = rng.randf() < 0.12
				var w: float = col_w * (rng.randf_range(0.3, 0.7) if paragraph_end else rng.randf_range(0.9, 1.0))
				draw_rect(Rect2(x, y, w, 4.0), Color(0.35, 0.32, 0.28, 0.55))
				y += 16.0 if paragraph_end else 9.0
