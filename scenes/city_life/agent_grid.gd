class_name AgentGrid
extends RefCounted
## Finds nearby agents without comparing every agent to every other one.

const CELL_SIZE: float = 6.0

var _cells: Dictionary[Vector2i, Array] = {}


func rebuild(agents: Array[CityAgent]) -> void:
	_cells.clear()
	for agent: CityAgent in agents:
		var cell: Vector2i = _cell_of(agent.position)
		if not _cells.has(cell):
			_cells[cell] = []
		_cells[cell].append(agent)


func remove(agent: CityAgent) -> void:
	for cell: Array in _cells.values():
		cell.erase(agent)


func query(position: Vector3, radius: float) -> Array[CityAgent]:
	var found: Array[CityAgent] = []
	var low: Vector2i = _cell_of(position - Vector3(radius, 0.0, radius))
	var high: Vector2i = _cell_of(position + Vector3(radius, 0.0, radius))
	var radius_squared: float = radius * radius
	for x: int in range(low.x, high.x + 1):
		for y: int in range(low.y, high.y + 1):
			for agent: CityAgent in _cells.get(Vector2i(x, y), []):
				if agent.position.distance_squared_to(position) <= radius_squared:
					found.append(agent)
	return found


func _cell_of(position: Vector3) -> Vector2i:
	return Vector2i(floori(position.x / CELL_SIZE), floori(position.z / CELL_SIZE))
