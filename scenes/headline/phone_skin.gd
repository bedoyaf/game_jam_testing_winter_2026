class_name PhoneSkin
extends HeadlineSkin
## A social-media feed on a phone you scroll through.

const BG := Color("12101c")
const APP_BG := Color("0f0f14")
const CARD_LINE := Color("26252e")
const TEXT := Color("f4f3f8")
const MUTED := Color("8b8999")
const ACCENT := Color("ff2e63")
const GOOD := Color("3ddc97")
const APP_NAME := "skeetr"
const PHONE_SIZE := Vector2(336, 616)

var _timer_label: Label
var _timer_pill_label: Label
var _counter_label: Label
var _progress_label: Label
var _confirm_button: Button
var _post_badges: Dictionary = {}  # player_id -> { "badge": Label, "button": Button }
var _typing_labels: Array[Label] = []
var _fonts: Dictionary = {}  # weight -> FontVariation
var _anim_time: float = 0.0
var _bottom: MarginContainer


func _process(delta: float) -> void:
	_anim_time += delta
	var dots: String = ".".repeat(int(_anim_time * 3.0) % 4)
	for label: Label in _typing_labels:
		if is_instance_valid(label):
			label.text = label.get_meta("base") + dots


func show_writing(photo: Texture2D) -> void:
	var content: VBoxContainer = _build_screen("Make it\ngo viral.", "Write a headline nobody\ncan scroll past.\n\nEnter to post.", "New post", true)
	content.add_child(_author_row(local_player_id, local_player_name, "now", null))
	var edit: TextEdit = _make_headline_editor(ANTON, 26, TEXT, "Write something they can't scroll past...", false)
	edit.custom_minimum_size.y = 72
	edit.text_changed.connect(_update_counter)
	content.add_child(edit)
	content.add_child(_photo_rect(photo, Vector2(0, 190)))
	_counter_label = _label("", _inter(500), 12, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	content.add_child(_counter_label)
	_update_counter()
	_bottom_button("Post", _confirm_headline)


func show_waiting(players: Dictionary, done_ids: Array, voting: bool) -> void:
	var title: String = "Votes are\nrolling in." if voting else "Posted!"
	var sub: String = "Waiting for everyone\nto rank the feed." if voting else "Waiting for the others\nto post theirs."
	var content: VBoxContainer = _build_screen(title, sub, "Ranking" if voting else "Feed", voting)
	var heading: Label = _label("Waiting for everyone" if voting else "Your post is live", _inter(800), 22, TEXT)
	content.add_child(heading)
	content.add_child(_label("Hang tight...", _inter(400), 14, MUTED))
	content.add_child(_spacer(8))
	for id: int in players:
		var done: bool = id in done_ids
		var status: Label
		if done:
			status = _label("voted" if voting else "posted", _inter(700), 13, GOOD)
		else:
			status = _label("", _inter(500), 13, MUTED)
			status.set_meta("base", "scrolling" if voting else "typing")
			_typing_labels.append(status)
		content.add_child(_author_row(id, players[id], "", status))


func show_ranking(submissions: Array[HeadlineSubmission]) -> void:
	super(submissions)
	_post_badges.clear()
	var content: VBoxContainer = _build_screen("Rank the\nfeed.", "Tap RANK on the posts,\nbest one first.\n\nTap again to undo.", "For you", true)
	_progress_label = _label("", _inter(600), 13, MUTED)
	content.add_child(_progress_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var feed := VBoxContainer.new()
	feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed.add_theme_constant_override("separation", 14)
	var feed_margin: MarginContainer = _margin(0, 0, 12, 0)  # keep clear of the scrollbar
	feed_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed_margin.add_child(feed)
	scroll.add_child(feed_margin)
	for sub: HeadlineSubmission in submissions:
		feed.add_child(_post(sub))
		var line := ColorRect.new()
		line.color = CARD_LINE
		line.custom_minimum_size.y = 1
		feed.add_child(line)
	_confirm_button = _bottom_button("Submit ranking", _confirm_ranking)
	_refresh_rank_marks()


func show_results(standings: Array[Dictionary]) -> void:
	var winner: Dictionary = standings[0]
	var tie: bool = standings.size() > 1 and standings[1].place == 1
	var side_title: String = "It's a tie!" if tie else ("You went\nviral!" if winner.is_local else "%s\nwent viral." % winner.player_name)
	var content: VBoxContainer = _build_screen(side_title, "Final ranking\nof this round.", "Trending", false)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	list.add_child(_pill("#1 TRENDING", ACCENT, TEXT))
	list.add_child(_author_row(winner.player_id, winner.player_name, "%d pts" % winner.points, null))
	list.add_child(_wrapping(_label(_headline_or_blank(winner.headline, "(no caption)"), ANTON, 21, TEXT)))
	list.add_child(_photo_rect(winner.photo, Vector2(0, 120)))
	list.add_child(_spacer(4))
	for entry: Dictionary in standings:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var color: Color = ACCENT if entry.is_local else TEXT
		var place: Label = _label("#%d" % entry.place, _inter(800), 18, color)
		place.custom_minimum_size.x = 34
		row.add_child(place)
		row.add_child(_avatar(entry.player_id, entry.player_name, 30))
		var name_label: Label = _label(entry.player_name + (" (you)" if entry.is_local else ""), _inter(600), 15, color)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		row.add_child(name_label)
		row.add_child(_label("%d pts" % entry.points, _inter(700), 14, MUTED))
		list.add_child(row)
	_bottom_button("Next round", continue_pressed.emit)


func set_time_left(seconds: float) -> void:
	var text: String = _format_time(seconds)
	var urgent: bool = seconds <= 10.0
	if is_instance_valid(_timer_label):
		_timer_label.text = text
		_timer_label.add_theme_color_override("font_color", ACCENT if urgent else TEXT)
	if is_instance_valid(_timer_pill_label):
		_timer_pill_label.text = text


func _refresh_rank_marks() -> void:
	for id: int in _post_badges:
		var index: int = _rank_order.find(id)
		var badge: Label = _post_badges[id].badge
		var button: Button = _post_badges[id].button
		badge.visible = index >= 0
		badge.text = "#%d" % (index + 1)
		button.text = "Ranked #%d  ·  undo" % (index + 1) if index >= 0 else "RANK"
		_style_pill_button(button, index < 0)
	_progress_label.text = "%d of %d ranked" % [_rank_order.size(), _rank_candidates.size()]
	_confirm_button.disabled = not is_ranking_complete()


# --- Building blocks -----------------------------------------------------------

## Rebuilds the whole screen: background, side texts, phone. Returns the phone's content box.
func _build_screen(side_title: String, side_text: String, screen_title: String, show_timer: bool) -> VBoxContainer:
	_clear()
	_typing_labels.clear()
	_timer_label = null
	_timer_pill_label = null
	var bg := GlowBackground.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(row)

	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_label(side_title, _inter(800), 40, TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	left.add_child(_spacer(10))
	left.add_child(_label(side_text, _inter(400), 16, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	row.add_child(left)

	var phone_center := CenterContainer.new()
	row.add_child(phone_center)
	var bezel := PanelContainer.new()
	var bezel_box: StyleBoxFlat = _box(Color("050507"), 46, 2, Color("3a3a44"))
	bezel_box.set_content_margin_all(10)
	bezel_box.shadow_color = Color(0, 0, 0, 0.6)
	bezel_box.shadow_size = 24
	bezel.add_theme_stylebox_override("panel", bezel_box)
	bezel.custom_minimum_size = PHONE_SIZE
	phone_center.add_child(bezel)
	var screen := PanelContainer.new()
	screen.add_theme_stylebox_override("panel", _box(APP_BG, 36))
	screen.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	bezel.add_child(screen)
	var screen_col := VBoxContainer.new()
	screen_col.add_theme_constant_override("separation", 0)
	screen.add_child(screen_col)
	screen_col.add_child(_status_bar(show_timer))
	screen_col.add_child(_app_header(screen_title))

	var content_margin: MarginContainer = _margin(14, 10, 14, 6)
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen_col.add_child(content_margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	content_margin.add_child(content)
	_bottom = _margin(14, 4, 14, 16)
	screen_col.add_child(_bottom)

	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if show_timer:
		right.add_child(_label("time left", _inter(500), 16, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		_timer_label = _label("0:00", _inter(800), 72, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		right.add_child(_timer_label)
	row.add_child(right)
	return content


func _status_bar(show_timer: bool) -> MarginContainer:
	var margin: MarginContainer = _margin(24, 10, 22, 4)
	var bar := HBoxContainer.new()
	margin.add_child(bar)
	bar.add_child(_label("9:41", _inter(600), 13, TEXT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	if show_timer:
		var pill: PanelContainer = _pill("0:00", ACCENT, TEXT)
		_timer_pill_label = pill.get_child(0) as Label
		bar.add_child(pill)
	bar.add_child(_label("  100%", _inter(600), 13, TEXT))
	return margin


func _app_header(screen_title: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	var margin: MarginContainer = _margin(16, 4, 16, 8)
	var row := HBoxContainer.new()
	margin.add_child(row)
	row.add_child(_label(APP_NAME, _inter(900), 24, ACCENT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var title: Label = _label(screen_title, _inter(700), 15, TEXT)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	col.add_child(margin)
	var line := ColorRect.new()
	line.color = CARD_LINE
	line.custom_minimum_size.y = 1
	col.add_child(line)
	return col


func _bottom_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 46
	button.add_theme_font_override("font", _inter(800))
	button.add_theme_font_size_override("font_size", 17)
	_style_pill_button(button, false)
	button.pressed.connect(on_pressed)
	_bottom.add_child(button)
	return button


## filled = false → solid accent pill; true → outlined pill.
func _style_pill_button(button: Button, outlined: bool) -> void:
	var normal: StyleBoxFlat = _box(Color(ACCENT, 0.0) if outlined else ACCENT, 999, 2 if outlined else 0, ACCENT)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(ACCENT, 0.2) if outlined else ACCENT.lightened(0.15)
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color("2a2933")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var font_color: Color = ACCENT if outlined else TEXT
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, font_color)
	button.add_theme_color_override("font_disabled_color", MUTED)


func _post(sub: HeadlineSubmission) -> VBoxContainer:
	var post := VBoxContainer.new()
	post.add_theme_constant_override("separation", 8)
	var badge: Label = _label("#1", _inter(900), 22, ACCENT)
	post.add_child(_author_row(sub.player_id, sub.player_name, "%dm" % (2 + sub.player_id % 9), badge))
	post.add_child(_wrapping(_label(_headline_or_blank(sub.headline, "(no caption)"), ANTON, 22, TEXT)))
	post.add_child(_photo_rect(sub.photo, Vector2(0, 170)))
	var actions := HBoxContainer.new()
	actions.add_child(_label("%d.%dk shares" % [1 + sub.player_id * 7 % 9, sub.player_id * 3 % 10], _inter(500), 12, MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	var button := Button.new()
	button.add_theme_font_override("font", _inter(800))
	button.add_theme_font_size_override("font_size", 13)
	button.mouse_filter = Control.MOUSE_FILTER_PASS  # let drags scroll the feed
	button.pressed.connect(_toggle_rank.bind(sub.player_id))
	actions.add_child(button)
	post.add_child(actions)
	_post_badges[sub.player_id] = {"badge": badge, "button": button}
	return post


## Avatar, name, handle/time and an optional widget on the right.
func _author_row(player_id: int, player_name: String, meta: String, right: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_avatar(player_id, player_name, 36))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(_label(player_name, _inter(700), 15, TEXT))
	var handle: String = "@" + player_name.to_lower().replace(" ", "_")
	names.add_child(_label(handle + ("  ·  " + meta if not meta.is_empty() else ""), _inter(400), 12, MUTED))
	row.add_child(names)
	if right:
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(right)
	return row


func _avatar(player_id: int, player_name: String, diameter: int) -> PanelContainer:
	var avatar := PanelContainer.new()
	var hue: float = fmod(player_id * 0.618034 + 0.9, 1.0)
	avatar.add_theme_stylebox_override("panel", _box(Color.from_hsv(hue, 0.6, 0.9), diameter / 2))
	avatar.custom_minimum_size = Vector2(diameter, diameter)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var initial: Label = _label(player_name.left(1).to_upper(), _inter(800), diameter / 2, APP_BG, HORIZONTAL_ALIGNMENT_CENTER)
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(initial)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return avatar


func _pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	var sb: StyleBoxFlat = _box(bg, 999)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", sb)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_child(_label(text, _inter(800), 12, fg, HORIZONTAL_ALIGNMENT_CENTER))
	return pill


func _margin(left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
	return margin


func _spacer(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	return spacer


func _inter(weight: int) -> FontVariation:
	if not _fonts.has(weight):
		var font := FontVariation.new()
		font.base_font = INTER
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = font
	return _fonts[weight]


func _update_counter() -> void:
	var length: int = get_headline_text().length()
	_counter_label.text = "%d / %d" % [length, max_headline_length]
	_counter_label.add_theme_color_override("font_color", ACCENT if length >= max_headline_length - 10 else MUTED)



## Dark background with two soft coloured glows.
class GlowBackground:
	extends Control

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), BG)
		for i: int in 60:
			var t: float = i / 60.0
			draw_circle(size * Vector2(0.18, 0.25), lerpf(380.0, 20.0, t), Color(ACCENT, 0.006))
			draw_circle(size * Vector2(0.85, 0.8), lerpf(420.0, 20.0, t), Color(0.18, 0.77, 1.0, 0.005))
