class_name TownPlan
extends RefCounted
## Where everything in the town is: streets, blocks and the shape of the land.
## 1 unit = 1 m, +X east, +Z south. The sea is in the south, the hill in the north.
## Everything else (meshes, collision, people's paths) is built from these numbers.

# PLACEHOLDER layout values, to be set by the team.
const AVENUES: Array[float] = [-78.0, -26.0, 26.0, 78.0]
const STREETS: Array[float] = [-58.0, 0.0, 58.0]
const ROAD_HALF: float = 5.0
const SIDEWALK: float = 4.0
const CURB: float = 0.15
## People walk this far from the curb, clear of lamps and trees.
const WALK_LINE: float = 2.2
const CORNER_RADIUS: float = 2.0
## House fronts of the outer rows.
const EDGE_X: float = 87.0
const EDGE_NORTH: float = -67.0
## The promenade: paved from the southern sidewalk to the railing.
const EDGE_SOUTH: float = 67.0
const QUAY: float = 79.0
const WATER_Y: float = -1.3
## Small yards in the western and eastern rows: their z positions, width and depth.
const YARDS: Array[float] = [-30.0, 29.0]
const YARD_WIDTH: float = 14.0
const YARD_DEPTH: float = 11.0

const SQUARE := Rect2(-17.0, 9.0, 34.0, 40.0)
const PARK := Rect2(-69.0, -49.0, 34.0, 40.0)
const PARK_HILL := Vector2(-52.0, -31.0)
const FOUNTAIN := Vector2(0.0, 29.0)

const RISE: float = 8.5
const WAVES: float = 1.4
const HILL_HEIGHT: float = 3.0
const HILL_RADIUS: float = 16.0


## Ground height, without curbs. Cars, people and houses all follow this.
static func height(x: float, z: float) -> float:
	var inland: float = smoothstep(0.0, 1.0, (60.0 - z) / 122.0)
	var y: float = RISE * inland
	y += WAVES * sin(x * 0.033 + 0.9) * smoothstep(0.0, 1.0, (64.0 - z) / 60.0)
	var to_hill: float = Vector2(x, z).distance_squared_to(PARK_HILL) / (HILL_RADIUS * HILL_RADIUS)
	if to_hill < 1.0:
		y += HILL_HEIGHT * (1.0 - to_hill) * (1.0 - to_hill)
	return y


## The land beyond the houses, which rises to a ridge in the north.
static func far_height(x: float, z: float) -> float:
	var y: float = height(clampf(x, -110.0, 110.0), maxf(z, -80.0))
	var north: float = maxf(-82.0 - z, 0.0)
	var side: float = maxf(absf(x) - 102.0, 0.0)
	var bumps: float = sin(x * 0.041 + 1.0) * cos(z * 0.035) * 5.0
	y += (26.0 + bumps) * smoothstep(0.0, 90.0, north)
	y += (13.0 + bumps) * smoothstep(0.0, 80.0, side) * smoothstep(70.0, -30.0, z)
	# Down to the sea in the south.
	return lerpf(y, WATER_Y - 2.0, smoothstep(62.0, 92.0, z) if absf(x) > 100.0 else 0.0)


static func ground(x: float, z: float, offset: float = 0.0) -> Vector3:
	return Vector3(x, height(x, z) + offset, z)


## The tilt of the land, for things that stand or drive on it.
static func normal(x: float, z: float) -> Vector3:
	const D: float = 0.5
	return Vector3(
		height(x - D, z) - height(x + D, z), 2.0 * D, height(x, z - D) - height(x, z + D)
	).normalized()


## The six blocks between the streets, from curb to curb.
static func blocks() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for row: int in STREETS.size() - 1:
		for column: int in AVENUES.size() - 1:
			var corner := Vector2(AVENUES[column], STREETS[row]) + Vector2.ONE * ROAD_HALF
			var end := Vector2(AVENUES[column + 1], STREETS[row + 1]) - Vector2.ONE * ROAD_HALF
			found.append(Rect2(corner, end - corner))
	return found
