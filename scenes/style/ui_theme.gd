class_name UiTheme
extends RefCounted
## Paper panels and ink text for the menu, HUD and pause screen. PLACEHOLDER look.
## The headline screens have their own skins (scenes/headline).

const PAPER := Color(0.96, 0.93, 0.85)
const PAPER_DARK := Color(0.89, 0.85, 0.75)
const INK := Color(0.22, 0.23, 0.22)
const FADED := Color(0.22, 0.23, 0.22, 0.45)
const ACCENT := Color(0.44, 0.58, 0.47)
const BODY_FONT: FontFile = preload("res://assets/fonts/Inter-Variable.ttf")
const TITLE_FONT: FontFile = preload("res://assets/fonts/OldStandard-Bold.ttf")
## Labels with this theme type variation use the title font.
const TITLE: StringName = &"TitleLabel"
## Labels with this one are light with an ink outline, to be read on top of the city.
const ON_SCENE: StringName = &"SceneLabel"

## Dark text on a small paper label, also readable on top of the city.
const PILL: StringName = &"PillLabel"
## Lighter area inside a panel.
const INSET: StringName = &"InsetPanel"
## Frame of a printed photo.
const PRINT: StringName = &"PrintPanel"

static var _theme: Theme


static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build()
	return _theme


static func _build() -> Theme:
	var theme := Theme.new()
	var body := FontVariation.new()
	body.base_font = BODY_FONT
	body.variation_opentype = {"wght": 560}
	theme.default_font = body
	theme.default_font_size = 18

	theme.set_stylebox(&"panel", &"PanelContainer", _box(PAPER, 18, 0))
	theme.set_color(&"font_color", &"Label", INK)
	theme.set_type_variation(TITLE, &"Label")
	theme.set_font(&"font", TITLE, TITLE_FONT)
	theme.set_type_variation(ON_SCENE, &"Label")
	theme.set_color(&"font_color", ON_SCENE, PAPER)
	theme.set_color(&"font_outline_color", ON_SCENE, INK)
	theme.set_constant(&"outline_size", ON_SCENE, 6)

	var pill: StyleBoxFlat = _box(Color(PAPER, 0.92), 16, 0)
	pill.content_margin_left = 18
	pill.content_margin_right = 18
	pill.content_margin_top = 4
	pill.content_margin_bottom = 4
	theme.set_type_variation(PILL, &"Label")
	theme.set_color(&"font_color", PILL, INK)
	theme.set_stylebox(&"normal", PILL, pill)
	theme.set_type_variation(INSET, &"PanelContainer")
	theme.set_stylebox(&"panel", INSET, _box(PAPER_DARK.lightened(0.35), 12, 10))
	theme.set_stylebox(&"panel", PRINT, _box(Color(1.0, 0.99, 0.95), 4, 6))
	theme.set_type_variation(PRINT, &"PanelContainer")
	theme.set_stylebox(&"background", &"ProgressBar", _box(Color(INK, 0.55), 8, 0))
	theme.set_stylebox(&"fill", &"ProgressBar", _box(Color(0.93, 0.72, 0.3), 8, 0))

	theme.set_stylebox(&"normal", &"Button", _box(ACCENT, 12, 10))
	theme.set_stylebox(&"hover", &"Button", _box(ACCENT.lightened(0.15), 12, 10))
	theme.set_stylebox(&"pressed", &"Button", _box(ACCENT.darkened(0.15), 12, 10))
	theme.set_stylebox(&"disabled", &"Button", _box(PAPER_DARK, 12, 10))
	theme.set_stylebox(&"focus", &"Button", _outline())
	for state: StringName in [
		&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color",
		&"font_hover_pressed_color",
	]:
		theme.set_color(state, &"Button", Color(1.0, 0.99, 0.95))
	theme.set_color(&"font_disabled_color", &"Button", FADED)

	theme.set_stylebox(&"normal", &"LineEdit", _box(Color(1.0, 0.985, 0.94), 10, 10))
	theme.set_stylebox(&"read_only", &"LineEdit", _box(PAPER_DARK, 10, 10))
	theme.set_stylebox(&"focus", &"LineEdit", _outline())
	theme.set_color(&"font_color", &"LineEdit", INK)
	theme.set_color(&"font_uneditable_color", &"LineEdit", FADED)
	theme.set_color(&"font_placeholder_color", &"LineEdit", FADED)
	theme.set_color(&"caret_color", &"LineEdit", INK)
	theme.set_color(&"selection_color", &"LineEdit", Color(ACCENT, 0.4))

	var line := StyleBoxLine.new()
	line.color = PAPER_DARK
	line.thickness = 2
	theme.set_stylebox(&"separator", &"HSeparator", line)

	var track: StyleBoxFlat = _box(PAPER_DARK, 4, 0)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	theme.set_stylebox(&"slider", &"HSlider", track)
	theme.set_stylebox(&"grabber_area", &"HSlider", _box(ACCENT, 4, 0))
	theme.set_stylebox(&"grabber_area_highlight", &"HSlider", _box(ACCENT, 4, 0))
	return theme


static func _box(color: Color, corner: int, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(corner)
	box.set_content_margin_all(margin)
	return box


static func _outline() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = INK
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	return box
