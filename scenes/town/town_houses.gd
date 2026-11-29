class_name TownHouses
extends RefCounted
## Builds houses. A house stands at the origin with its front on z = 0 facing +Z.

enum Roof { GABLE, GABLE_FRONT, HIP, FLAT }

# PLACEHOLDER colours, to be set by the team.
const WALLS: Array[Color] = [
	Color(0.95, 0.88, 0.72), Color(0.86, 0.52, 0.38), Color(0.62, 0.72, 0.55), Color(0.92, 0.72, 0.4),
	Color(0.55, 0.68, 0.78), Color(0.9, 0.62, 0.6), Color(0.8, 0.76, 0.68), Color(0.72, 0.4, 0.32),
	Color(0.5, 0.64, 0.62), Color(0.96, 0.94, 0.88),
]
const ROOFS: Array[Color] = [
	Color(0.68, 0.34, 0.24), Color(0.4, 0.42, 0.48), Color(0.55, 0.36, 0.26), Color(0.36, 0.46, 0.46),
]
const DOORS: Array[Color] = [
	Color(0.2, 0.4, 0.38), Color(0.6, 0.2, 0.18), Color(0.25, 0.32, 0.5), Color(0.45, 0.28, 0.16),
	Color(0.85, 0.6, 0.15),
]
const AWNINGS: Array[Color] = [
	Color(0.8, 0.25, 0.22), Color(0.2, 0.5, 0.42), Color(0.9, 0.62, 0.15), Color(0.28, 0.42, 0.66),
]
const FLOWERS: Array[Color] = [Color(0.9, 0.3, 0.35), Color(0.95, 0.75, 0.2), Color(0.85, 0.5, 0.8)]
const TRIM := Color(0.97, 0.94, 0.86)
const STONE := Color(0.62, 0.58, 0.52)
const GLASS := Color(0.34, 0.47, 0.54)
const GLASS_LOW := Color(0.24, 0.35, 0.42)
const GLASS_WARM := Color(0.78, 0.66, 0.42)
const LEAF := Color(0.3, 0.5, 0.28)
const GROUND_FLOOR: float = 3.5
const FLOOR: float = 3.0


class Style:
	var width: float = 9.0
	var depth: float = 11.0
	var floors: int = 3
	var wall: Color
	var roof_color: Color
	var accent: Color
	var awning: Color
	var roof: Roof = Roof.GABLE
	var shop: bool = false
	var shutters: bool = false
	var flower_boxes: bool = false
	var balcony: bool = false
	var bay: bool = false
	## Sides without a neighbour, which need windows.
	var open_left: bool = false
	var open_right: bool = false

	func wall_height() -> float:
		return GROUND_FLOOR + (floors - 1) * FLOOR + 0.3


static func random_style(rng: RandomNumberGenerator, width: float, previous_wall: Color) -> Style:
	var style := Style.new()
	style.width = width
	style.floors = rng.randi_range(2, 4)
	style.wall = previous_wall
	while style.wall == previous_wall:
		style.wall = WALLS[rng.randi_range(0, WALLS.size() - 1)]
	style.roof_color = ROOFS[rng.randi_range(0, ROOFS.size() - 1)]
	style.accent = DOORS[rng.randi_range(0, DOORS.size() - 1)]
	style.awning = AWNINGS[rng.randi_range(0, AWNINGS.size() - 1)]
	style.roof = [Roof.GABLE, Roof.GABLE, Roof.GABLE_FRONT, Roof.HIP, Roof.FLAT][rng.randi_range(0, 4)]
	style.shop = rng.randf() < 0.45
	style.shutters = rng.randf() < 0.4
	style.flower_boxes = rng.randf() < 0.5
	style.balcony = width >= 8.5 and rng.randf() < 0.25
	style.bay = not style.balcony and not style.shop and rng.randf() < 0.3
	return style


## The details go into `mesh`; `shadow` gets a simple shape that only casts the shadow.
static func add(
	mesh: TownMesh, shadow: TownMesh, style: Style, place: Transform3D, rng: RandomNumberGenerator
) -> void:
	mesh.at = place
	_add_shadow(shadow, style, place)
	var w: float = style.width
	var d: float = style.depth
	var h: float = style.wall_height()
	var half: float = w * 0.5
	# Foundation, deep enough for the slope.
	mesh.box(Vector3(0, -1.6, -d * 0.5), Vector3(w + 0.12, 4.0, d + 0.12), STONE, STONE.darkened(0.25))
	mesh.box(Vector3(0, h * 0.5 + 0.2, -d * 0.5), Vector3(w, h - 0.4, d), style.wall, style.wall.darkened(0.12))
	# Corner strips, a band over the ground floor and a cornice.
	for side: float in [-1.0, 1.0]:
		mesh.box(Vector3(side * (half - 0.16), h * 0.5, 0.02), Vector3(0.32, h, 0.1), TRIM)
	mesh.box(Vector3(0, GROUND_FLOOR, 0.06), Vector3(w, 0.22, 0.2), TRIM)
	mesh.box(Vector3(0, h, 0.12), Vector3(w + 0.1, 0.3, 0.44), TRIM, TRIM, true)
	_roof(mesh, style, h, rng)
	_front(mesh, style, place, rng)
	# Windows on the sides nobody built against.
	for side: int in [-1, 1]:
		if (side < 0 and style.open_left) or (side > 0 and style.open_right):
			var turn := Basis(Vector3.UP, side * PI / 2.0)
			mesh.at = place * Transform3D(turn, Vector3(side * half, 0, -d * 0.5))
			var columns: int = maxi(floori((d - 2.0) / 2.6), 1)
			for story: int in range(0 if not style.shop else 1, style.floors):
				for column: int in columns:
					var x: float = (column - (columns - 1) * 0.5) * 2.6
					_window(mesh, x, _story_y(story) + 0.95, 1.0, 1.5, style, rng)
	mesh.at = Transform3D.IDENTITY


static func _add_shadow(shadow: TownMesh, style: Style, place: Transform3D) -> void:
	shadow.at = place
	var h: float = style.wall_height()
	var d: float = style.depth
	var half: float = style.width * 0.5
	shadow.box(Vector3(0, h * 0.5 - 0.5, -d * 0.5 - 0.1), Vector3(style.width, h + 1.0, d - 0.2), TRIM)
	var a := Vector3(-half, h, 0)
	var b := Vector3(half, h, 0)
	var c := Vector3(half, h, -d)
	var e := Vector3(-half, h, -d)
	match style.roof:
		Roof.GABLE:
			var top: float = h + d * 0.32
			shadow.quad(a, b, Vector3(half, top, -d * 0.5), Vector3(-half, top, -d * 0.5), TRIM)
			shadow.quad(c, e, Vector3(-half, top, -d * 0.5), Vector3(half, top, -d * 0.5), TRIM)
			shadow.triangle(b, c, Vector3(half, top, -d * 0.5), TRIM)
			shadow.triangle(e, a, Vector3(-half, top, -d * 0.5), TRIM)
		Roof.GABLE_FRONT:
			var top: float = h + half * 1.05
			shadow.quad(b, c, Vector3(0, top, -d), Vector3(0, top, 0), TRIM)
			shadow.quad(e, a, Vector3(0, top, 0), Vector3(0, top, -d), TRIM)
			shadow.triangle(a, b, Vector3(0, top, 0), TRIM)
			shadow.triangle(c, e, Vector3(0, top, -d), TRIM)
		_:
			shadow.box(Vector3(0, h + 0.5, -d * 0.5), Vector3(style.width * 0.8, 1.6, d * 0.7), TRIM)


static func _story_y(story: int) -> float:
	return 0.15 if story == 0 else GROUND_FLOOR + (story - 1) * FLOOR


static func _front(mesh: TownMesh, style: Style, place: Transform3D, rng: RandomNumberGenerator) -> void:
	var w: float = style.width
	var columns: int = maxi(floori((w - 1.0) / 2.5), 2)
	var gap: float = (w - 0.8) / columns
	for story: int in range(1, style.floors):
		for column: int in columns:
			var x: float = (column - (columns - 1) * 0.5) * gap
			var y: float = _story_y(story) + 0.75
			if style.balcony and story == 1 and columns % 2 == 1 and column == columns / 2:
				_balcony(mesh, x, _story_y(1), style)
				continue
			_window(mesh, x, y, 1.05, 1.6, style, rng)
	if style.bay:
		_bay(mesh, style, place)
	if style.shop:
		_shop(mesh, style, rng)
	else:
		var door_column: int = rng.randi_range(0, columns - 1)
		for column: int in columns:
			var x: float = (column - (columns - 1) * 0.5) * gap
			if column == door_column:
				_door(mesh, x, style)
			else:
				_window(mesh, x, 1.05, 1.15, 1.75, style, rng)


static func _window(
	mesh: TownMesh, x: float, y: float, w: float, h: float, style: Style, rng: RandomNumberGenerator
) -> void:
	var half: float = w * 0.5
	mesh.panel(x - half - 0.12, y - 0.1, x + half + 0.12, y + h + 0.14, 0.03, TRIM)
	var glass: Color = GLASS
	var low: Color = GLASS_LOW
	if rng.randf() < 0.1:
		glass = GLASS_WARM
		low = GLASS_WARM.darkened(0.15)
	mesh.panel(x - half, y, x + half, y + h, 0.045, glass, low)
	# A curtain in some windows.
	if rng.randf() < 0.35:
		var drop: float = h * rng.randf_range(0.2, 0.55)
		mesh.panel(x - half, y + h - drop, x + half, y + h, 0.05, Color(0.93, 0.88, 0.78))
	mesh.panel(x - 0.03, y, x + 0.03, y + h, 0.06, TRIM)
	mesh.panel(x - half, y + h * 0.58, x + half, y + h * 0.58 + 0.06, 0.06, TRIM)
	mesh.box(Vector3(x, y - 0.12, 0.1), Vector3(w + 0.36, 0.1, 0.24), TRIM, TRIM, true)
	if style.shutters:
		for side: float in [-1.0, 1.0]:
			var sx: float = x + side * (half + 0.36)
			mesh.box(Vector3(sx, y + h * 0.5, 0.06), Vector3(0.44, h + 0.1, 0.08), style.accent)
	if style.flower_boxes and rng.randf() < 0.6:
		mesh.box(Vector3(x, y - 0.06, 0.26), Vector3(w + 0.1, 0.22, 0.24), Color(0.5, 0.32, 0.2), Color(0.5, 0.32, 0.2), true)
		mesh.ball(Vector3(x, y + 0.08, 0.27), Vector3(w + 0.1, 0.3, 0.34), LEAF, 7)
		for i: int in 3:
			mesh.ball(Vector3(x + (i - 1) * w * 0.32, y + 0.2, 0.34), Vector3(0.18, 0.15, 0.15), FLOWERS[rng.randi_range(0, 2)], 5)


static func _door(mesh: TownMesh, x: float, style: Style) -> void:
	mesh.box(Vector3(x, 0.1, 0.45), Vector3(1.9, 0.2, 0.9), STONE)
	mesh.box(Vector3(x, 1.45, 0.06), Vector3(1.6, 2.7, 0.16), TRIM)
	mesh.panel(x - 0.6, 0.2, x + 0.6, 2.35, 0.15, style.accent, style.accent.darkened(0.15))
	mesh.panel(x - 0.6, 2.42, x + 0.6, 2.72, 0.15, GLASS)
	for side: float in [-0.29, 0.29]:
		mesh.panel(x + side - 0.18, 1.3, x + side + 0.18, 2.1, 0.16, style.accent.lightened(0.15))
		mesh.panel(x + side - 0.18, 0.45, x + side + 0.18, 1.1, 0.16, style.accent.lightened(0.15))
	mesh.ball(Vector3(x + 0.48, 1.25, 0.19), Vector3(0.1, 0.1, 0.1), Color(0.9, 0.75, 0.3), 6)
	# A little roof over it.
	mesh.box(Vector3(x, 2.95, 0.4), Vector3(1.9, 0.14, 0.9), style.roof_color, style.roof_color, true)


static func _shop(mesh: TownMesh, style: Style, rng: RandomNumberGenerator) -> void:
	var half: float = style.width * 0.5 - 0.35
	mesh.box(Vector3(0, 1.6, 0.04), Vector3(half * 2.0, 3.2, 0.12), style.accent, style.accent.darkened(0.1))
	var door_x: float = half - 1.0 if rng.randf() < 0.5 else -half + 1.0
	mesh.panel(door_x - 0.55, 0.15, door_x + 0.55, 2.45, 0.12, GLASS, GLASS_LOW)
	mesh.panel(door_x - 0.55, 0.15, door_x + 0.55, 0.55, 0.13, style.accent.lightened(0.2))
	mesh.ball(Vector3(door_x + 0.42, 1.2, 0.16), Vector3(0.1, 0.1, 0.1), Color(0.9, 0.75, 0.3), 6)
	var from: float = -half + 0.25
	var to: float = half - 0.25
	if door_x > 0.0:
		to = door_x - 0.8
	else:
		from = door_x + 0.8
	mesh.panel(from - 0.08, 0.62, to + 0.08, 2.53, 0.11, TRIM)
	var panes: int = maxi(roundi((to - from) / 1.7), 1)
	for i: int in panes:
		var left: float = lerpf(from, to, float(i) / panes) + 0.05
		var right: float = lerpf(from, to, float(i + 1) / panes) - 0.05
		mesh.panel(left, 0.7, right, 2.45, 0.125, GLASS.lightened(0.08), GLASS_LOW)
		# Something in the window.
		for item: int in 2:
			var ix: float = lerpf(left, right, 0.3 + 0.4 * item)
			var tall: float = rng.randf_range(0.25, 0.6)
			mesh.panel(ix - 0.16, 0.75, ix + 0.16, 0.75 + tall, 0.135, AWNINGS[rng.randi_range(0, 3)].lightened(0.1))
	# Striped awning.
	var stripes: int = maxi(roundi(half * 2.0 / 0.6), 4)
	for i: int in stripes:
		var left: float = lerpf(-half, half, float(i) / stripes)
		var right: float = lerpf(-half, half, float(i + 1) / stripes)
		var color: Color = style.awning if i % 2 == 0 else TRIM
		mesh.quad(Vector3(left, 2.62, 1.35), Vector3(right, 2.62, 1.35), Vector3(right, 3.15, 0.1), Vector3(left, 3.15, 0.1), color)
		mesh.quad(Vector3(left, 2.4, 1.35), Vector3(right, 2.4, 1.35), Vector3(right, 2.62, 1.35), Vector3(left, 2.62, 1.35), color)
		mesh.quad(Vector3(left, 3.13, 0.1), Vector3(right, 3.13, 0.1), Vector3(right, 2.6, 1.34), Vector3(left, 2.6, 1.34), color.darkened(0.2))
	# A round sign hanging out over the sidewalk.
	mesh.box(Vector3(-half + 0.2, 3.55, 0.45), Vector3(0.06, 0.06, 0.9), Color(0.2, 0.2, 0.2))
	mesh.ball(Vector3(-half + 0.2, 3.2, 0.7), Vector3(0.14, 0.66, 0.66), style.awning, 12)
	mesh.ball(Vector3(-half + 0.2, 3.2, 0.7), Vector3(0.18, 0.4, 0.4), TRIM, 10)


static func _balcony(mesh: TownMesh, x: float, y: float, style: Style) -> void:
	mesh.panel(x - 0.75, y, x + 0.75, y + 2.45, 0.03, TRIM)
	mesh.panel(x - 0.6, y + 0.1, x - 0.04, y + 2.3, 0.05, GLASS, GLASS_LOW)
	mesh.panel(x + 0.04, y + 0.1, x + 0.6, y + 2.3, 0.05, GLASS, GLASS_LOW)
	mesh.box(Vector3(x, y, 0.55), Vector3(2.6, 0.16, 1.1), STONE, STONE, true)
	mesh.box(Vector3(x, y + 0.95, 1.05), Vector3(2.6, 0.07, 0.07), style.accent, style.accent, true)
	for i: int in 9:
		mesh.box(Vector3(x - 1.25 + i * 0.3125, y + 0.5, 1.05), Vector3(0.05, 0.9, 0.05), style.accent)
	for side: float in [-1.26, 1.26]:
		mesh.box(Vector3(x + side, y + 0.95, 0.55), Vector3(0.07, 0.07, 1.0), style.accent, style.accent, true)


## A bay window running up the front.
static func _bay(mesh: TownMesh, style: Style, place: Transform3D) -> void:
	if style.floors < 3:
		return
	var y: float = GROUND_FLOOR + 0.2
	var h: float = (style.floors - 1) * FLOOR - 0.5
	mesh.box(Vector3(0, y + h * 0.5, 0.4), Vector3(2.5, h, 0.8), style.wall, style.wall, true)
	mesh.box(Vector3(0, y + h, 0.45), Vector3(2.8, 0.2, 1.0), TRIM, TRIM, true)
	mesh.box(Vector3(0, y, 0.45), Vector3(2.8, 0.2, 1.0), TRIM, TRIM, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(place.origin)
	var kept: Transform3D = mesh.at
	mesh.at = place * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.8))
	for story: int in range(1, style.floors):
		_window(mesh, 0.0, _story_y(story) + 0.75, 1.5, 1.6, Style.new(), rng)
	mesh.at = kept


static func _roof(mesh: TownMesh, style: Style, h: float, rng: RandomNumberGenerator) -> void:
	var half: float = style.width * 0.5
	var d: float = style.depth
	var color: Color = style.roof_color
	var low: Color = color.darkened(0.12)
	var over: float = 0.35
	var y: float = h + 0.1
	match style.roof:
		Roof.GABLE:
			var top: float = y + d * 0.32
			var mid: float = -d * 0.5
			mesh.quad(Vector3(-half, y, over), Vector3(half, y, over), Vector3(half, top, mid), Vector3(-half, top, mid), color, low)
			mesh.quad(Vector3(half, y, -d - over), Vector3(-half, y, -d - over), Vector3(-half, top, mid), Vector3(half, top, mid), color, low)
			for side: float in [-1.0, 1.0]:
				var a := Vector3(side * half, y, over)
				var b := Vector3(side * half, y, -d - over)
				var c := Vector3(side * half, top, mid)
				if side > 0.0:
					mesh.triangle(a, b, c, style.wall)
				else:
					mesh.triangle(b, a, c, style.wall)
			if style.width >= 7.5:
				_dormers(mesh, style, y, top)
			_chimney(mesh, half * 0.6, top, mid, rng)
		Roof.GABLE_FRONT:
			var top: float = y + half * 1.05
			mesh.quad(Vector3(half + over, y - 0.2, 0.3), Vector3(half + over, y - 0.2, -d), Vector3(0, top, -d), Vector3(0, top, 0.3), color, low)
			mesh.quad(Vector3(-half - over, y - 0.2, -d), Vector3(-half - over, y - 0.2, 0.3), Vector3(0, top, 0.3), Vector3(0, top, -d), color, low)
			mesh.triangle(Vector3(-half, y, 0.02), Vector3(half, y, 0.02), Vector3(0, top - 0.2, 0.02), style.wall)
			mesh.triangle(Vector3(half, y, -d), Vector3(-half, y, -d), Vector3(0, top - 0.2, -d), style.wall)
			# Trim boards along the gable and a round window.
			for side: float in [-1.0, 1.0]:
				var a := Vector3(side * (half + over), y - 0.2, 0.31)
				var b := Vector3(0, top, 0.31)
				var down := Vector3(0, -0.34, 0)
				if side < 0.0:
					mesh.quad(a + down, b + down, b, a, TRIM)
				else:
					mesh.quad(b + down, a + down, a, b, TRIM)
			mesh.ball(Vector3(0, y + (top - y) * 0.36, 0.03), Vector3(1.2, 1.2, 0.1), TRIM, 14)
			mesh.ball(Vector3(0, y + (top - y) * 0.36, 0.05), Vector3(0.9, 0.9, 0.12), GLASS, 14)
			_chimney(mesh, half * 0.5, top - 0.8, -d * 0.6, rng)
		Roof.HIP:
			var top: float = y + 2.4
			var inset: float = minf(half - 0.6, d * 0.32)
			var a := Vector3(-half - over, y, over)
			var b := Vector3(half + over, y, over)
			var c := Vector3(half + over, y, -d - over)
			var e := Vector3(-half - over, y, -d - over)
			var ridge_a := Vector3(-half + inset, top, -d * 0.5)
			var ridge_b := Vector3(half - inset, top, -d * 0.5)
			mesh.quad(a, b, ridge_b, ridge_a, color, low)
			mesh.quad(c, e, ridge_a, ridge_b, color, low)
			mesh.triangle(b, c, ridge_b, color)
			mesh.triangle(e, a, ridge_a, color)
			_chimney(mesh, half * 0.4, top - 0.3, -d * 0.5, rng)
		Roof.FLAT:
			mesh.box(Vector3(0, y + 0.35, -d * 0.5), Vector3(style.width + 0.1, 0.9, d + 0.1), style.wall, style.wall)
			mesh.box(Vector3(0, y + 0.82, 0.02), Vector3(style.width + 0.3, 0.16, 0.5), TRIM, TRIM, true)
			mesh.box(Vector3(0, y + 1.25, 0.02), Vector3(style.width * 0.4, 0.8, 0.3), style.wall)
			mesh.box(Vector3(0, y + 1.7, 0.02), Vector3(style.width * 0.4 + 0.2, 0.14, 0.44), TRIM, TRIM, true)
			if rng.randf() < 0.6:
				mesh.lathe(Vector3(-half * 0.4, y + 0.8, -d * 0.5), [Vector2(0.8, 0), Vector2(0.8, 1.6), Vector2(0, 2.2)], Color(0.6, 0.42, 0.3), 10, false)


static func _dormers(mesh: TownMesh, style: Style, y: float, top: float) -> void:
	for side: float in [-1.0, 1.0]:
		var x: float = side * style.width * 0.22
		var by: float = y + (top - y) * 0.2
		var z: float = -style.depth * 0.1 + 0.25
		mesh.box(Vector3(x, by + 0.7, z - 0.9), Vector3(1.3, 1.4, 1.8), style.wall)
		mesh.panel(x - 0.48, by + 0.2, x + 0.48, by + 1.3, z + 0.02, TRIM)
		mesh.panel(x - 0.38, by + 0.3, x + 0.38, by + 1.2, z + 0.03, GLASS, GLASS_LOW)
		mesh.box(Vector3(x, by + 1.45, z - 0.8), Vector3(1.6, 0.16, 2.2), style.roof_color, style.roof_color, true)


static func _chimney(mesh: TownMesh, x: float, y: float, z: float, rng: RandomNumberGenerator) -> void:
	if rng.randf() < 0.5:
		x = -x
	mesh.box(Vector3(x, y - 0.1, z - 0.6), Vector3(0.9, 2.4, 0.7), Color(0.66, 0.4, 0.3))
	mesh.box(Vector3(x, y + 1.1, z - 0.6), Vector3(1.05, 0.16, 0.85), STONE, STONE, true)
	for side: float in [-0.22, 0.22]:
		mesh.lathe(Vector3(x + side, y + 1.15, z - 0.6), [Vector2(0.13, 0), Vector2(0.1, 0.45)], Color(0.75, 0.45, 0.3), 8)


## The town hall with its clock tower, 20 m wide.
static func add_town_hall(mesh: TownMesh, shadow: TownMesh, place: Transform3D) -> void:
	shadow.at = place
	shadow.box(Vector3(0, 4.8, -6.1), Vector3(20, 10.6, 11.8), TRIM)
	shadow.box(Vector3(0, 11, -6), Vector3(12, 3, 5), TRIM)
	shadow.box(Vector3(0, 15.5, -6), Vector3(4.2, 9, 4.2), TRIM)
	shadow.lathe(Vector3(0, 19.7, -6), [Vector2(2.8, 0), Vector2(1.6, 3.2), Vector2(0, 7.0)], TRIM, 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var wall := Color(0.93, 0.87, 0.74)
	var roof := Color(0.34, 0.46, 0.46)
	mesh.at = place
	mesh.box(Vector3(0, -1.5, -6), Vector3(20.3, 4.4, 12.6), STONE, STONE.darkened(0.25))
	mesh.box(Vector3(0, 5.2, -6), Vector3(20, 9.2, 12), wall, wall.darkened(0.12))
	mesh.box(Vector3(0, 9.9, -5.9), Vector3(20.8, 0.5, 12.9), TRIM, TRIM, true)
	mesh.box(Vector3(0, 4.6, 0.05), Vector3(20.2, 0.25, 0.24), TRIM)
	# Wide stairs.
	for i: int in 3:
		mesh.box(Vector3(0, 0.1 + i * 0.2, 1.5 - i * 0.45), Vector3(8.5, 0.4, 1.6), STONE.lightened(0.1))
	var plain := Style.new()
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var x: float = side * (4.4 + i * 2.0)
			_window(mesh, x, 1.6, 1.2, 2.2, plain, rng)
			_window(mesh, x, 5.6, 1.2, 2.4, plain, rng)
	_window(mesh, 0, 5.6, 1.6, 2.4, plain, rng)
	mesh.panel(-1.4, 0.7, 1.4, 4.0, 0.06, TRIM)
	mesh.panel(-1.15, 0.7, -0.03, 3.7, 0.08, Color(0.2, 0.4, 0.38))
	mesh.panel(0.03, 0.7, 1.15, 3.7, 0.08, Color(0.2, 0.4, 0.38))
	# Columns with a triangular gable on top.
	for x: float in [-3.4, -2.1, 2.1, 3.4]:
		mesh.lathe(Vector3(x, 0.6, 0.75), [Vector2(0.4, 0), Vector2(0.3, 0.3), Vector2(0.27, 7.9), Vector2(0.42, 8.2)], TRIM, 12)
	mesh.box(Vector3(0, 9.1, 0.5), Vector3(8.4, 0.6, 1.6), TRIM, TRIM, true)
	mesh.triangle(Vector3(-4.4, 9.4, 1.2), Vector3(4.4, 9.4, 1.2), Vector3(0, 11.8, 1.2), wall)
	mesh.quad(Vector3(4.5, 9.4, 1.3), Vector3(4.5, 9.4, -3), Vector3(0, 11.9, -3), Vector3(0, 11.9, 1.3), roof)
	mesh.quad(Vector3(-4.5, 9.4, -3), Vector3(-4.5, 9.4, 1.3), Vector3(0, 11.9, 1.3), Vector3(0, 11.9, -3), roof)
	# Roof.
	var a := Vector3(-10.4, 10.1, 0.4)
	var b := Vector3(10.4, 10.1, 0.4)
	var c := Vector3(10.4, 10.1, -12.4)
	var e := Vector3(-10.4, 10.1, -12.4)
	mesh.quad(a, b, Vector3(6, 13, -6), Vector3(-6, 13, -6), roof)
	mesh.quad(c, e, Vector3(-6, 13, -6), Vector3(6, 13, -6), roof)
	mesh.triangle(b, c, Vector3(6, 13, -6), roof)
	mesh.triangle(e, a, Vector3(-6, 13, -6), roof)
	# Clock tower.
	mesh.box(Vector3(0, 15.5, -6), Vector3(4.4, 8, 4.4), wall, wall.darkened(0.08))
	mesh.box(Vector3(0, 19.5, -6), Vector3(5, 0.5, 5), TRIM, TRIM, true)
	for turn: int in 4:
		mesh.at = place * Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3(0, 17.2, -6))
		mesh.ball(Vector3(0, 0, 2.2), Vector3(3.2, 3.2, 0.2), Color(0.3, 0.32, 0.34), 18)
		mesh.ball(Vector3(0, 0, 2.24), Vector3(2.8, 2.8, 0.22), TRIM, 18)
		mesh.panel(-0.07, -0.1, 0.07, 1.1, 2.37, Color(0.15, 0.15, 0.17))
		mesh.quad(Vector3(0, -0.08, 2.37), Vector3(0.75, 0.3, 2.37), Vector3(0.7, 0.44, 2.37), Vector3(-0.04, 0.08, 2.37), Color(0.15, 0.15, 0.17))
	mesh.at = place
	mesh.lathe(Vector3(0, 19.7, -6), [Vector2(3.2, 0), Vector2(2.3, 1.0), Vector2(1.6, 3.2), Vector2(0.15, 6.0), Vector2(0, 7.4)], roof, 8, false)
	mesh.ball(Vector3(0, 27.2, -6), Vector3(0.5, 0.5, 0.5), Color(0.9, 0.75, 0.3), 8)
	mesh.at = Transform3D.IDENTITY
