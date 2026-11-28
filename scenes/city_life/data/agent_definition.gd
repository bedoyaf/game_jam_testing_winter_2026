class_name AgentDefinition
extends Resource
## One kind of city inhabitant: a person, an animal, a vehicle or a thing.

@export var id: StringName
## What incidents and reactions match on, e.g. "person", "animal".
@export var tags: Array[StringName] = []
## One of these is picked per agent.
@export var looks: Array[FigureLook] = []
@export var reactions: Array[AgentReaction] = []

@export_group("Movement")
@export var network: CityLayout.Network = CityLayout.Network.WALK
## Moves in straight lines through the air instead of along the network.
@export var flies: bool = false
## Never moves on its own (toilets, tables, ...).
@export var stationary: bool = false
@export var walk_speed: float = 1.5  # PLACEHOLDER: value TBD by team
@export var run_speed: float = 4.0  # PLACEHOLDER: value TBD by team
## Random sideways shift from the path, so crowds don't walk in single file.
@export var path_spread: float = 0.0
## Stops for agents ahead, but only for a few seconds at a time.
@export var brakes: bool = false

@export_group("Contact")
## Touching another agent while moving sends it this stimulus. Empty = never.
@export var contact_stimulus: StringName
@export var contact_radius: float = 0.5  # PLACEHOLDER: value TBD by team
@export var contact_min_speed: float = 0.5  # PLACEHOLDER: value TBD by team


func has_all_tags(wanted: Array[StringName]) -> bool:
	return wanted.all(func(tag: StringName) -> bool: return tags.has(tag))
