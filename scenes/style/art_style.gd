class_name ArtStyle
extends Node
## The look of the game: muted colours, flat two-tone light, soft air.
## Put it in a scene and it restyles that scene's environment, lights and materials when the
## game starts, so nobody has to rebuild their models. Scene files on disk don't change.

const BUILDING_SHADER: Shader = preload("res://scenes/style/building_flat.gdshader")
## Marks materials that already have the look.
const STYLED: StringName = &"art_styled"

# PLACEHOLDER look values, to be set by the team.
## How wide the edge between light and shade is: 0 = hard, 1 = soft.
const SHADE_SOFTNESS: float = 0.22
## Colourfulness that colours can approach but not pass, and how much of the original they keep.
const MAX_CHROMA: float = 0.115
const CHROMA_KEPT: float = 0.7
## Lightness of the darkest and the brightest colours.
const DARKEST: float = 0.27
const BRIGHTEST: float = 0.955
## Below 1 makes the colours in between lighter.
const MIDTONES: float = 0.9
## Every colour leans slightly towards this colour.
const PAPER := Color(0.98, 0.93, 0.8)
const PAPER_AMOUNT: float = 0.15
## Greys lean further, so concrete and asphalt turn warm.
const PAPER_AMOUNT_GREY: float = 0.45

@export var sky_top := Color(0.66, 0.78, 0.8)
@export var sky_horizon := Color(0.93, 0.91, 0.82)
@export var sun_color := Color(1.0, 0.94, 0.8)
## Low because the Compatibility renderer adds sunlight after brightening both light and shade.
@export var sun_energy: float = 0.085
@export var shade_color := Color(0.8, 0.85, 0.93)
@export var shade_energy: float = 0.72
@export var fog_begin: float = 50.0
@export var fog_end: float = 190.0
@export_range(0.0, 1.0) var fog_strength: float = 0.45
@export var shadow_distance: float = 75.0


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_2X
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
	)
	restyle(get_parent())
	_style_lights(get_parent())
	get_tree().node_added.connect(_style_node)


## Gives every mesh below `root` the look. Call it when a mesh got a new material.
static func restyle(root: Node) -> void:
	_style_node(root)
	for child: Node in root.get_children():
		restyle(child)


## Turns any colour into its muted version. The same colour always gives the same result.
static func soften(color: Color) -> Color:
	var lab: Vector3 = _to_oklab(color)
	var chroma: float = Vector2(lab.y, lab.z).length()
	var kept: float = MAX_CHROMA * tanh(chroma * CHROMA_KEPT / MAX_CHROMA)
	var ratio: float = kept / chroma if chroma > 0.0001 else 0.0
	var paper: Vector3 = _to_oklab(PAPER)
	var lean: float = lerpf(PAPER_AMOUNT_GREY, PAPER_AMOUNT, clampf(chroma / 0.1, 0.0, 1.0))
	# Except black, which would turn olive.
	lean *= smoothstep(0.15, 0.45, lab.x)
	var soft: Color = _from_oklab(Vector3(
		lerpf(DARKEST, BRIGHTEST, pow(maxf(lab.x, 0.0), MIDTONES)),
		lerpf(lab.y * ratio, paper.y, lean),
		lerpf(lab.z * ratio, paper.z, lean),
	))
	soft.a = color.a
	return soft


## Flat two-tone light, no shine. Doesn't change the colour.
static func make_flat(material: BaseMaterial3D) -> void:
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.roughness = SHADE_SOFTNESS
	material.metallic = 0.0
	material.set_meta(STYLED, true)


static func _style_node(node: Node) -> void:
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		_style_material(instance.material_override)
		if instance.mesh != null:
			for i: int in instance.mesh.get_surface_count():
				_style_material(instance.mesh.surface_get_material(i))
				_style_material(instance.get_surface_override_material(i))
	elif node is MultiMeshInstance3D:
		var instance := node as MultiMeshInstance3D
		_style_material(instance.material_override)
		if instance.multimesh != null and instance.multimesh.mesh != null:
			var mesh: Mesh = instance.multimesh.mesh
			for i: int in mesh.get_surface_count():
				_style_material(mesh.surface_get_material(i))
	elif node is SubViewport:
		# Photos get the same smooth edges as the screen.
		(node as SubViewport).msaa_3d = Viewport.MSAA_2X


static func _style_material(material: Material) -> void:
	if material == null or material.has_meta(STYLED):
		return
	if material is BaseMaterial3D:
		var base := material as BaseMaterial3D
		base.albedo_color = soften(base.albedo_color)
		if base.emission_enabled:
			base.emission = soften(base.emission)
		make_flat(base)
	elif material is ShaderMaterial:
		var shaded := material as ShaderMaterial
		if shaded.shader == null:
			return
		if not shaded.shader.resource_path.ends_with("building_windows.gdshader"):
			return
		for key: StringName in [&"wall_color", &"window_color", &"roof_color"]:
			var value: Variant = shaded.get_shader_parameter(key)
			if value is Color:
				shaded.set_shader_parameter(key, soften(value))
		shaded.shader = BUILDING_SHADER
		shaded.set_shader_parameter(&"shade_softness", SHADE_SOFTNESS)
		shaded.set_meta(STYLED, true)


func _style_lights(root: Node) -> void:
	for node: Node in root.find_children("*", "WorldEnvironment", true, false):
		_style_environment((node as WorldEnvironment).environment)
	for node: Node in root.find_children("*", "DirectionalLight3D", true, false):
		var sun := node as DirectionalLight3D
		sun.light_color = sun_color
		sun.light_energy = sun_energy
		sun.light_specular = 0.0
		sun.directional_shadow_max_distance = shadow_distance
		# Flat light shows shadow stripes on walls the sun only grazes, so keep shadows off them.
		sun.shadow_normal_bias = 2.2
		sun.shadow_bias = 0.35
		sun.directional_shadow_split_1 = 0.22
		sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY


func _style_environment(environment: Environment) -> void:
	if environment == null:
		return
	if environment.sky != null and environment.sky.sky_material is ProceduralSkyMaterial:
		var sky := environment.sky.sky_material as ProceduralSkyMaterial
		sky.sky_top_color = sky_top
		sky.sky_horizon_color = sky_horizon
		sky.ground_horizon_color = sky_horizon
		sky.ground_bottom_color = sky_horizon
		sky.sky_curve = 0.25
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = shade_color
	environment.ambient_light_energy = shade_energy
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = sky_horizon
	environment.fog_light_energy = 1.0
	environment.fog_density = fog_strength
	environment.fog_depth_begin = fog_begin
	environment.fog_depth_end = fog_end
	environment.fog_depth_curve = 1.0
	environment.fog_sky_affect = 0.0


## Oklab: a colour space where lightness and colourfulness can be changed separately.
## Formulas by Björn Ottosson (public domain).
static func _to_oklab(color: Color) -> Vector3:
	var c: Color = color.srgb_to_linear()
	var l: float = pow(0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b, 1.0 / 3.0)
	var m: float = pow(0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b, 1.0 / 3.0)
	var s: float = pow(0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b, 1.0 / 3.0)
	return Vector3(
		0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
	)


static func _from_oklab(lab: Vector3) -> Color:
	var l: float = pow(maxf(lab.x + 0.3963377774 * lab.y + 0.2158037573 * lab.z, 0.0), 3.0)
	var m: float = pow(maxf(lab.x - 0.1055613458 * lab.y - 0.0638541728 * lab.z, 0.0), 3.0)
	var s: float = pow(maxf(lab.x - 0.0894841775 * lab.y - 1.2914855480 * lab.z, 0.0), 3.0)
	return Color(
		clampf(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, 0.0, 1.0),
		clampf(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s, 0.0, 1.0),
		clampf(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s, 0.0, 1.0),
	).linear_to_srgb()
