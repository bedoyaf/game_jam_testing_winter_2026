class_name CityMapLayout
extends RefCounted
## The CityLayout for scenes/city/city_map.tscn. The numbers follow that scene's
## README; if the map's streets move, change them here too.

const SIDEWALK_Y: float = 0.15
# Sidewalk paths run on the building side, clear of the lamps and trees at the curb.
const INNER_X: float = 21.9
const INNER_Z: float = 41.9
const OUTER_X: float = 36.2
const OUTER_Z: float = 56.2
const CURB_IN_X: float = 23.9
const CURB_OUT_X: float = 34.1
const CURB_IN_Z: float = 43.9
const CURB_OUT_Z: float = 54.1
const AVENUE_X: float = 29.0
const STREET_Z: float = 49.0
# Car lanes, clear of the parked taxis.
const LANE: float = 1.6
const STEP: float = 7.0


static func build() -> CityLayout:
	var layout := CityLayout.new()
	_add_sidewalks(layout)
	_add_lanes(layout)
	_add_spots(layout)
	return layout


static func _add_sidewalks(layout: CityLayout) -> void:
	var corners: Dictionary[Vector2, int] = {}
	for x: float in [-OUTER_X, -INNER_X, INNER_X, OUTER_X]:
		for z: float in [-OUTER_Z, -INNER_Z, INNER_Z, OUTER_Z]:
			corners[Vector2(x, z)] = _walk_point(layout, Vector3(x, SIDEWALK_Y, z))
	# Along the sidewalks.
	for x: float in [-OUTER_X, -INNER_X, INNER_X, OUTER_X]:
		_walk_line(layout, corners[Vector2(x, -INNER_Z)], corners[Vector2(x, INNER_Z)])
	for z: float in [-OUTER_Z, -INNER_Z, INNER_Z, OUTER_Z]:
		_walk_line(layout, corners[Vector2(-INNER_X, z)], corners[Vector2(INNER_X, z)])
	# Over the crosswalks, each with a branch into the dead end behind it.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for z: float in [INNER_Z, OUTER_Z]:
				var middle: int = _crosswalk(
					layout, corners[Vector2(sx * INNER_X, sz * z)],
					corners[Vector2(sx * OUTER_X, sz * z)],
					Vector3(sx * CURB_IN_X, 0, sz * z), Vector3(sx * CURB_OUT_X, 0, sz * z)
				)
				if z == OUTER_Z:
					_dead_end(layout, middle, Vector3(sx * AVENUE_X, 0, sz * 62.5))
			for x: float in [INNER_X, OUTER_X]:
				var middle: int = _crosswalk(
					layout, corners[Vector2(sx * x, sz * INNER_Z)],
					corners[Vector2(sx * x, sz * OUTER_Z)],
					Vector3(sx * x, 0, sz * CURB_IN_Z), Vector3(sx * x, 0, sz * CURB_OUT_Z)
				)
				if x == OUTER_X:
					_dead_end(layout, middle, Vector3(sx * 43.0, 0, sz * STREET_Z))
	# Into the pocket park on the west side of the block.
	var gate: int = _walk_point(layout, Vector3(-19.0, SIDEWALK_Y, -5.0))
	var sidewalk: int = layout.closest_point(CityLayout.Network.WALK, Vector3(-INNER_X, 0, -5.0))
	_connect_walk(layout, sidewalk, gate)
	var park: int = _walk_point(layout, Vector3(-13.5, SIDEWALK_Y, -5.0))
	_connect_walk(layout, gate, park)


## Two one-way loops around the block, driving on the right.
static func _add_lanes(layout: CityLayout) -> void:
	for outer: bool in [false, true]:
		var shift: float = LANE if outer else -LANE
		var x: float = AVENUE_X + shift
		var z: float = STREET_Z + shift
		var corners: Array[Vector3] = [
			Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z), Vector3(-x, 0, -z),
		]
		if outer:
			corners.reverse()
		var first: int = CityLayout.NO_POINT
		var previous: int = CityLayout.NO_POINT
		for i: int in 4:
			var from: Vector3 = corners[i]
			var to: Vector3 = corners[(i + 1) % 4]
			var steps: int = ceili(from.distance_to(to) / STEP)
			for step: int in steps:
				var point: int = layout.add_point(
					CityLayout.Network.ROAD, from.lerp(to, float(step) / steps)
				)
				if previous != CityLayout.NO_POINT:
					layout.connect_points(CityLayout.Network.ROAD, previous, point, false)
				else:
					first = point
				previous = point
		layout.connect_points(CityLayout.Network.ROAD, previous, first, false)


static func _add_spots(layout: CityLayout) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			layout.add_event_spot(
				Vector3(sx * AVENUE_X, 0, sz * 62.5), [&"plaza"], Vector3(0, 0, -sz)
			)
			layout.add_event_spot(
				Vector3(sx * 43.0, 0, sz * STREET_Z), [&"plaza"], Vector3(-sx, 0, 0)
			)
	# Middle of the avenues and streets, between the lanes.
	for sx: float in [-1.0, 1.0]:
		for z: float in [-28.0, -4.0, 30.0]:
			layout.add_event_spot(Vector3(sx * AVENUE_X, 0, z), [&"road"], Vector3(-sx, 0, 0))
	for sz: float in [-1.0, 1.0]:
		layout.add_event_spot(Vector3(0, 0, sz * STREET_Z), [&"road"], Vector3(0, 0, -sz))
	layout.add_event_spot(Vector3(-17.2, SIDEWALK_Y, -5.0), [&"park"], Vector3(-1, 0, 0))
	# On the sidewalk, facing a house wall.
	for z: float in [-33.0, -25.0, 15.0, 33.0]:
		layout.add_event_spot(Vector3(OUTER_X, SIDEWALK_Y, z), [&"wall"], Vector3(1, 0, 0))
		layout.add_event_spot(Vector3(-OUTER_X, SIDEWALK_Y, z), [&"wall"], Vector3(-1, 0, 0))


static func _walk_point(layout: CityLayout, position: Vector3) -> int:
	return layout.add_point(CityLayout.Network.WALK, position)


static func _connect_walk(layout: CityLayout, from: int, to: int) -> void:
	layout.connect_points(CityLayout.Network.WALK, from, to)


static func _walk_line(layout: CityLayout, from: int, to: int) -> void:
	var start: Vector3 = layout.point_position(CityLayout.Network.WALK, from)
	var end: Vector3 = layout.point_position(CityLayout.Network.WALK, to)
	var steps: int = ceili(start.distance_to(end) / STEP)
	var previous: int = from
	for step: int in range(1, steps):
		var point: int = _walk_point(layout, start.lerp(end, float(step) / steps))
		_connect_walk(layout, previous, point)
		previous = point
	_connect_walk(layout, previous, to)


## Returns the point in the middle of the road.
static func _crosswalk(
	layout: CityLayout, from: int, to: int, from_curb: Vector3, to_curb: Vector3
) -> int:
	var a: int = _walk_point(layout, from_curb)
	var middle: int = _walk_point(layout, (from_curb + to_curb) * 0.5)
	var b: int = _walk_point(layout, to_curb)
	_connect_walk(layout, from, a)
	_connect_walk(layout, a, middle)
	_connect_walk(layout, middle, b)
	_connect_walk(layout, b, to)
	return middle


static func _dead_end(layout: CityLayout, entrance: int, end: Vector3) -> void:
	_connect_walk(layout, entrance, _walk_point(layout, end))
