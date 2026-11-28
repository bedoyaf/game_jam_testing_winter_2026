class_name IncidentRole
extends Resource
## One part in an incident, played by one or more agents.

enum Source {
	RECRUIT,  ## Use agents already in the city.
	SPAWN,  ## Create new agents for this incident.
}

## Must be unique within the incident.
@export var role_name: StringName
@export var source: Source = Source.RECRUIT
@export var count: int = 1

@export_group("Recruit")
@export var required_tags: Array[StringName] = []

@export_group("Spawn")
@export var definition: AgentDefinition
## If false, spawned agents stay and live on in the city.
@export var remove_when_done: bool = true
## Spawn on the network about this far away instead of at the location.
@export var spawn_distance: float = 0.0
## Relative to the location (and its facing).
@export var spawn_offset: Vector3 = Vector3.ZERO
## Spread the spawned agents on a circle of this size.
@export var spawn_ring: float = 0.0
## Index of the phase at which these agents appear.
@export var join_phase: int = 0
