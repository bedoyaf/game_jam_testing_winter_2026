extends Camera3D
## Drifts over the town behind the menus. PLACEHOLDER path.

@export var center := Vector3(0, 6, 14)
@export var radius := Vector2(40, 46)
@export var height: float = 17.0
@export var seconds_per_round: float = 150.0

var _time: float = 0.0


func _process(delta: float) -> void:
	if not current:
		return
	_time += delta
	# Swings from side to side, always looking inland from the sea.
	var angle: float = 0.75 * sin(_time * TAU / seconds_per_round + 0.6)
	position = Vector3(
		center.x + sin(angle) * radius.x, height + 2.0 * sin(_time * 0.11),
		center.z + cos(angle) * radius.y
	)
	look_at(center)
