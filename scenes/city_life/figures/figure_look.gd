class_name FigureLook
extends Resource
## What a figure is built from. Colours left transparent are picked per agent.

enum Body { PERSON, FOUR_LEGS, BIRD, VEHICLE, THING }

@export var body: Body = Body.PERSON
@export var scale: Vector3 = Vector3.ONE
@export var skin: Color = Color.TRANSPARENT
@export var top: Color = Color.TRANSPARENT
@export var bottom: Color = Color.TRANSPARENT
@export var hair: Color = Color.TRANSPARENT
## Wider shoulders and arms, for the bodybuilder.
@export var arm_thickness: float = 1.0
## Which PropLibrary mesh to use (THING only).
@export var thing: StringName
## Extras every figure with this look wears. See PropLibrary.
@export var extras: Array[StringName] = []
