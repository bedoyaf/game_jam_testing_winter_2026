class_name IncidentDefinition
extends Resource
## A staged happening in the city: who takes part, where, and what they do.

enum Location {
	NEAR_RECRUIT,  ## Around a random agent that fits the first recruited role.
	EVENT_SPOT,  ## At an event spot of the city layout.
}

@export var id: StringName
## Relative chance of being picked. 0 = only started by hand.
@export var weight: float = 1.0  # PLACEHOLDER: value TBD by team
## Seconds after starting before this incident can happen again.
@export var cooldown: float = 20.0  # PLACEHOLDER: value TBD by team
@export var location: Location = Location.NEAR_RECRUIT
## Tags the event spot needs (EVENT_SPOT only).
@export var spot_tags: Array[StringName] = []
@export var recruit_radius: float = 15.0  # PLACEHOLDER: value TBD by team
@export var roles: Array[IncidentRole] = []
## Played in order.
@export var phases: Array[IncidentPhase] = []
