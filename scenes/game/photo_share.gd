class_name PhotoShare
extends Node
## Sends a photo to all other players in small pieces.

signal photo_received(player_id: int, round_id: int, photo: Texture2D)

const CHUNK_BYTES: int = 8000
const MAX_CHUNKS: int = 24
const CHUNK_PAUSE: float = 0.1
const JPEG_QUALITY: float = 0.8
const MAX_PIXELS: int = 1024

## Sender -> Incoming.
var _incoming: Dictionary[int, Incoming] = {}


func _ready() -> void:
	Fusion.register_broadcast_receiver(self)


func _exit_tree() -> void:
	Fusion.unregister_broadcast_receiver(self)


func send(round_id: int, photo: Image) -> void:
	var bytes: PackedByteArray = photo.save_jpg_to_buffer(JPEG_QUALITY)
	var count: int = ceili(float(bytes.size()) / CHUNK_BYTES)
	if count > MAX_CHUNKS:
		push_warning("Photo is too large to send (%d bytes)." % bytes.size())
		return
	for i: int in count:
		if not Fusion.is_in_room():
			return
		var chunk: PackedByteArray = bytes.slice(i * CHUNK_BYTES, (i + 1) * CHUNK_BYTES)
		Fusion.rpc(_receive_chunk, round_id, i, count, chunk)
		await get_tree().create_timer(CHUNK_PAUSE).timeout


func clear() -> void:
	_incoming.clear()


@rpc("any_peer", "call_remote")
func _receive_chunk(round_id: int, index: int, count: int, chunk: PackedByteArray) -> void:
	if count < 1 or count > MAX_CHUNKS or index < 0 or index >= count:
		return
	if chunk.size() > CHUNK_BYTES:
		return
	var sender: int = Fusion.get_rpc_sender()
	var incoming: Incoming = _incoming.get(sender)
	if incoming == null or incoming.round_id != round_id or incoming.chunks.size() != count:
		incoming = Incoming.new(round_id, count)
		_incoming[sender] = incoming
	incoming.chunks[index] = chunk
	if not incoming.is_complete():
		return
	_incoming.erase(sender)
	var image := Image.new()
	if image.load_jpg_from_buffer(incoming.join()) != OK:
		push_warning("Couldn't read the photo of player %d." % sender)
		return
	if image.get_width() > MAX_PIXELS or image.get_height() > MAX_PIXELS:
		return
	photo_received.emit(sender, round_id, ImageTexture.create_from_image(image))


class Incoming:
	var round_id: int
	var chunks: Array[PackedByteArray] = []

	func _init(id: int, count: int) -> void:
		round_id = id
		chunks.resize(count)

	func is_complete() -> bool:
		return chunks.all(func(chunk: PackedByteArray) -> bool: return not chunk.is_empty())

	func join() -> PackedByteArray:
		var bytes: PackedByteArray = []
		for chunk: PackedByteArray in chunks:
			bytes.append_array(chunk)
		return bytes
