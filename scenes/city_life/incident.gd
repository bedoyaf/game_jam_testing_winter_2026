class_name Incident
extends RefCounted
## A running incident: holds its cast and steps through the phases.

const SPOT_CLEARANCE: float = 9.0

var definition: IncidentDefinition
var location: Vector3
var facing: Vector3 = Vector3.FORWARD
var finished: bool = false
var phase_index: int = -1

## Role name -> Array[CityAgent].
var _cast: Dictionary[StringName, Array] = {}
var _temporary: Array[CityAgent] = []
var _life: CityLife
var _phase_left: float = 0.0
var _stimulus_left: float = 0.0


func _init(incident_definition: IncidentDefinition, life: CityLife) -> void:
	definition = incident_definition
	_life = life


## Finds a location and a full cast, then starts. Changes nothing if it can't.
func try_begin() -> bool:
	var anchor: CityAgent = null
	if definition.location == IncidentDefinition.Location.EVENT_SPOT:
		var spots: Array[CityLayout.EventSpot] = _free_spots()
		if spots.is_empty():
			return false
		var spot: CityLayout.EventSpot = spots[_life.rng.randi_range(0, spots.size() - 1)]
		location = spot.position
		facing = spot.facing
	else:
		anchor = _pick_anchor()
		if anchor == null:
			return false
		location = anchor.position
		facing = -anchor.basis.z
	if not _recruit(anchor):
		return false
	for agent: CityAgent in _all_agents():
		agent.stage(null, null, location, facing, Vector3.ZERO)
	_next_phase()
	return true


func tick(delta: float) -> void:
	if finished:
		return
	var phase: IncidentPhase = definition.phases[phase_index]
	if phase.stimulus_interval > 0.0:
		_stimulus_left -= delta
		if _stimulus_left <= 0.0:
			_stimulus_left = phase.stimulus_interval
			_emit_stimulus(phase)
	_phase_left -= delta
	if _phase_left <= 0.0 or (phase.ends_on_arrival and _everyone_arrived(phase)):
		_next_phase()


func end() -> void:
	if finished:
		return
	finished = true
	for agent: CityAgent in _all_agents():
		if _temporary.has(agent) and agent.action_name == Figure.HIDDEN:
			_life.remove_agent(agent)
		elif _temporary.has(agent):
			agent.leave()
			_life.retire_agent(agent)
		else:
			agent.release()
	_cast.clear()
	_temporary.clear()


func members(role_name: StringName) -> Array:
	return _cast.get(role_name, [])


func _free_spots() -> Array[CityLayout.EventSpot]:
	var free: Array[CityLayout.EventSpot] = []
	for spot: CityLayout.EventSpot in _life.layout.spots_with_tags(definition.spot_tags):
		var used: bool = false
		for other: Incident in _life.director.active:
			if other.location.distance_to(spot.position) < SPOT_CLEARANCE:
				used = true
		if not used:
			free.append(spot)
	return free


func _pick_anchor() -> CityAgent:
	for role: IncidentRole in definition.roles:
		if role.source == IncidentRole.Source.RECRUIT:
			var options: Array[CityAgent] = _life.free_agents(role.required_tags)
			if options.is_empty():
				return null
			return options[_life.rng.randi_range(0, options.size() - 1)]
	return null


func _recruit(anchor: CityAgent) -> bool:
	var taken: Array[CityAgent] = []
	if anchor != null:
		taken.append(anchor)
	var anchor_placed: bool = anchor == null
	for role: IncidentRole in definition.roles:
		if role.source != IncidentRole.Source.RECRUIT:
			continue
		var found: Array[CityAgent] = []
		# The anchor was picked to fit the first recruited role.
		if not anchor_placed:
			found.append(anchor)
			anchor_placed = true
		for agent: CityAgent in _life.agents_near(location, definition.recruit_radius):
			if found.size() >= role.count:
				break
			if taken.has(agent) or not agent.can_be_interrupted():
				continue
			if agent.definition.has_all_tags(role.required_tags):
				found.append(agent)
				taken.append(agent)
		if found.size() < role.count:
			_cast.clear()
			return false
		_cast[role.role_name] = found
	return true


func _spawn_joining() -> void:
	for role: IncidentRole in definition.roles:
		if role.source != IncidentRole.Source.SPAWN or role.join_phase != phase_index:
			continue
		var spawned: Array[CityAgent] = []
		for i: int in role.count:
			var agent: CityAgent = _life.spawn_agent(role.definition, _spawn_position(role, i))
			agent.rotation.y = atan2(-facing.x, -facing.z)
			agent.stage(null, null, location, facing, Vector3.ZERO)
			spawned.append(agent)
			if role.remove_when_done:
				_temporary.append(agent)
		_cast[role.role_name] = spawned


func _spawn_position(role: IncidentRole, index: int) -> Vector3:
	var network: CityLayout.Network = role.definition.network
	var origin: Vector3 = location
	if role.spawn_distance > 0.0:
		origin = _point_at_distance(network, role.spawn_distance)
	return origin + _turned(role.spawn_offset) + _ring_offset(role.spawn_ring, index, role.count)


## The network point whose distance to the location comes closest to the wanted one.
func _point_at_distance(network: CityLayout.Network, distance: float) -> Vector3:
	var best: Vector3 = location
	var best_error: float = INF
	for point: int in _life.layout.point_ids(network):
		var position: Vector3 = _life.layout.point_position(network, point)
		var error: float = absf(_travel_distance(network, position) - distance)
		error += _life.rng.randf() * 4.0
		if error < best_error:
			best = position
			best_error = error
	return best


## Roads are one-way, so how far something has to drive differs from how far away it is.
func _travel_distance(network: CityLayout.Network, from: Vector3) -> float:
	if network == CityLayout.Network.WALK:
		return from.distance_to(location)
	var path: PackedVector3Array = _life.layout.find_path(network, from, location)
	var total: float = 0.0
	for i: int in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total


## Offsets in the data are written for a location that faces -Z.
func _turned(offset: Vector3) -> Vector3:
	return offset.rotated(Vector3.UP, atan2(-facing.x, -facing.z))


func _ring_offset(radius: float, index: int, count: int) -> Vector3:
	if radius <= 0.0:
		return Vector3.ZERO
	return Vector3(0, 0, radius).rotated(Vector3.UP, TAU * index / count)


func _next_phase() -> void:
	phase_index += 1
	if phase_index >= definition.phases.size():
		end()
		return
	var phase: IncidentPhase = definition.phases[phase_index]
	_phase_left = phase.duration
	_spawn_joining()
	for action: IncidentAction in phase.actions:
		var cast: Array = members(action.role_name)
		for i: int in cast.size():
			var agent: CityAgent = cast[i]
			var offset: Vector3 = _turned(action.offset) + _ring_offset(action.ring, i, cast.size())
			agent.stage(action, _first_of(action.target_role, agent), location, facing, offset)
	_stimulus_left = phase.stimulus_interval
	_emit_stimulus(phase)


func _emit_stimulus(phase: IncidentPhase) -> void:
	if phase.stimulus == &"":
		return
	var source: CityAgent = _first_of(phase.stimulus_role, null)
	var origin: Vector3 = source.position if source != null else location
	_life.emit_stimulus(phase.stimulus, origin, phase.stimulus_radius, source)


func _first_of(role_name: StringName, except: CityAgent) -> CityAgent:
	for agent: CityAgent in members(role_name):
		if agent != except:
			return agent
	return null


func _everyone_arrived(phase: IncidentPhase) -> bool:
	for action: IncidentAction in phase.actions:
		if (
			action.kind != IncidentAction.Kind.MOVE_TO_ROLE
			and action.kind != IncidentAction.Kind.MOVE_TO_LOCATION
		):
			continue
		for agent: CityAgent in members(action.role_name):
			if not agent.has_arrived():
				return false
	return true


func _all_agents() -> Array[CityAgent]:
	var all: Array[CityAgent] = []
	for cast: Array in _cast.values():
		all.append_array(cast)
	return all
