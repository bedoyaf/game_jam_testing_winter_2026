class_name IncidentAction
extends Resource
## What one role does during an incident phase.

enum Kind {
	HOLD,  ## Stay and face the target role, or the location's facing.
	MOVE_TO_ROLE,
	MOVE_TO_LOCATION,
	FLEE_ROLE,
	DOWNED,
	ROAM,  ## Travel the network at random.
	LAUNCH,  ## Get thrown away from the target role, then lie down.
}

@export var role_name: StringName
@export var kind: Kind = Kind.HOLD
## Who to move to, flee from, or face.
@export var target_role: StringName
@export var run: bool = false
@export var stop_distance: float = 1.2  # PLACEHOLDER: value TBD by team
## Added to where the agent moves to (relative to the location's facing).
@export var offset: Vector3 = Vector3.ZERO
## Spread the role on a circle of this size around where it moves to.
@export var ring: float = 0.0
@export var launch_power: float = 6.0  # PLACEHOLDER: value TBD by team
## Pose to show. Empty = default for the movement.
@export var action_name: StringName

@export_group("Appearance")
@export var add_extras: Array[StringName] = []
@export var remove_extras: Array[StringName] = []
## White = no change.
@export var tint: Color = Color.WHITE

@export_group("Leaves behind")
## Dropped once when the action starts.
@export var drop_prop: StringName
## Dropped again and again during the action.
@export var trail_prop: StringName
@export var trail_interval: float = 0.5  # PLACEHOLDER: value TBD by team
