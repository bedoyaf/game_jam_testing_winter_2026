class_name AgentReaction
extends Resource
## "When I notice this stimulus, do that." Reactions may emit a stimulus of
## their own, which is how small incidents spread through a crowd.
## If several reactions fit a stimulus, the first one whose chance succeeds wins.

enum Response { FLEE, APPROACH, WATCH, DOWNED, LAUNCH }

@export var stimulus: StringName
## Only react if whoever caused it has all these tags. Empty = any cause.
@export var source_tags: Array[StringName] = []
## WATCH turns to the cause and plays action_name. LAUNCH throws the agent away from it.
@export var response: Response = Response.WATCH
@export_range(0.0, 1.0) var chance: float = 1.0  # PLACEHOLDER: value TBD by team
@export var duration: float = 4.0  # PLACEHOLDER: value TBD by team
## Seconds before this agent can use this reaction again.
@export var cooldown: float = 10.0  # PLACEHOLDER: value TBD by team
## Pose to show while reacting. Empty = default for the response.
@export var action_name: StringName
## Distance thrown (LAUNCH only).
@export var launch_power: float = 5.0  # PLACEHOLDER: value TBD by team

@export_group("Leaves behind")
@export var drops_prop: StringName
## Worn while reacting.
@export var adds_extra: StringName
## Colours the agent for a while. White = no change.
@export var tint: Color = Color.WHITE

@export_group("Chain reaction")
@export var emits_stimulus: StringName
@export var emits_radius: float = 6.0  # PLACEHOLDER: value TBD by team
