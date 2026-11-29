class_name CityLayout
extends RefCounted
## Where city life may move and where incidents may happen.

enum Network { WALK, ROAD }

const NO_POINT: int = -1

## Agents move on a flat plane; this is how high the land is at (x, z), and its slope.
## Only drawing and collision use it.
var ground_height: Callable = func(_x: float, _z: float) -> float: return 0.0
var ground_normal: Callable = func(_x: float, _z: float) -> Vector3: return Vector3.UP

var _networks: Array[AStar3D] = [AStar3D.new(), AStar3D.new()]
var _spots: Array[EventSpot] = []


## Adds a point agents can stand on and returns its id (used by connect_points).
func add_point(network: Network, position: Vector3) -> int:
	var graph: AStar3D = _networks[network]
	var id: int = graph.get_available_point_id()
	graph.add_point(id, position)
	return id


## Connected points must have a clear straight line between them.
## Pass two_way = false for one-way road lanes.
func connect_points(network: Network, from: int, to: int, two_way: bool = true) -> void:
	_networks[network].connect_points(from, to, two_way)


## Adds a place where an incident can be staged. It needs clear ground around it
## and a clear straight line to the nearest point of any network its cast uses.
## facing is the direction things staged here look by default.
func add_event_spot(
	position: Vector3, tags: Array[StringName] = [], facing: Vector3 = Vector3.FORWARD
) -> void:
	_spots.append(EventSpot.new(position, tags, facing))


## A flat position moved up onto the land.
func on_land(position: Vector3) -> Vector3:
	return position + Vector3.UP * float(ground_height.call(position.x, position.z))


## The opposite of on_land().
func flattened(position: Vector3) -> Vector3:
	return position - Vector3.UP * float(ground_height.call(position.x, position.z))


func has_points(network: Network) -> bool:
	return _networks[network].get_point_count() > 0


func closest_point(network: Network, position: Vector3) -> int:
	return _networks[network].get_closest_point(position)


func point_position(network: Network, point: int) -> Vector3:
	return _networks[network].get_point_position(point)


func neighbours(network: Network, point: int) -> PackedInt64Array:
	return _networks[network].get_point_connections(point)


func are_connected(network: Network, from: int, to: int) -> bool:
	return _networks[network].are_points_connected(from, to, false)


func point_ids(network: Network) -> PackedInt64Array:
	return _networks[network].get_point_ids()


func random_point(network: Network, rng: RandomNumberGenerator) -> int:
	var ids: PackedInt64Array = point_ids(network)
	if ids.is_empty():
		return NO_POINT
	return ids[rng.randi_range(0, ids.size() - 1)]


func find_path(network: Network, from: Vector3, to: Vector3) -> PackedVector3Array:
	var graph: AStar3D = _networks[network]
	if graph.get_point_count() == 0:
		return PackedVector3Array()
	return graph.get_point_path(graph.get_closest_point(from), graph.get_closest_point(to), true)


## All event spots that carry every one of the given tags.
func spots_with_tags(tags: Array[StringName]) -> Array[EventSpot]:
	var found: Array[EventSpot] = []
	for spot: EventSpot in _spots:
		if tags.all(func(tag: StringName) -> bool: return spot.tags.has(tag)):
			found.append(spot)
	return found


class EventSpot:
	var position: Vector3
	var tags: Array[StringName]
	var facing: Vector3

	func _init(
		spot_position: Vector3, spot_tags: Array[StringName], spot_facing: Vector3
	) -> void:
		position = spot_position
		tags = spot_tags
		facing = spot_facing
