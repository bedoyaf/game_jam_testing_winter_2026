class_name TownLayout
extends RefCounted
## The CityLayout for the town: sidewalk and crosswalk paths, car lanes and event spots.
## Positions are flat (0 = road, 0.15 = sidewalk); the ground height is added when drawn.

const LANE: float = 1.75
const STEP: float = 7.0
## How far from the middle of a crossing the lanes end.
const LANE_END: float = 8.5
const WALK := CityLayout.Network.WALK
const ROAD := CityLayout.Network.ROAD
const OFFSET: float = TownPlan.ROAD_HALF + TownPlan.WALK_LINE


static func build() -> CityLayout:
	var layout := CityLayout.new()
	layout.ground_height = TownPlan.height
	layout.ground_normal = TownPlan.normal
	_add_sidewalks(layout)
	_add_lanes(layout)
	_add_spots(layout)
	return layout


static func _add_sidewalks(layout: CityLayout) -> void:
	var xs: Array[float] = _walk_lines(TownPlan.AVENUES)
	var zs: Array[float] = _walk_lines(TownPlan.STREETS)
	var corners: Dictionary[Vector2i, int] = {}
	for i: int in xs.size():
		for j: int in zs.size():
			corners[Vector2i(i, j)] = _point(layout, xs[i], zs[j])
	for i: int in xs.size():
		for j: int in zs.size():
			# Every second gap is a street to cross; but the outermost lines have no street between.
			if i + 1 < xs.size():
				var crosses: bool = i % 2 == 0 and j > 0 and j < zs.size() - 1
				_walk(layout, corners[Vector2i(i, j)], corners[Vector2i(i + 1, j)], crosses)
			if j + 1 < zs.size():
				var crosses: bool = j % 2 == 0 and i > 0 and i < xs.size() - 1
				_walk(layout, corners[Vector2i(i, j)], corners[Vector2i(i, j + 1)], crosses)
	_add_square(layout)
	_add_park(layout)
	_add_promenade(layout)
	_add_yards(layout)


## The lines people walk along, on both sides of every street.
static func _walk_lines(streets: Array[float]) -> Array[float]:
	var lines: Array[float] = []
	for street: float in streets:
		lines.append(street - OFFSET)
		lines.append(street + OFFSET)
	return lines


static func _add_square(layout: CityLayout) -> void:
	# A loop around the fountain with ways out to all four sidewalks.
	var loop: Array[int] = []
	for i: int in 8:
		var out := Vector2.from_angle(TAU * i / 8.0) * 8.0
		loop.append(_point(layout, TownPlan.FOUNTAIN.x + out.x, TownPlan.FOUNTAIN.y + out.y))
	for i: int in 8:
		layout.connect_points(WALK, loop[i], loop[(i + 1) % 8])
	var exits: Array[Vector2] = [
		Vector2(18.8, 29), Vector2(0, 50.8), Vector2(-18.8, 29), Vector2(0, 7.2),
	]
	for i: int in 4:
		var sidewalk: int = layout.closest_point(WALK, Vector3(exits[i].x, 0, exits[i].y))
		var exit: int = _point(layout, exits[i].x, exits[i].y)
		layout.connect_points(WALK, exit, sidewalk)
		_walk(layout, loop[i * 2], exit, false)


static func _add_park(layout: CityLayout) -> void:
	var center: Vector2 = TownPlan.PARK_HILL
	var top: int = _point(layout, center.x, center.y)
	var gates: Array[Vector2] = [
		Vector2(center.x, -7.2), Vector2(-33.2, center.y), Vector2(center.x, -50.8), Vector2(-70.8, center.y),
	]
	for gate: Vector2 in gates:
		var sidewalk: int = layout.closest_point(WALK, Vector3(gate.x, 0, gate.y))
		var point: int = _point(layout, gate.x, gate.y)
		layout.connect_points(WALK, point, sidewalk)
		_walk(layout, point, top, false)


static func _add_promenade(layout: CityLayout) -> void:
	var previous: int = CityLayout.NO_POINT
	for i: int in 9:
		var x: float = -72.0 + i * 18.0
		var point: int = _point(layout, x, 73.0)
		if previous != CityLayout.NO_POINT:
			_walk(layout, previous, point, false)
		if i % 2 == 0:
			var sidewalk: int = layout.closest_point(WALK, Vector3(x, 0, 65.2))
			_walk(layout, point, sidewalk, false)
		previous = point


static func _add_yards(layout: CityLayout) -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in TownPlan.YARDS:
			var inside: int = _point(layout, side * 91.0, z)
			var sidewalk: int = layout.closest_point(WALK, Vector3(side * 85.2, 0, z))
			layout.connect_points(WALK, inside, sidewalk)


## Two one-way lanes per street, driving on the right, joined at the crossings.
static func _add_lanes(layout: CityLayout) -> void:
	# Lane ends by crossing and heading: where cars come in, and where they go out.
	var incoming: Dictionary[Vector2i, Dictionary] = {}
	var outgoing: Dictionary[Vector2i, Dictionary] = {}
	for i: int in TownPlan.AVENUES.size():
		for j: int in TownPlan.STREETS.size():
			incoming[Vector2i(i, j)] = {}
			outgoing[Vector2i(i, j)] = {}
	for crossing: Vector2i in incoming:
		for heading: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = crossing + heading
			if not incoming.has(next):
				continue
			var direction := Vector3(heading.x, 0, heading.y)
			var shift: Vector3 = direction.cross(Vector3.UP) * LANE
			var from: Vector3 = _crossing_position(crossing) + direction * LANE_END + shift
			var to: Vector3 = _crossing_position(next) - direction * LANE_END + shift
			var first: int = layout.add_point(ROAD, from)
			var previous: int = first
			var steps: int = ceili(from.distance_to(to) / STEP)
			for step: int in range(1, steps + 1):
				var point: int = layout.add_point(ROAD, from.lerp(to, float(step) / steps))
				layout.connect_points(ROAD, previous, point, false)
				previous = point
			outgoing[crossing][heading] = first
			incoming[next][heading] = previous
	for crossing: Vector2i in incoming:
		for heading: Vector2i in incoming[crossing]:
			for way: Vector2i in outgoing[crossing]:
				if way != -heading:
					_turn(layout, incoming[crossing][heading], outgoing[crossing][way], heading)


## Connects two lane ends with a point in between, so cars don't cut the corner.
static func _turn(layout: CityLayout, from: int, to: int, heading: Vector2i) -> void:
	var a: Vector3 = layout.point_position(ROAD, from)
	var b: Vector3 = layout.point_position(ROAD, to)
	var corner := Vector3(b.x, 0, a.z) if heading.x != 0 else Vector3(a.x, 0, b.z)
	var middle: int = layout.add_point(ROAD, (a + b) * 0.25 + corner * 0.5)
	layout.connect_points(ROAD, from, middle, false)
	layout.connect_points(ROAD, middle, to, false)


static func _crossing_position(crossing: Vector2i) -> Vector3:
	return Vector3(TownPlan.AVENUES[crossing.x], 0, TownPlan.STREETS[crossing.y])


# PLACEHOLDER: event spots, to be reviewed by the team.
static func _add_spots(layout: CityLayout) -> void:
	var plaza: Array[StringName] = [&"plaza"]
	for side: float in [-1.0, 1.0]:
		layout.add_event_spot(Vector3(side * 10.0, TownPlan.CURB, 17.5), plaza, Vector3(0, 0, -1))
		layout.add_event_spot(Vector3(side * 9.5, TownPlan.CURB, 42.5), plaza, Vector3(0, 0, 1))
		layout.add_event_spot(Vector3(side * 54.0, TownPlan.CURB, 72.5), plaza, Vector3(0, 0, -1))
		layout.add_event_spot(Vector3(side * 20.0, TownPlan.CURB, 72.5), plaza, Vector3(0, 0, -1))
		for z: float in TownPlan.YARDS:
			layout.add_event_spot(Vector3(side * 91.0, TownPlan.CURB, z), plaza, Vector3(-side, 0, 0))
	# Middle of the roads, between the lanes.
	for x: float in TownPlan.AVENUES:
		for z: float in [-29.0, 29.0]:
			layout.add_event_spot(Vector3(x, 0, z), [&"road"], Vector3(1.0 if x < 0.0 else -1.0, 0, 0))
	for x: float in [-52.0, 0.0, 52.0]:
		for z: float in TownPlan.STREETS:
			layout.add_event_spot(Vector3(x, 0, z), [&"road"], Vector3(0, 0, 1))
	layout.add_event_spot(Vector3(-60.5, TownPlan.CURB, -16.0), [&"park"], Vector3(0, 0, 1))
	layout.add_event_spot(Vector3(-42.0, TownPlan.CURB, -45.0), [&"park"], Vector3(1, 0, 0))
	# On the sidewalk, facing a house wall.
	for side: float in [-1.0, 1.0]:
		for z: float in [-52.0, -14.0, 12.0, 48.0]:
			layout.add_event_spot(Vector3(side * 85.2, TownPlan.CURB, z), [&"wall"], Vector3(side, 0, 0))
		for x: float in [12.0, 44.0]:
			layout.add_event_spot(Vector3(side * x, TownPlan.CURB, -65.2), [&"wall"], Vector3(0, 0, -1))


static func _point(layout: CityLayout, x: float, z: float) -> int:
	return layout.add_point(WALK, Vector3(x, TownPlan.CURB, z))


## Connects two points in steps; over a street it goes down to the road and up again.
static func _walk(layout: CityLayout, from: int, to: int, crosses_street: bool) -> void:
	var a: Vector3 = layout.point_position(WALK, from)
	var b: Vector3 = layout.point_position(WALK, to)
	var places: Array[Vector3] = []
	if crosses_street:
		var along: Vector3 = (b - a).normalized()
		for place: Vector3 in [a + along * (TownPlan.WALK_LINE + 0.1), (a + b) * 0.5, b - along * (TownPlan.WALK_LINE + 0.1)]:
			places.append(Vector3(place.x, 0, place.z))
	else:
		var steps: int = ceili(a.distance_to(b) / STEP)
		for step: int in range(1, steps):
			places.append(a.lerp(b, float(step) / steps))
	var previous: int = from
	for place: Vector3 in places:
		var point: int = layout.add_point(WALK, place)
		layout.connect_points(WALK, previous, point)
		previous = point
	layout.connect_points(WALK, previous, to)
