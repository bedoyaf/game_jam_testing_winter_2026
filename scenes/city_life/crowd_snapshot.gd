class_name CrowdSnapshot
extends RefCounted
## Packs the visible state of all agents into about 13 bytes each, and back.

const POSITION_SCALE: float = 200.0  # 0.5 cm steps, reaches 163 m
const HEIGHT_SCALE: float = 100.0
const MAX_EXTRAS: int = 15
const TINT_FLAG: int = 128
const BYTES_PER_AGENT: int = 12


static func encode(agents: Array[CityAgent], definitions: Array[AgentDefinition]) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u16(agents.size())
	for agent: CityAgent in agents:
		buffer.put_u16(agent.agent_id)
		buffer.put_u8(definitions.find(agent.definition))
		buffer.put_16(roundi(agent.position.x * POSITION_SCALE))
		buffer.put_16(roundi(agent.position.y * HEIGHT_SCALE))
		buffer.put_16(roundi(agent.position.z * POSITION_SCALE))
		buffer.put_u8(roundi(fposmod(agent.rotation.y, TAU) / TAU * 256.0) % 256)
		buffer.put_u8(maxi(Figure.POSES.find(agent.action_name), 0))
		var extra_count: int = mini(agent.extras.size(), MAX_EXTRAS)
		var tinted: bool = agent.tint != Color.WHITE
		buffer.put_u8(extra_count + (TINT_FLAG if tinted else 0))
		for i: int in extra_count:
			buffer.put_u8(maxi(PropLibrary.KINDS.find(agent.extras[i]), 0))
		if tinted:
			buffer.put_u8(agent.tint.r8)
			buffer.put_u8(agent.tint.g8)
			buffer.put_u8(agent.tint.b8)
	return buffer.data_array


static func decode(
	bytes: PackedByteArray, definitions: Array[AgentDefinition]
) -> Array[Entry]:
	var entries: Array[Entry] = []
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = bytes
	var count: int = buffer.get_u16()
	for i: int in count:
		if buffer.get_available_bytes() < BYTES_PER_AGENT:
			break
		var entry := Entry.new()
		entry.id = buffer.get_u16()
		entry.definition = definitions[mini(buffer.get_u8(), definitions.size() - 1)]
		entry.position.x = buffer.get_16() / POSITION_SCALE
		entry.position.y = buffer.get_16() / HEIGHT_SCALE
		entry.position.z = buffer.get_16() / POSITION_SCALE
		entry.yaw = buffer.get_u8() / 256.0 * TAU
		entry.pose = Figure.POSES[mini(buffer.get_u8(), Figure.POSES.size() - 1)]
		var flags: int = buffer.get_u8()
		for extra: int in flags & MAX_EXTRAS:
			entry.extras.append(PropLibrary.KINDS[mini(buffer.get_u8(), PropLibrary.KINDS.size() - 1)])
		if flags & TINT_FLAG:
			entry.tint = Color8(buffer.get_u8(), buffer.get_u8(), buffer.get_u8())
		entries.append(entry)
	return entries


class Entry:
	var id: int
	var definition: AgentDefinition
	var position: Vector3
	var yaw: float
	var pose: StringName
	var extras: Array[StringName] = []
	var tint: Color = Color.WHITE
