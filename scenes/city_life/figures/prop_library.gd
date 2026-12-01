class_name PropLibrary
extends RefCounted
## Every prop, extra and ground splat, built from simple shapes and cached.
## Figures face -Z. Body extras are relative to the hips, hand extras to the hand.

enum Slot { ROOT, BODY, HAND }

const SKIN := Color(0.93, 0.72, 0.56)
const BROWN := Color(0.36, 0.2, 0.08)
const PUKE := Color(0.62, 0.72, 0.2)
const PEE := Color(0.95, 0.85, 0.25)
const POTTY_BLUE := Color(0.1, 0.45, 0.9)
const WOOD := Color(0.5, 0.32, 0.16)
const BARK := Color(0.36, 0.24, 0.14)
const LEAVES := Color(0.2, 0.55, 0.22)
const SMOKE := Color(0.75, 0.75, 0.78)
## Written on the protester's sign (decided by the team).
const PROTEST_SIGN_TEXT: String = "Stop protests!"
# PLACEHOLDER: mascot costume colours, an original design until the team restyles it.
const MASCOT_FUR := Color(0.98, 0.55, 0.12)
const MASCOT_BELLY := Color(1.0, 0.88, 0.6)
# PLACEHOLDER colours for the alien incident.
const ALIEN_SKIN := Color(0.55, 0.85, 0.45)
const UFO_METAL := Color(0.72, 0.75, 0.8)
const GOLD := Color(0.95, 0.75, 0.2)

const _SLOTS: Dictionary[StringName, Slot] = {
	&"huge_ass": Slot.BODY, &"underpants": Slot.BODY, &"censor": Slot.BODY,
	&"pants_pile": Slot.BODY, &"globe": Slot.BODY, &"police_cap": Slot.BODY,
	&"veil": Slot.BODY, &"dress": Slot.BODY, &"trenchcoat": Slot.BODY, &"tears": Slot.BODY,
	&"vomit_stream": Slot.BODY, &"bow_tie": Slot.BODY, &"collar": Slot.BODY, &"hearts": Slot.BODY,
	&"granny": Slot.BODY, &"cigarette": Slot.BODY, &"mascot_costume": Slot.BODY,
	&"head_splat": Slot.BODY, &"ufo_beam": Slot.BODY, &"alien_head": Slot.BODY,
	&"balaclava": Slot.BODY, &"mayor_chain": Slot.BODY,
	&"kebab": Slot.HAND, &"sandwich": Slot.HAND, &"phone": Slot.HAND, &"handbag": Slot.HAND,
	&"flat_sign": Slot.HAND, &"money": Slot.HAND, &"camera": Slot.HAND, &"baton": Slot.HAND,
	&"protest_sign": Slot.HAND,
}
## Every kind. The position in this list is what goes over the network.
const KINDS: Array[StringName] = [
	&"huge_ass", &"underpants", &"censor", &"pants_pile", &"globe", &"police_cap", &"veil",
	&"dress", &"trenchcoat", &"tears", &"vomit_stream", &"bow_tie", &"collar", &"hearts",
	&"granny", &"kebab", &"sandwich", &"phone", &"handbag", &"flat_sign", &"money", &"camera",
	&"baton", &"pee_stream", &"gas_cloud", &"raccoon_driver", &"sewage_tank", &"porta_potty",
	&"coffin", &"shaker", &"dinner_table", &"soapbox", &"poop", &"poop_lake", &"puke_puddle",
	&"pee_puddle", &"blue_puddle", &"gull_splat", &"sewage", &"dropped_sandwich",
	# Added later: always append, never reorder (other clients decode by position).
	&"root_tree", &"protest_sign", &"cigarette", &"smoke_cloud", &"mascot_costume", &"head_splat",
	&"ufo", &"ufo_beam", &"alien_head", &"balaclava", &"mayor_chain",
]
const _SEE_THROUGH: Array[StringName] = [&"gas_cloud", &"smoke_cloud", &"ufo_beam"]

static var _cache: Dictionary[StringName, Mesh] = {}


static func slot_of(kind: StringName) -> Slot:
	return _SLOTS.get(kind, Slot.ROOT)


static func mesh(kind: StringName) -> Mesh:
	if not _cache.has(kind):
		var built: ArrayMesh = _build(kind).build()
		if _SEE_THROUGH.has(kind):
			built.surface_set_material(0, MeshBuilder.see_through_material())
		_cache[kind] = built
	return _cache[kind]


static func _build(kind: StringName) -> MeshBuilder:
	var b := MeshBuilder.new()
	match kind:
		# Worn on the body
		&"huge_ass":
			for side: float in [-0.27, 0.27]:
				b.ball(Vector3(side, -0.02, 0.36), Vector3(0.72, 0.78, 0.85), Color(0.2, 0.3, 0.75))
		&"underpants":
			b.box(Vector3(0, 0.0, 0), Vector3(0.44, 0.24, 0.3), Color.WHITE)
			for spot: Vector3 in [Vector3(-0.1, 0.02, -0.15), Vector3(0.1, -0.04, -0.15)]:
				b.ball(spot, Vector3(0.1, 0.1, 0.03), Color.RED)
		&"censor":
			for x: int in 4:
				for y: int in 4:
					var shade: float = 0.45 + 0.13 * ((x * 3 + y * 5) % 4)
					for z: float in [-0.22, 0.22]:
						b.box(
							Vector3(-0.21 + 0.14 * x, -0.23 + 0.14 * y, z),
							Vector3(0.14, 0.14, 0.04), Color(shade, shade * 0.85, shade * 0.75)
						)
		&"pants_pile":
			for i: int in 5:
				b.box(
					Vector3(0, 0.2 + 0.09 * i, -0.38), Vector3(0.5, 0.09, 0.3),
					Color.from_hsv(i * 0.19, 0.7, 0.7)
				)
		&"globe":
			b.ball(Vector3(0, 0.3, 0), Vector3(1.25, 1.25, 1.25), Color(0.15, 0.45, 0.95))
			for land: Vector3 in [
				Vector3(-0.2, 0.5, -0.5), Vector3(0.3, 0.2, -0.48), Vector3(0.5, 0.45, 0.25),
				Vector3(-0.5, 0.15, 0.25), Vector3(0.0, 0.7, 0.4),
			]:
				b.ball(land, Vector3(0.4, 0.3, 0.3), Color(0.2, 0.75, 0.25))
		&"police_cap":
			b.tube(Vector3(0, 0.98, 0), 0.17, 0.22, 0.12, Color(0.08, 0.12, 0.35))
			b.box(Vector3(0, 0.93, -0.2), Vector3(0.3, 0.03, 0.14), Color.BLACK)
		&"veil":
			b.tube(Vector3(0, 0.75, 0.1), 0.35, 0.14, 0.55, Color(0.97, 0.97, 1.0))
		&"dress":
			b.tube(Vector3(0, -0.35, 0), 0.6, 0.2, 0.85, Color(0.97, 0.97, 1.0))
		&"trenchcoat":
			b.tube(Vector3(0, 0.0, 0), 0.4, 0.3, 1.3, Color(0.72, 0.6, 0.38))
			b.tube(Vector3(0, 0.96, 0), 0.3, 0.3, 0.04, Color(0.3, 0.22, 0.14))
			b.tube(Vector3(0, 1.04, 0), 0.18, 0.16, 0.18, Color(0.3, 0.22, 0.14))
		&"tears":
			for side: float in [-0.09, 0.09]:
				b.tube(Vector3(side, 0.62, -0.2), 0.04, 0.02, 0.35, Color(0.4, 0.7, 1.0))
		&"vomit_stream":
			b.tube(Vector3(0, 0.5, -0.42), 0.16, 0.05, 0.7, PUKE, Vector3(0.75, 0, 0))
			b.ball(Vector3(0, 0.22, -0.7), Vector3(0.35, 0.25, 0.35), PUKE)
		&"bow_tie":
			for side: float in [-1.0, 1.0]:
				b.box(Vector3(side * 0.07, 0.52, -0.16), Vector3(0.1, 0.09, 0.04), Color.BLACK)
			b.box(Vector3(0, 0.35, -0.145), Vector3(0.16, 0.3, 0.02), Color.WHITE)
		&"collar":
			b.box(Vector3(0, 0.5, -0.15), Vector3(0.14, 0.07, 0.03), Color.WHITE)
		&"hearts":
			for i: int in 3:
				var at := Vector3(-0.3 + 0.3 * i, 0.85 + 0.15 * (i % 2), 0)
				var pink := Color(1.0, 0.25, 0.5)
				b.ball(at + Vector3(-0.05, 0.04, 0), Vector3(0.13, 0.13, 0.08), pink)
				b.ball(at + Vector3(0.05, 0.04, 0), Vector3(0.13, 0.13, 0.08), pink)
				b.box(at - Vector3(0, 0.02, 0), Vector3(0.12, 0.12, 0.07), pink, Vector3(0, 0, PI / 4))
		&"granny":
			b.ball(Vector3(0, 0.98, 0.1), Vector3(0.2, 0.2, 0.2), Color(0.8, 0.8, 0.83))
			b.tube(Vector3(0, -0.25, 0), 0.36, 0.22, 0.55, Color(0.55, 0.3, 0.6))
		# Held in the hand
		&"kebab":
			b.tube(Vector3(0, 0, -0.08), 0.09, 0.06, 0.3, Color(0.85, 0.65, 0.35), Vector3(-1.2, 0, 0))
			b.ball(Vector3(0, 0.05, -0.22), Vector3(0.16, 0.12, 0.12), Color(0.4, 0.7, 0.2))
		&"sandwich":
			b.box(Vector3(0, 0.05, -0.1), Vector3(0.28, 0.05, 0.22), Color(0.9, 0.72, 0.4))
			b.box(Vector3(0, 0, -0.1), Vector3(0.3, 0.05, 0.24), Color(0.4, 0.75, 0.2))
			b.box(Vector3(0, -0.05, -0.1), Vector3(0.28, 0.05, 0.22), Color(0.9, 0.72, 0.4))
		&"phone":
			b.box(Vector3(0, -0.5, 0), Vector3(0.04, 1.0, 0.04), Color(0.2, 0.2, 0.2))
			b.box(Vector3(0, -1.05, 0), Vector3(0.2, 0.1, 0.34), Color.BLACK)
		&"handbag":
			b.box(Vector3(0, -0.22, 0), Vector3(0.16, 0.26, 0.34), Color(0.75, 0.1, 0.25))
		&"flat_sign":
			b.box(Vector3(0, -0.5, 0), Vector3(0.05, 1.1, 0.05), WOOD)
			b.box(Vector3(0, -1.2, 0), Vector3(0.9, 0.7, 0.05), Color.WHITE)
			b.box(Vector3(0, -1.2, 0), Vector3(0.7, 0.1, 0.08), Color(0.15, 0.45, 0.95))
		&"money":
			for i: int in 4:
				b.box(
					Vector3(-0.09 + 0.06 * i, -0.12, 0), Vector3(0.04, 0.22, 0.14),
					Color(0.3, 0.75, 0.3), Vector3(0, 0, -0.3 + 0.2 * i)
				)
		&"camera":
			b.box(Vector3(0, -0.08, 0), Vector3(0.3, 0.14, 0.2), Color(0.1, 0.1, 0.1))
			b.tube(Vector3(0, -0.22, 0), 0.08, 0.08, 0.16, Color(0.25, 0.25, 0.25))
		&"baton":
			b.tube(Vector3(0, -0.25, 0), 0.035, 0.035, 0.6, Color.BLACK)
		# Around the figure
		&"pee_stream":
			b.tube(Vector3(0, 0.55, -0.4), 0.04, 0.025, 0.8, PEE, Vector3(0.9, 0, 0))
		&"gas_cloud":
			var gas := Color(0.5, 0.75, 0.15)
			for puff: Vector3 in [
				Vector3(0, 0.6, 0.6), Vector3(0.9, 0.9, 0.9), Vector3(-0.9, 0.8, 0.8),
				Vector3(0.3, 1.5, 1.2), Vector3(-0.5, 1.4, 0.2), Vector3(0.6, 0.6, -0.5),
			]:
				b.ball(puff, Vector3(1.5, 1.3, 1.5), gas)
		&"raccoon_driver":
			b.ball(Vector3(-0.4, 1.75, -0.2), Vector3(0.6, 0.5, 0.5), Color(0.5, 0.5, 0.52))
			b.box(Vector3(-0.4, 1.78, -0.42), Vector3(0.5, 0.13, 0.1), Color.BLACK)
			for side: float in [-0.6, -0.2]:
				b.ball(Vector3(side, 2.02, -0.2), Vector3(0.16, 0.18, 0.1), Color(0.3, 0.3, 0.32))
				b.ball(Vector3(side * 0.5 - 0.2, 1.79, -0.47), Vector3(0.08, 0.08, 0.06), Color.WHITE)
			b.tube(Vector3(0.3, 1.6, 0.5), 0.12, 0.16, 0.9, Color(0.35, 0.35, 0.37), Vector3(0.9, 0, 0))
		&"sewage_tank":
			b.tube(Vector3(0, 1.7, 0.6), 0.95, 0.95, 4.2, Color(0.35, 0.4, 0.25), Vector3(PI / 2, 0, 0))
			b.tube(Vector3(0, 1.0, 2.9), 0.25, 0.25, 0.8, Color(0.15, 0.15, 0.15), Vector3(0.6, 0, 0))
			b.ball(Vector3(0, 0.6, 3.3), Vector3(1.4, 1.0, 1.2), BROWN)
		# Things
		&"porta_potty":
			b.box(Vector3(0, 1.15, 0), Vector3(1.2, 2.2, 1.2), POTTY_BLUE)
			b.box(Vector3(0, 2.32, 0), Vector3(1.3, 0.16, 1.3), Color.WHITE)
			b.box(Vector3(0, 1.1, -0.61), Vector3(0.9, 1.9, 0.04), Color(0.5, 0.75, 1.0))
			b.box(Vector3(0.32, 1.15, -0.65), Vector3(0.12, 0.12, 0.04), Color.RED)
		&"coffin":
			b.box(Vector3(0, 0.45, 0), Vector3(0.8, 0.5, 2.1), WOOD)
			b.box(Vector3(0, 0.73, 0), Vector3(0.7, 0.1, 2.0), Color(0.62, 0.4, 0.2))
			b.box(Vector3(0, 0.8, 0), Vector3(0.1, 0.04, 1.0), Color(0.95, 0.8, 0.3))
			b.box(Vector3(0, 0.8, -0.2), Vector3(0.5, 0.04, 0.1), Color(0.95, 0.8, 0.3))
			for wheel: Vector3 in [
				Vector3(-0.35, 0.12, -0.8), Vector3(0.35, 0.12, -0.8),
				Vector3(-0.35, 0.12, 0.8), Vector3(0.35, 0.12, 0.8),
			]:
				b.tube(wheel, 0.12, 0.12, 0.08, Color.BLACK, Vector3(0, 0, PI / 2))
		&"shaker":
			b.tube(Vector3(0, 0.45, 0), 0.22, 0.28, 0.8, Color(0.15, 0.15, 0.18))
			b.tube(Vector3(0, 0.92, 0), 0.28, 0.24, 0.16, Color(1.0, 0.35, 0.1))
			b.box(Vector3(0.1, 1.04, 0), Vector3(0.16, 0.1, 0.12), Color(1.0, 0.35, 0.1))
		&"dinner_table":
			b.tube(Vector3(0, 0.4, 0), 0.1, 0.1, 0.8, WOOD)
			b.tube(Vector3(0, 0.8, 0), 0.6, 0.6, 0.06, Color(0.9, 0.1, 0.15))
			b.tube(Vector3(0, 1.0, 0), 0.03, 0.03, 0.35, Color.WHITE)
			b.ball(Vector3(0, 1.22, 0), Vector3(0.07, 0.14, 0.07), Color(1.0, 0.75, 0.2))
		&"soapbox":
			b.box(Vector3(0, 0.2, 0), Vector3(0.9, 0.4, 0.9), WOOD)
		# Ground splats
		&"poop":
			b.ball(Vector3(0, 0.06, 0), Vector3(0.34, 0.14, 0.34), BROWN)
			b.ball(Vector3(0.02, 0.14, 0), Vector3(0.2, 0.12, 0.2), BROWN)
		&"poop_lake":
			_puddle(b, 1.6, BROWN)
		&"puke_puddle":
			_puddle(b, 0.7, PUKE)
		&"pee_puddle":
			_puddle(b, 0.6, PEE)
		&"blue_puddle":
			_puddle(b, 1.5, POTTY_BLUE)
		&"gull_splat":
			_puddle(b, 0.35, Color(0.95, 0.95, 0.9))
		&"sewage":
			_puddle(b, 1.3, Color(0.3, 0.24, 0.08))
		&"dropped_sandwich":
			b.box(Vector3(0, 0.05, 0), Vector3(0.28, 0.06, 0.22), Color(0.9, 0.72, 0.4), Vector3(0, 0.6, 0))
			b.box(Vector3(0.2, 0.03, 0.1), Vector3(0.26, 0.04, 0.2), Color(0.4, 0.75, 0.2))
		# Added later
		&"root_tree":
			_build_root_tree(b)
		&"protest_sign":
			# Like flat_sign: hangs down from the hand, so a raised arm holds it above the head.
			b.box(Vector3(0, -0.55, 0), Vector3(0.05, 1.2, 0.05), WOOD)
			b.box(Vector3(0, -1.3, 0), Vector3(1.1, 0.62, 0.04), Color(0.96, 0.92, 0.78))
		&"cigarette":
			# Hangs from the side of an animal's snout (FigureMeshes.animal_body).
			_segment(b, Vector3(0.06, 0.37, -0.88), Vector3(0.3, 0.38, -0.98), 0.024, Color.WHITE)
			b.ball(Vector3(0.31, 0.38, -0.985), Vector3(0.06, 0.06, 0.06), Color(1.0, 0.35, 0.1))
			for i: int in 3:
				var size: float = 0.09 + 0.04 * i
				b.ball(Vector3(0.32 + 0.03 * (i % 2), 0.5 + 0.15 * i, -0.97), Vector3.ONE * size, SMOKE)
		&"smoke_cloud":
			for puff: Vector3 in [
				Vector3(0, 0.9, -1.4), Vector3(0.4, 1.1, -1.8), Vector3(-0.4, 1.0, -1.9),
				Vector3(0.1, 1.4, -2.2), Vector3(-0.2, 0.8, -2.4),
			]:
				b.ball(puff, Vector3(0.9, 0.7, 0.9), SMOKE)
		&"mascot_costume":
			_build_mascot_costume(b)
		&"head_splat":
			var splat := Color(0.96, 0.96, 0.9)
			b.ball(Vector3(0.03, 0.97, -0.02), Vector3(0.3, 0.09, 0.3), splat)
			b.ball(Vector3(-0.05, 1.0, 0.04), Vector3(0.12, 0.08, 0.12), splat)
			for drip: Vector3 in [Vector3(0.1, 0.86, -0.155), Vector3(-0.09, 0.89, -0.155), Vector3(0.155, 0.88, 0.02)]:
				b.box(drip, Vector3(0.035, 0.16, 0.02), splat)
		&"ufo":
			# A flying saucer, its centre at the origin. PLACEHOLDER design.
			b.ball(Vector3.ZERO, Vector3(3.6, 0.55, 3.6), UFO_METAL)
			b.ball(Vector3(0, -0.12, 0), Vector3(2.2, 0.4, 2.2), UFO_METAL.darkened(0.3))
			b.ball(Vector3(0, 0.3, 0), Vector3(1.3, 0.9, 1.3), Color(0.6, 0.95, 0.9))
			for i: int in 10:
				var around := Vector3(0, 0, 1.62).rotated(Vector3.UP, TAU * i / 10.0)
				b.ball(around, Vector3(0.18, 0.18, 0.18), Color(1.0, 0.9, 0.3))
		&"ufo_beam":
			# A see-through cone from the saucer down to the ground (it hovers about 3.5 m up).
			b.tube(Vector3(0, -1.8, 0), 1.5, 0.6, 3.5, Color(0.65, 1.0, 0.6))
		&"alien_head":
			# Big bald head over a person's head; skin and hair should be ALIEN_SKIN too.
			b.ball(Vector3(0, 0.84, 0), Vector3(0.5, 0.58, 0.48), ALIEN_SKIN)
			for side: float in [-1.0, 1.0]:
				b.ball(Vector3(side * 0.1, 0.84, -0.215), Vector3(0.15, 0.1, 0.06), Color(0.05, 0.05, 0.08))
			b.box(Vector3(0, 0.67, -0.2), Vector3(0.08, 0.015, 0.02), Color(0.2, 0.35, 0.15))
		&"balaclava":
			b.box(Vector3(0, 0.79, 0), Vector3(0.3, 0.33, 0.3), Color(0.07, 0.07, 0.08))
			b.box(Vector3(0, 0.8, -0.152), Vector3(0.2, 0.07, 0.01), Color.WHITE)
			for side: float in [-1.0, 1.0]:
				b.box(Vector3(side * 0.06, 0.8, -0.158), Vector3(0.035, 0.045, 0.01), Color.BLACK)
		&"mayor_chain":
			# Chain of office: gold links over the shoulders down to a medallion.
			for i: int in 9:
				var t: float = i / 8.0
				var x: float = lerpf(-0.15, 0.15, t)
				var y: float = 0.42 + 0.17 * pow(absf(t * 2.0 - 1.0), 1.5)
				b.ball(Vector3(x, y, -0.16), Vector3(0.05, 0.05, 0.03), GOLD)
			b.tube(Vector3(0, 0.36, -0.165), 0.065, 0.065, 0.02, GOLD, Vector3(PI / 2, 0, 0))
			b.ball(Vector3(0, 0.36, -0.18), Vector3(0.05, 0.05, 0.01), Color(0.8, 0.15, 0.15))
		_:
			push_warning("PropLibrary has no '%s'." % kind)
			b.box(Vector3(0, 0.5, 0), Vector3.ONE, Color.MAGENTA)
	return b


## A tube from one point to another.
static func _segment(b: MeshBuilder, from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	var direction: Vector3 = (to - from).normalized()
	# Basis.from_euler is YXZ: turning (0, 1, 0) by x, then y, points it along direction.
	var turn := Vector3(acos(clampf(direction.y, -1.0, 1.0)), atan2(direction.x, direction.z), 0)
	b.tube((from + to) / 2.0, radius, radius * 0.8, from.distance_to(to), color, turn)


## A tree for a granny to be stuck under. She lies at the origin with her head towards +Z
## (the "stuck" pose), the trunk stands behind her head and the roots arch over her.
static func _build_root_tree(b: MeshBuilder) -> void:
	var trunk := Vector3(0, 0, 2.4)
	var dirt := Color(0.3, 0.2, 0.11)
	b.tube(trunk + Vector3(0, 1.7, 0), 0.5, 0.34, 3.4, BARK)
	b.ball(trunk + Vector3(0, 0.2, 0), Vector3(1.6, 0.6, 1.6), BARK)
	for leaf: Vector3 in [
		Vector3(0, 4.3, 0), Vector3(1.0, 3.8, 0.3), Vector3(-1.0, 3.9, -0.2),
		Vector3(0.2, 3.7, -1.0), Vector3(-0.2, 3.8, 1.0),
	]:
		b.ball(trunk + leaf, Vector3(2.1, 1.8, 2.1), LEAVES)
	# Three roots from the trunk, over her body, into the ground past her feet.
	for x: float in [-0.45, 0.0, 0.45]:
		var start: Vector3 = trunk + Vector3(x * 0.6, 0.35, -0.35)
		var arch := Vector3(x, 0.75, 1.05)
		var end := Vector3(x * 1.4, 0.0, -0.35 + absf(x) * 0.9)
		_segment(b, start, arch, 0.12, BARK)
		_segment(b, arch, end, 0.1, BARK)
		b.ball(arch, Vector3(0.24, 0.24, 0.24), BARK)
		b.ball(end, Vector3(0.45, 0.16, 0.45), dirt)
	for side: float in [-1.0, 1.0]:
		_segment(b, trunk + Vector3(side * 0.3, 0.3, 0.1), trunk + Vector3(side * 1.6, 0.0, 0.5), 0.11, BARK)


## A big round costume head and padded body, worn over a person. PLACEHOLDER design.
static func _build_mascot_costume(b: MeshBuilder) -> void:
	b.ball(Vector3(0, 0.3, 0), Vector3(0.56, 0.78, 0.46), MASCOT_FUR)
	b.ball(Vector3(0, 0.3, -0.13), Vector3(0.4, 0.52, 0.22), MASCOT_BELLY)
	b.ball(Vector3(0, 0.88, 0), Vector3(0.72, 0.66, 0.66), MASCOT_FUR)
	b.ball(Vector3(0, 0.8, -0.24), Vector3(0.36, 0.26, 0.24), MASCOT_BELLY)
	for side: float in [-1.0, 1.0]:
		b.ball(Vector3(side * 0.27, 1.16, 0.02), Vector3(0.22, 0.22, 0.12), MASCOT_FUR)
		b.ball(Vector3(side * 0.27, 1.16, -0.03), Vector3(0.12, 0.12, 0.06), MASCOT_BELLY)
		b.ball(Vector3(side * 0.13, 0.96, -0.29), Vector3(0.17, 0.2, 0.08), Color.WHITE)
		b.ball(Vector3(side * 0.12, 0.95, -0.33), Vector3(0.08, 0.1, 0.03), Color.BLACK)
	b.ball(Vector3(0, 0.86, -0.36), Vector3(0.11, 0.08, 0.06), Color(0.3, 0.15, 0.08))
	# Smile: the middle piece sits a little lower.
	for i: int in 3:
		var y: float = 0.72 if i == 1 else 0.74
		b.box(Vector3(-0.07 + 0.07 * i, y, -0.355), Vector3(0.07, 0.025, 0.02), Color(0.6, 0.1, 0.1))


static func _puddle(b: MeshBuilder, radius: float, color: Color) -> void:
	b.tube(Vector3(0, 0.015, 0), radius, radius * 0.95, 0.03, color)
	for i: int in 5:
		var angle: float = i * TAU / 5.0 + 0.4
		var at := Vector3(cos(angle), 0, sin(angle)) * radius * 0.9
		var size: float = radius * (0.35 + 0.1 * (i % 3))
		b.tube(at + Vector3(0, 0.0125, 0), size, size, 0.025, color)
