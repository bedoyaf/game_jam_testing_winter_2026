extends Control
## Corner brackets and a focus ring, drawn while looking through the phone. PLACEHOLDER look.

const ARM: float = 44.0
const INSET := Vector2(92.0, 40.0)
const THICK: float = 4.0


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var color := Color(UiTheme.PAPER, 0.9)
	var low: Vector2 = INSET
	var high: Vector2 = size - INSET
	for corner: Vector2 in [low, Vector2(high.x, low.y), high, Vector2(low.x, high.y)]:
		var to_x: float = ARM if corner.x == low.x else -ARM
		var to_y: float = ARM if corner.y == low.y else -ARM
		draw_polyline(
			[corner + Vector2(to_x, 0), corner, corner + Vector2(0, to_y)] as PackedVector2Array,
			color, THICK, true
		)
	draw_arc(size * 0.5, 22.0, 0, TAU, 40, Color(color, 0.7), 2.0, true)
	draw_circle(size * 0.5, 2.5, color)
