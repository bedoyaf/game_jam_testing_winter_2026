class_name CityProps
extends Node3D
## Splats and litter left on the ground. The oldest disappear first.

signal dropped(kind: StringName, at: Vector3)

@export var max_props: int = 150  # PLACEHOLDER: value TBD by team

var _props: Array[MeshInstance3D] = []


func drop(kind: StringName, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = PropLibrary.mesh(kind)
	node.position = at
	node.rotation.y = fposmod(at.x * 7.0 + at.z * 13.0, TAU)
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
