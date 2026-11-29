class_name CityProps
extends Node3D
## Splats and litter left on the ground. The oldest disappear first.

signal dropped(kind: StringName, at: Vector3)

@export var max_props: int = 150  # PLACEHOLDER: value TBD by team

## Set by CityLife. Drop positions are flat; the splats are drawn on the land.
var layout: CityLayout

var _props: Array[MeshInstance3D] = []


func drop(kind: StringName, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = PropLibrary.mesh(kind)
	var up: Vector3 = layout.ground_normal.call(at.x, at.z)
	var turn: float = fposmod(at.x * 7.0 + at.z * 13.0, TAU)
	node.position = layout.on_land(at)
	node.basis = Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, turn)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 70.0
	add_child(node)
	_props.append(node)
	if _props.size() > max_props:
		_props.pop_front().queue_free()
	dropped.emit(kind, at)


func clear() -> void:
	for node: MeshInstance3D in _props:
		node.queue_free()
	_props.clear()
