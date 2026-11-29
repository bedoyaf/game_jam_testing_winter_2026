class_name CarHits
extends Node
## Lets vehicles of the city life touch the local player: moving ones knock the player over,
## standing ones are just in the way. Every client checks this for its own player only.

const VEHICLE: StringName = &"vehicle"
const PLAYER_RADIUS: float = 0.3
## Half width and half length of a vehicle at scale 1.
const HALF_SIZE := Vector2(0.95, 2.15)
const REACH_UP: float = 2.2
## Further in one step is a jump, not driving.
const MAX_STEP: float = 2.0

# PLACEHOLDER tuning values, to be set by the team.
## Slower vehicles don't hurt.
@export var min_speed: float = 2.0
@export var push_forward: float = 7.0
@export var push_aside: float = 2.5
@export var push_up: float = 5.5

## Set by Game.
var life: CityLife
var player: NetPlayer

var _last_positions: Dictionary[int, Vector3] = {}
var _speeds: Dictionary[int, Vector3] = {}


func _physics_process(delta: float) -> void:
	if life == null or not is_instance_valid(player) or not life.is_running():
		_last_positions.clear()
		return
	for agent: CityAgent in life.agents:
		if agent.definition.tags.has(VEHICLE) and agent.action_name != Figure.HIDDEN:
			_check(agent, delta)


func _check(agent: CityAgent, delta: float) -> void:
	var at: Vector3 = agent.drawn_position()
	var step: Vector3 = at - _last_positions.get(agent.agent_id, at)
	_last_positions[agent.agent_id] = at
	if step.length() > MAX_STEP:
		step = Vector3.ZERO
	# Displayed vehicles move unevenly between two network updates.
	var driving: Vector3 = _speeds.get(agent.agent_id, Vector3.ZERO).lerp(step / delta, 0.25)
	_speeds[agent.agent_id] = driving
	var looks: Array[FigureLook] = agent.definition.looks
	var size: Vector3 = looks[agent.agent_id % looks.size()].scale
	var reach := Vector2(HALF_SIZE.x * size.x, HALF_SIZE.y * size.z) + Vector2.ONE * PLAYER_RADIUS
	var offset: Vector3 = (player.global_position - at).rotated(Vector3.UP, -agent.rotation.y)
	if absf(offset.x) > reach.x or absf(offset.z) > reach.y or absf(offset.y) > REACH_UP:
		return
	var flat := Vector3(driving.x, 0, driving.z)
	if flat.length() >= min_speed:
		var aside: Vector3 = agent.basis.x * (1.0 if offset.x >= 0.0 else -1.0)
		player.knock_over(
			flat.normalized() * push_forward + aside * push_aside + Vector3.UP * push_up
		)
	else:
		_push_out(agent, offset, reach)


func _push_out(agent: CityAgent, offset: Vector3, reach: Vector2) -> void:
	var out_x: float = reach.x - absf(offset.x)
	var out_z: float = reach.y - absf(offset.z)
	var push: Vector3
	if out_x < out_z:
		push = agent.basis.x * signf(offset.x) * out_x
	else:
		push = agent.basis.z * signf(offset.z) * out_z
	player.move_and_collide(push)
