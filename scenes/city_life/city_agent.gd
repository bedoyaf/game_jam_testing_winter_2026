class_name CityAgent
extends Node3D
## One inhabitant. Its position is flat (see CityLayout.ground_height); the figure is drawn on
## the land. Only moves when CityLife calls simulate(), so a network client
## can show agents by setting position, rotation.y, action_name, extras and tint.

signal stimulus_emitted(kind: StringName, radius: float)
signal prop_dropped(kind: StringName, at: Vector3)

enum State { WANDER, FLEE, APPROACH, WATCH, DOWNED, LAUNCHED, STAGED, LEAVING }

const ARRIVE_DISTANCE: float = 0.15
## Within this range an agent may leave its network and walk straight to a target.
const DIRECT_RANGE: float = 6.0
const REPATH_SECONDS: float = 1.0
const TURN_SPEED: float = 8.0
const GRAVITY: float = 14.0
const WALL_MARGIN: float = 0.6
const PATIENCE_SECONDS: float = 3.0  # PLACEHOLDER: value TBD by team
## How long extras and tints from an incident or reaction stay on.
const STAIN_SECONDS: float = 45.0  # PLACEHOLDER: value TBD by team
const LAUNCH_DOWN_SECONDS: float = 5.0  # PLACEHOLDER: value TBD by team
const CLIMB: Vector3 = Vector3(0, 30, 0)
## Displayed agents jump instead of gliding when they are further off than this.
const REMOTE_SNAP_DISTANCE: float = 8.0
const REMOTE_SMOOTHING: float = 9.0
const ACTION_IDLE: StringName = &"idle"
const ACTION_WALK: StringName = &"walk"
const ACTION_RUN: StringName = &"run"
const ACTION_FLY: StringName = &"fly"
const ACTION_DOWNED: StringName = &"downed"
const ACTION_LAUNCHED: StringName = &"launched"

var agent_id: int = -1
var definition: AgentDefinition
var state: State = State.WANDER
## What the agent is seen doing. See Figure for the poses.
var action_name: StringName = ACTION_IDLE: set = _set_action_name
var extras: Array[StringName] = []
var tint: Color = Color.WHITE
var speed: float = 0.0
## Set by CityLife when something is in the way of an agent that brakes.
var blocked: bool = false

var _figure: Figure
var _layout: CityLayout
var _rng: RandomNumberGenerator
var _spread: Vector3
var _waypoint: int = CityLayout.NO_POINT
var _previous_waypoint: int = CityLayout.NO_POINT
var _path: PackedVector3Array = []
var _path_index: int = 0
var _repath_left: float = 0.0
var _state_left: float = 0.0
var _stimulus_position: Vector3
var _stimulus_source: CityAgent
var _approach_offset: Vector3
var _forced_action: StringName
var _cooldowns: Dictionary[AgentReaction, float] = {}
var _stain_left: float = 0.0
var _reaction_extra: StringName
var _patience: float = PATIENCE_SECONDS
var _velocity: Vector3
var _ground_y: float

var _staged_action: IncidentAction
var _staged_target: CityAgent
var _staged_position: Vector3
var _staged_offset: Vector3
var _staged_facing: Vector3
var _staged_arrived: bool = false
var _trail_left: float = 0.0

var _tilt := Quaternion.IDENTITY
var _remote_position: Vector3
var _remote_yaw: float = 0.0


func setup(
	id: int, agent_definition: AgentDefinition, layout: CityLayout, rng: RandomNumberGenerator
) -> void:
	agent_id = id
	definition = agent_definition
	_layout = layout
	_rng = rng
	var spread: float = definition.path_spread
	_spread = Vector3(rng.randf_range(-spread, spread), 0, rng.randf_range(-spread, spread))
	name = "Agent%d" % id
	_figure = Figure.new()
	_figure.setup(definition.looks[id % definition.looks.size()], id)
	add_child(_figure)


func simulate(delta: float) -> void:
	speed = 0.0
	for reaction: AgentReaction in _cooldowns.keys():
		_cooldowns[reaction] -= delta
		if _cooldowns[reaction] <= 0.0:
			_cooldowns.erase(reaction)
	_wear_off(delta)
	if state in [State.FLEE, State.APPROACH, State.WATCH, State.DOWNED]:
		_state_left -= delta
		if _state_left <= 0.0:
			_enter(State.WANDER)
	match state:
		State.WANDER:
			_wander(definition.walk_speed, delta)
		State.FLEE:
			_flee(_stimulus_position, delta)
		State.APPROACH:
			if is_instance_valid(_stimulus_source):
				_stimulus_position = _stimulus_source.position
			var place: Vector3 = _stimulus_position + _approach_offset
			if _navigate_to(place, definition.run_speed, 0.4, delta):
				_face(_stimulus_position, delta)
		State.WATCH:
			if definition.network == CityLayout.Network.WALK:
				_face(_stimulus_position, delta)
		State.LAUNCHED:
			_fall(delta)
		State.STAGED:
			_perform_staged(delta)
		State.LEAVING:
			_step_toward(position + CLIMB, definition.run_speed, delta)
	_update_action_name()


## Puts the figure on the land. Vehicles also tilt with it. Call after moving.
func stand_on_land(delta: float) -> void:
	var height: float = _layout.ground_height.call(position.x, position.z)
	_figure.position.y = height / scale.y
	if not definition.tags.has(&"vehicle"):
		return
	var up: Vector3 = _layout.ground_normal.call(position.x, position.z)
	var local_up: Vector3 = up.rotated(Vector3.UP, -rotation.y)
	var tilt := Basis(Quaternion(Vector3.UP, local_up))
	_tilt = _tilt.slerp(tilt.get_rotation_quaternion(), 1.0 - exp(-10.0 * delta))
	_figure.quaternion = _tilt


## Half width and half length of the shadow below.
func shadow_size() -> Vector3:
	var look: FigureLook = definition.looks[agent_id % definition.looks.size()]
	match look.body:
		FigureLook.Body.VEHICLE:
			return Vector3(1.25 * look.scale.x, 1.0, 2.5 * look.scale.z)
		FigureLook.Body.FOUR_LEGS:
			return Vector3(0.4 * look.scale.x, 1.0, 0.7 * look.scale.z)
		FigureLook.Body.BIRD:
			return Vector3(0.22, 1.0, 0.28) * look.scale
		FigureLook.Body.THING:
			return Vector3(0.8, 1.0, 0.8) * look.scale
	return Vector3(0.4, 1.0, 0.36) * look.scale


## Where the agent is seen, for cameras and for things that touch it.
func drawn_position() -> Vector3:
	return _layout.on_land(position)


## Lets the agent notice something. source may be null (e.g. caused by a player).
func notice(kind: StringName, stimulus_position: Vector3, source: CityAgent) -> void:
	if not can_be_interrupted():
		return
	for reaction: AgentReaction in definition.reactions:
		if reaction.stimulus != kind or _cooldowns.has(reaction):
			continue
		if not reaction.source_tags.is_empty():
			if source == null or not source.definition.has_all_tags(reaction.source_tags):
				continue
		# The cooldown also covers failed rolls, so repeated stimuli don't make it certain.
		_cooldowns[reaction] = reaction.cooldown
		if _rng.randf() > reaction.chance:
			continue
		_react(reaction, stimulus_position, source)
		return


func can_be_interrupted() -> bool:
	return state in [State.WANDER, State.FLEE, State.APPROACH, State.WATCH]


## Hands control to an incident until release() is called.
## spot_offset is added to wherever the action moves to.
func stage(
	action: IncidentAction, target: CityAgent, location: Vector3, facing: Vector3,
	spot_offset: Vector3
) -> void:
	if state == State.LAUNCHED:
		position.y = _ground_y
	if state != State.STAGED:
		_enter(State.STAGED)
	# The last action may have led away from the old waypoint.
	_waypoint = CityLayout.NO_POINT
	_previous_waypoint = CityLayout.NO_POINT
	_staged_action = action
	_staged_target = target
	_staged_position = location
	_staged_facing = facing
	_staged_offset = _clear_offset(target.position if target != null else location, spot_offset)
	_staged_arrived = false
	_repath_left = 0.0
	_trail_left = 0.0
	_forced_action = &""
	if action == null:
		return
	_forced_action = action.action_name
	for extra: StringName in action.remove_extras:
		remove_extra(extra)
	for extra: StringName in action.add_extras:
		add_extra(extra)
	if action.tint != Color.WHITE:
		set_tint(action.tint)
	if action.drop_prop != &"":
		prop_dropped.emit(action.drop_prop, position)
	if action.kind == IncidentAction.Kind.LAUNCH:
		var from: Vector3 = target.position if target != null else position - basis.z
		launch(from, action.launch_power, LAUNCH_DOWN_SECONDS)


func has_arrived() -> bool:
	return _staged_arrived


func release() -> void:
	_staged_action = null
	_staged_target = null
	if state == State.STAGED:
		_enter(State.WANDER)


## Sends a flying agent away for good; anything else just wanders on.
func leave() -> void:
	release()
	if definition.flies:
		_enter(State.LEAVING)


## Displays what another client simulated. Call smooth_remote() every frame after this.
func show_remote(
	at: Vector3, yaw: float, pose: StringName, worn: Array[StringName], new_tint: Color
) -> void:
	_remote_position = at
	_remote_yaw = yaw
	action_name = pose
	for extra: StringName in extras.duplicate():
		if not worn.has(extra):
			remove_extra(extra)
	for extra: StringName in worn:
		add_extra(extra)
	if tint != new_tint:
		set_tint(new_tint)


func smooth_remote(delta: float) -> void:
	var amount: float = 1.0 - exp(-REMOTE_SMOOTHING * delta)
	if position.distance_to(_remote_position) > REMOTE_SNAP_DISTANCE:
		amount = 1.0
	position = position.lerp(_remote_position, amount)
	rotation.y = lerp_angle(rotation.y, _remote_yaw, amount)


## Continues a displayed agent as a simulated one, after the old host left.
func take_over() -> void:
	position = _remote_position
	if definition.flies:
		_enter(State.LEAVING)
	elif _layout.has_points(definition.network):
		var point: int = _layout.closest_point(definition.network, position)
		position.y = _layout.point_position(definition.network, point).y
	if not extras.is_empty() or tint != Color.WHITE:
		_stain_left = STAIN_SECONDS


## Throws the agent away from a point. It lies down for a while after landing.
func launch(from: Vector3, power: float, seconds_down: float) -> void:
	_enter(State.LAUNCHED)
	_state_left = seconds_down
	_ground_y = position.y
	var direction: Vector3 = position - from
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		direction = Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU)
	var rise: float = 5.0 + power * 0.25
	var flight: Vector3 = _clear_offset(position, direction.normalized() * power)
	_velocity = flight / (2.0 * rise / GRAVITY) + Vector3.UP * rise


func add_extra(kind: StringName) -> void:
	if not extras.has(kind):
		extras.append(kind)
		_figure.add_extra(kind)
	_stain_left = STAIN_SECONDS


func remove_extra(kind: StringName) -> void:
	extras.erase(kind)
	_figure.remove_extra(kind)


func set_tint(new_tint: Color) -> void:
	tint = new_tint
	_figure.set_tint(new_tint)
	_stain_left = STAIN_SECONDS


func _react(reaction: AgentReaction, stimulus_position: Vector3, source: CityAgent) -> void:
	match reaction.response:
		AgentReaction.Response.FLEE:
			_enter(State.FLEE)
		AgentReaction.Response.APPROACH:
			_enter(State.APPROACH)
			var angle: float = _rng.randf() * TAU
			var around := Vector3(0, 0, _rng.randf_range(2.0, 4.5)).rotated(Vector3.UP, angle)
			_approach_offset = _clear_offset(stimulus_position, around)
		AgentReaction.Response.WATCH:
			_enter(State.WATCH)
		AgentReaction.Response.DOWNED:
			_enter(State.DOWNED)
		AgentReaction.Response.LAUNCH:
			launch(stimulus_position, reaction.launch_power, reaction.duration)
	_state_left = reaction.duration
	_stimulus_position = stimulus_position
	_stimulus_source = source
	_forced_action = reaction.action_name
	if state == State.FLEE:
		_turn_back_if_safer(stimulus_position)
	if reaction.tint != Color.WHITE:
		set_tint(reaction.tint)
	if reaction.adds_extra != &"":
		add_extra(reaction.adds_extra)
		_reaction_extra = reaction.adds_extra
	if reaction.drops_prop != &"":
		prop_dropped.emit(reaction.drops_prop, position - basis.z * 0.8)
	if reaction.emits_stimulus != &"":
		stimulus_emitted.emit(reaction.emits_stimulus, reaction.emits_radius)


func _enter(new_state: State) -> void:
	# After leaving the network, the old waypoint may be far away.
	if state in [State.APPROACH, State.STAGED, State.LAUNCHED]:
		_waypoint = CityLayout.NO_POINT
		_previous_waypoint = CityLayout.NO_POINT
	state = new_state
	_forced_action = &""
	_path.clear()
	_repath_left = 0.0
	if _reaction_extra != &"":
		remove_extra(_reaction_extra)
		_reaction_extra = &""


## The closest point may lie toward the threat; prefer a reachable one behind us.
func _skip_toward_safety(threat: Vector3) -> void:
	var safer: int = _pick_farthest_neighbour(threat)
	var way: Vector3 = _point_position(safer) - position
	if _clear_offset(position, way).is_equal_approx(way):
		_waypoint = safer


## Shortens an offset so that it doesn't end inside a building.
func _clear_offset(from: Vector3, offset: Vector3) -> Vector3:
	var flat := Vector3(offset.x, 0, offset.z)
	if flat.is_zero_approx() or not is_inside_tree():
		return offset
	var start: Vector3 = _layout.on_land(from) + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(
		start, start + flat + flat.normalized() * WALL_MARGIN, 1
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return offset
	var hit_position: Vector3 = hit["position"]
	if (hit["normal"] as Vector3).y > 0.6:
		# Only the land rising, not a wall.
		return offset
	var length: float = maxf(start.distance_to(hit_position) - WALL_MARGIN, 0.0)
	return flat.normalized() * length + Vector3(0, offset.y, 0)


func _wear_off(delta: float) -> void:
	if _stain_left <= 0.0 or state == State.STAGED:
		return
	_stain_left -= delta
	if _stain_left <= 0.0:
		for extra: StringName in extras.duplicate():
			remove_extra(extra)
		tint = Color.WHITE
		_figure.set_tint(tint)


func _fall(delta: float) -> void:
	_velocity.y -= GRAVITY * delta
	position += _velocity * delta
	if position.y <= _ground_y and _velocity.y < 0.0:
		position.y = _ground_y
		var seconds_down: float = _state_left
		_enter(State.DOWNED)
		_state_left = seconds_down


func _perform_staged(delta: float) -> void:
	if _staged_action == null:
		return
	var move_speed: float = definition.run_speed if _staged_action.run else definition.walk_speed
	var has_target: bool = is_instance_valid(_staged_target)
	if _staged_action.trail_prop != &"":
		_trail_left -= delta
		if _trail_left <= 0.0:
			_trail_left = _staged_action.trail_interval
			var at: Vector3 = position + basis.z * 0.3
			if definition.flies:
				at.y = _staged_position.y
			prop_dropped.emit(_staged_action.trail_prop, at)
	match _staged_action.kind:
		IncidentAction.Kind.HOLD:
			if has_target:
				_face(_staged_target.position, delta)
			elif not definition.stationary:
				_face(position + _staged_facing, delta)
		IncidentAction.Kind.MOVE_TO_ROLE:
			if has_target:
				_move_staged(_staged_target.position, _staged_target.position, move_speed, delta)
		IncidentAction.Kind.MOVE_TO_LOCATION:
			_move_staged(_staged_position, _staged_position, move_speed, delta)
		IncidentAction.Kind.FLEE_ROLE:
			if has_target:
				_flee(_staged_target.position, delta)
		IncidentAction.Kind.ROAM:
			_wander(move_speed, delta)


func _move_staged(target: Vector3, look_at: Vector3, move_speed: float, delta: float) -> void:
	_staged_arrived = _navigate_to(
		target + _staged_offset, move_speed, _staged_action.stop_distance, delta
	)
	if _staged_arrived:
		_face(_staged_target.position if is_instance_valid(_staged_target) else look_at, delta)


func _wander(move_speed: float, delta: float) -> void:
	if definition.stationary or definition.flies or not _ensure_waypoint():
		return
	if _step_toward(_point_position(_waypoint), move_speed, delta):
		_advance_waypoint(_pick_random_neighbour())


func _flee(threat: Vector3, delta: float) -> void:
	var lost: bool = _waypoint == CityLayout.NO_POINT
	if definition.stationary or definition.flies or not _ensure_waypoint():
		return
	if lost:
		_skip_toward_safety(threat)
	if _step_toward(_point_position(_waypoint), definition.run_speed, delta):
		_advance_waypoint(_pick_farthest_neighbour(threat))


func _ensure_waypoint() -> bool:
	if _waypoint == CityLayout.NO_POINT:
		_waypoint = _layout.closest_point(definition.network, position)
	return _waypoint != CityLayout.NO_POINT


func _advance_waypoint(next: int) -> void:
	_previous_waypoint = _waypoint
	_waypoint = next


func _point_position(point: int) -> Vector3:
	return _layout.point_position(definition.network, point) + _spread


func _pick_random_neighbour() -> int:
	var options: PackedInt64Array = _layout.neighbours(definition.network, _waypoint)
	if options.size() > 1:
		var back: int = options.find(_previous_waypoint)
		if back != -1:
			options.remove_at(back)
	if options.is_empty():
		return _waypoint
	return options[_rng.randi_range(0, options.size() - 1)]


func _pick_farthest_neighbour(threat: Vector3) -> int:
	var options: PackedInt64Array = _layout.neighbours(definition.network, _waypoint)
	# One-way lanes leave no choice; keep going.
	if options.size() == 1:
		return options[0]
	var best: int = _waypoint
	var best_distance: float = position.distance_squared_to(threat)
	for option: int in options:
		var distance: float = _point_position(option).distance_squared_to(threat)
		if distance > best_distance:
			best = option
			best_distance = distance
	return best


func _turn_back_if_safer(threat: Vector3) -> void:
	if _waypoint == CityLayout.NO_POINT or _previous_waypoint == CityLayout.NO_POINT:
		return
	if not _layout.are_connected(definition.network, _waypoint, _previous_waypoint):
		return
	var ahead: Vector3 = _point_position(_waypoint)
	var behind: Vector3 = _point_position(_previous_waypoint)
	if behind.distance_squared_to(threat) > ahead.distance_squared_to(threat):
		_advance_waypoint(_previous_waypoint)


## Returns true once within stop_distance, or as close as the network allows.
func _navigate_to(target: Vector3, move_speed: float, stop_distance: float, delta: float) -> bool:
	var distance: float = position.distance_to(target)
	if distance <= stop_distance:
		return true
	if distance <= DIRECT_RANGE or definition.flies:
		_step_toward(target, move_speed, delta)
		return false
	_repath_left -= delta
	if _repath_left <= 0.0:
		_repath_left = REPATH_SECONDS
		_path = _layout.find_path(definition.network, position, target)
		_path_index = 0
		# Skip the first point if we are already past it.
		if _path.size() > 1 and position.distance_to(_path[1]) < _path[0].distance_to(_path[1]):
			_path_index = 1
	if _path_index >= _path.size():
		return true
	if _step_toward(_path[_path_index] + _spread, move_speed, delta):
		_path_index += 1
	return false


func _step_toward(target: Vector3, move_speed: float, delta: float) -> bool:
	if position.distance_to(target) <= ARRIVE_DISTANCE:
		return true
	_face(target, delta)
	if blocked and _patience > 0.0:
		_patience -= delta
		return false
	if not blocked:
		_patience = minf(_patience + delta, PATIENCE_SECONDS)
	position = position.move_toward(target, move_speed * delta)
	speed = move_speed
	return position.distance_to(target) <= ARRIVE_DISTANCE


func _face(target: Vector3, delta: float) -> void:
	var direction: Vector3 = target - position
	if Vector2(direction.x, direction.z).length_squared() < 0.0001:
		return
	var wanted: float = atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, wanted, minf(TURN_SPEED * delta, 1.0))


func _update_action_name() -> void:
	if state == State.LAUNCHED:
		action_name = ACTION_LAUNCHED
	elif state == State.DOWNED or _is_staged_down():
		action_name = ACTION_DOWNED
	elif _forced_action != &"":
		action_name = _forced_action
	elif definition.flies and state != State.WANDER:
		action_name = ACTION_FLY
	elif speed <= 0.0:
		action_name = ACTION_IDLE
	elif speed >= definition.run_speed:
		action_name = ACTION_RUN
	else:
		action_name = ACTION_WALK


func _is_staged_down() -> bool:
	return (
		state == State.STAGED
		and _staged_action != null
		and _staged_action.kind == IncidentAction.Kind.DOWNED
		and _forced_action == &""
	)


func _set_action_name(value: StringName) -> void:
	action_name = value
	if _figure != null:
		_figure.action = value
