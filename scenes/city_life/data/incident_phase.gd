class_name IncidentPhase
extends Resource
## One step of an incident. Roles without an action here keep their previous one.

@export var duration: float = 5.0  # PLACEHOLDER: value TBD by team
## Move on early once every moving agent of this phase has arrived.
@export var ends_on_arrival: bool = false
@export var actions: Array[IncidentAction] = []

@export_group("Stimulus")
## Sent out when the phase starts. Empty = none.
@export var stimulus: StringName
@export var stimulus_radius: float = 10.0  # PLACEHOLDER: value TBD by team
## Whose position it comes from. Empty = the incident's location.
@export var stimulus_role: StringName
## Send it again every so many seconds. 0 = only once.
@export var stimulus_interval: float = 0.0
