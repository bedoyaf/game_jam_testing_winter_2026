class_name PlayerEffects
extends Node3D
## Dust, dizzy stars and the soft shadow of one player. Local only, nothing is sent.

const STAR_COUNT: int = 5
const STAR_COLOR := Color(0.95, 0.75, 0.25)

var _dust := CPUParticles3D.new()
var _stars := Node3D.new()
var _time: float = 0.0


func _ready() -> void:
	_build_dust()
	_build_stars()
	add_child(_make_blob())


func set_dust(on: bool) -> void:
	_dust.emitting = on


## Keeps the effects where the player is drawn.
func follow(feet: Vector3, head: Vector3, dizzy: bool, delta: float) -> void:
	global_position = feet
	_stars.visible = dizzy
	if dizzy:
		_time += delta
		_stars.global_position = head
		_stars.rotation.y = _time * 4.0
		_stars.position.y += 0.05 * sin(_time * 6.0)


func _build_dust() -> void:
	var puff := SphereMesh.new()
	puff.radius = 0.12
	puff.height = 0.24
	puff.radial_segments = 8
	puff.rings = 4
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.93, 0.89, 0.8)
	material.set_meta(ArtStyle.STYLED, true)
	puff.material = material
	_dust.mesh = puff
	_dust.emitting = false
	_dust.amount = 14
	_dust.lifetime = 0.55
	_dust.local_coords = false
	_dust.direction = Vector3.UP
	_dust.spread = 60.0
	_dust.initial_velocity_min = 0.5
	_dust.initial_velocity_max = 1.1
	_dust.gravity = Vector3(0, -0.6, 0)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0.4))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1, 0.0))
	_dust.scale_amount_curve = shrink
	_dust.position.y = 0.08
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)


func _build_stars() -> void:
	var mesh: ArrayMesh = _star_mesh()
	for i: int in STAR_COUNT:
		var star := MeshInstance3D.new()
		star.mesh = mesh
		var out := Vector3(0, 0, 0.45).rotated(Vector3.UP, TAU * i / STAR_COUNT)
		star.position = out
		star.rotation.y = TAU * i / STAR_COUNT
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stars.add_child(star)
	_stars.top_level = true
	_stars.visible = false
	add_child(_stars)


func _star_mesh() -> ArrayMesh:
	var b := TownMesh.new()
	for side: float in [1.0, -1.0]:
		for i: int in 5:
			var tip := Vector3(sin(i * TAU / 5.0), cos(i * TAU / 5.0), 0) * 0.15
			var left := Vector3(sin((i - 0.5) * TAU / 5.0), cos((i - 0.5) * TAU / 5.0), 0) * 0.065
			var right := Vector3(sin((i + 0.5) * TAU / 5.0), cos((i + 0.5) * TAU / 5.0), 0) * 0.065
			var middle := Vector3(0, 0, 0.03 * side)
			if side > 0.0:
				b.triangle(middle, right, tip, STAR_COLOR)
				b.triangle(middle, tip, left, STAR_COLOR)
			else:
				b.triangle(middle, tip, right, STAR_COLOR)
				b.triangle(middle, left, tip, STAR_COLOR)
	return b.build()


func _make_blob() -> MeshInstance3D:
	var blob := MeshInstance3D.new()
	blob.mesh = CrowdShadows.disc_mesh()
	blob.material_override = CrowdShadows.material()
	blob.scale = Vector3(0.36, 1.0, 0.36)
	blob.position.y = 0.05
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return blob
