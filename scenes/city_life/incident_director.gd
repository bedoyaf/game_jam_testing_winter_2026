class_name IncidentDirector
extends Node
## Decides when the next incident starts and which one it is.

signal incident_started(id: StringName, location: Vector3)
signal incident_ended(id: StringName)

@export var min_gap: float = 3.0  # PLACEHOLDER: value TBD by team
@export var max_gap: float = 8.0  # PLACEHOLDER: value TBD by team
@export var max_active: int = 6  # PLACEHOLDER: value TBD by team

var active: Array[Incident] = []

var _life: CityLife
var _gap_left: float = 0.0
var _cooldowns: Dictionary[IncidentDefinition, float] = {}


func begin(life: CityLife) -> void:
	_life = life
	_cooldowns.clear()
	_gap_left = _life.rng.randf_range(min_gap, max_gap)


func stop() -> void:
	for incident: Incident in active:
		incident.end()
	active.clear()


func tick(delta: float) -> void:
	for definition: IncidentDefinition in _cooldowns.keys():
		_cooldowns[definition] -= delta
		if _cooldowns[definition] <= 0.0:
			_cooldowns.erase(definition)
	for incident: Incident in active.duplicate():
		incident.tick(delta)
		if incident.finished:
			active.erase(incident)
			incident_ended.emit(incident.definition.id)
	_gap_left -= delta
	if _gap_left <= 0.0:
		_gap_left = _life.rng.randf_range(min_gap, max_gap)
		_start_random()


## Starts this incident now, ignoring weight, cooldown and max_active.
func start_incident(definition: IncidentDefinition) -> bool:
	if definition.phases.is_empty():
		push_warning("Incident '%s' has no phases." % definition.id)
		return false
	var incident := Incident.new(definition, _life)
	if not incident.try_begin():
		return false
	active.append(incident)
	_cooldowns[definition] = definition.cooldown
	incident_started.emit(definition.id, incident.location)
	return true


func _start_random() -> void:
	if active.size() >= max_active:
		return
	var options: Array[IncidentDefinition] = []
	for definition: IncidentDefinition in _life.catalog.incidents:
		if definition.weight > 0.0 and not _cooldowns.has(definition):
			options.append(definition)
	# If the picked one can't find a cast right now, try another.
	while not options.is_empty():
		var picked: IncidentDefinition = _pick_weighted(options)
		if start_incident(picked):
			return
		options.erase(picked)


func _pick_weighted(options: Array[IncidentDefinition]) -> IncidentDefinition:
	var total: float = 0.0
	for option: IncidentDefinition in options:
		total += option.weight
	var roll: float = _life.rng.randf() * total
	for option: IncidentDefinition in options:
		roll -= option.weight
		if roll <= 0.0:
			return option
	return options.back()
