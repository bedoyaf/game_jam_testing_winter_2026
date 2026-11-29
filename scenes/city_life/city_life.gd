class_name CityLife
extends Node3D
## Runs everything alive in the city. Give it a CityLayout and call start().

signal agent_spawned(agent: CityAgent)
signal agent_removed(agent_id: int)

const BRAKE_DISTANCE: float = 4.0  # PLACEHOLDER: value TBD by team
const BRAKE_RADIUS: float = 1.5  # PLACEHOLDER: value TBD by team

@export var catalog: CityCatalog
## Seconds between checks for contacts and stimuli. Movement runs every physics frame.
@export var sense_interval: float = 0.15
## How long agents of a finished incident stay around.
@export var retire_seconds: float = 15.0  # PLACEHOLDER: value TBD by team

var layout: CityLayout
var rng := RandomNumberGenerator.new()
## Turn off on clients that only display agents simulated elsewhere.
var simulating: bool = true
var agents: Array[CityAgent] = []

var _grid := AgentGrid.new()
var _stimuli: Array[Stimulus] = []
var _retiring: Dictionary[CityAgent, float] = {}
var _next_agent_id: int = 0
var _sense_left: float = 0.0
var _running: bool = false
var _shadows := CrowdShadows.new()

var _definitions: Array[AgentDefinition] = []

@onready var director: IncidentDirector = $IncidentDirector
@onready var props: CityProps = $Props


func _ready() -> void:
	add_child(_shadows)


func _process(delta: float) -> void:
	if _running and not simulating:
		for agent: CityAgent in agents:
			agent.smooth_remote(delta)
			agent.stand_on_land(delta)
	if _running:
		_shadows.update(agents, layout)


func _physics_process(delta: float) -> void:
	if not _running or not simulating:
		return
	for agent: CityAgent in agents:
		agent.simulate(delta)
		agent.stand_on_land(delta)
	director.tick(delta)
	_tick_retiring(delta)
	_sense_left -= delta
	if _sense_left <= 0.0:
		_sense_left = sense_interval
		_grid.rebuild(agents)
		_check_surroundings()
		_deliver_stimuli()


## Positions in the layout are in this node's local space; keep it at the city's origin.
func start(city_layout: CityLayout, random_seed: int) -> void:
	stop()
	layout = city_layout
	props.layout = layout
	_definitions = catalog.all_definitions()
	rng.seed = random_seed
	simulating = true
	_running = true
	for entry: PopulationEntry in catalog.population:
		var network: CityLayout.Network = entry.definition.network
		if not layout.has_points(network):
			push_warning("City layout has no points for '%s'." % entry.definition.id)
			continue
		for i: int in entry.count:
			var point: int = layout.random_point(network, rng)
			spawn_agent(entry.definition, layout.point_position(network, point))
	_grid.rebuild(agents)
	director.begin(self)


## Shows a city that another client simulates; feed it with apply_snapshot().
func start_remote(city_layout: CityLayout) -> void:
	stop()
	layout = city_layout
	props.layout = layout
	_definitions = catalog.all_definitions()
	simulating = false
	_running = true


## Turns a displayed city into a simulated one, after the old host left.
func take_over() -> void:
	if not _running or simulating:
		return
	simulating = true
	rng.randomize()
	var residents: Array[AgentDefinition] = []
	for entry: PopulationEntry in catalog.population:
		residents.append(entry.definition)
	for agent: CityAgent in agents:
		_next_agent_id = maxi(_next_agent_id, agent.agent_id + 1)
		agent.take_over()
		if not residents.has(agent.definition):
			retire_agent(agent)
	_grid.rebuild(agents)
	director.begin(self)


## The complete visible state of all agents.
func take_snapshot() -> PackedByteArray:
	return CrowdSnapshot.encode(agents, _definitions)


## Shows a snapshot: creates, updates and removes agents to match it.
func apply_snapshot(bytes: PackedByteArray) -> void:
	if not _running or simulating:
		return
	var known: Dictionary[int, CityAgent] = {}
	for agent: CityAgent in agents:
		known[agent.agent_id] = agent
	for entry: CrowdSnapshot.Entry in CrowdSnapshot.decode(bytes, _definitions):
		var agent: CityAgent = known.get(entry.id)
		if agent == null:
			_next_agent_id = entry.id
			agent = spawn_agent(entry.definition, entry.position)
		known.erase(entry.id)
		agent.show_remote(entry.position, entry.yaw, entry.pose, entry.extras, entry.tint)
	for agent: CityAgent in known.values():
		remove_agent(agent)


func is_running() -> bool:
	return _running


func stop() -> void:
	director.stop()
	for agent: CityAgent in agents.duplicate():
		remove_agent(agent)
	props.clear()
	_stimuli.clear()
	_sense_left = 0.0
	_next_agent_id = 0
	_running = false


func spawn_agent(definition: AgentDefinition, at: Vector3) -> CityAgent:
	var agent := CityAgent.new()
	agent.setup(_next_agent_id, definition, layout, rng)
	_next_agent_id += 1
	agent.position = at
	agent.stimulus_emitted.connect(_on_agent_stimulus_emitted.bind(agent))
	agent.prop_dropped.connect(props.drop)
	add_child(agent)
	agents.append(agent)
	agent_spawned.emit(agent)
	return agent


func remove_agent(agent: CityAgent) -> void:
	agents.erase(agent)
	_retiring.erase(agent)
	_grid.remove(agent)
	agent_removed.emit(agent.agent_id)
	agent.queue_free()


## Removes the agent after a while. Until then it lives on but can't be recruited.
func retire_agent(agent: CityAgent) -> void:
	_retiring[agent] = retire_seconds


## Makes everyone within radius notice something. Anything may call this;
## source is the agent that caused it, or null.
func emit_stimulus(
	kind: StringName, at: Vector3, radius: float, source: CityAgent = null
) -> void:
	_stimuli.append(Stimulus.new(kind, at, radius, source))


## Agents within radius that an incident may recruit.
func agents_near(at: Vector3, radius: float) -> Array[CityAgent]:
	return _grid.query(at, radius).filter(_is_free)


## Agents with all given tags that an incident may recruit.
func free_agents(tags: Array[StringName]) -> Array[CityAgent]:
	return agents.filter(
		func(agent: CityAgent) -> bool:
			return _is_free(agent) and agent.definition.has_all_tags(tags)
	)


func _is_free(agent: CityAgent) -> bool:
	return agent.can_be_interrupted() and not _retiring.has(agent)


func _tick_retiring(delta: float) -> void:
	for agent: CityAgent in _retiring.keys():
		_retiring[agent] -= delta
		if _retiring[agent] <= 0.0:
			remove_agent(agent)


func _check_surroundings() -> void:
	for agent: CityAgent in agents:
		var definition: AgentDefinition = agent.definition
		if definition.brakes:
			agent.blocked = _is_way_blocked(agent)
		if definition.contact_stimulus == &"" or agent.speed < definition.contact_min_speed:
			continue
		for other: CityAgent in _grid.query(agent.position, definition.contact_radius):
			if other != agent:
				other.notice(definition.contact_stimulus, agent.position, agent)


func _is_way_blocked(agent: CityAgent) -> bool:
	var ahead: Vector3 = agent.position - agent.basis.z * BRAKE_DISTANCE
	for other: CityAgent in _grid.query(ahead, BRAKE_RADIUS):
		if other != agent:
			return true
	return false


func _deliver_stimuli() -> void:
	# Stimuli caused by these reactions wait for the next check, so chains spread over time.
	var current: Array[Stimulus] = _stimuli
	_stimuli = []
	for stimulus: Stimulus in current:
		var source: CityAgent = null
		if is_instance_valid(stimulus.source):
			source = stimulus.source
		for agent: CityAgent in _grid.query(stimulus.position, stimulus.radius):
			if agent != source:
				agent.notice(stimulus.kind, stimulus.position, source)


func _on_agent_stimulus_emitted(kind: StringName, radius: float, agent: CityAgent) -> void:
	emit_stimulus(kind, agent.position, radius, agent)


class Stimulus:
	var kind: StringName
	var position: Vector3
	var radius: float
	var source: CityAgent

	func _init(
		stimulus_kind: StringName, at: Vector3, stimulus_radius: float, caused_by: CityAgent
	) -> void:
		kind = stimulus_kind
		position = at
		radius = stimulus_radius
		source = caused_by
