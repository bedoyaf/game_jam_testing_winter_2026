extends Node2D
## Network test player: a square that only its owning client can move.
## The FusionSharedReplicator child (root replication = Auto) syncs position to everyone else.

# PLACEHOLDER: test-only colours, not art direction.
const LOCAL_COLOR: Color = Color(0.2, 0.8, 0.3)
const REMOTE_COLOR: Color = Color(0.85, 0.3, 0.3)

# PLACEHOLDER: speed TBD by team.
@export var speed: float = 300.0

@onready var _sync: FusionSharedReplicator = $FusionSharedReplicator
@onready var _body: ColorRect = $Body


func _ready() -> void:
	_sync.authority_changed.connect(_on_authority_changed)
	_on_authority_changed(_sync.has_authority())


func _process(delta: float) -> void:
	# Shared-Authority: only the owner writes this object's state.
	if not _sync.has_authority():
		return
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	position += direction * speed * delta
	position = position.clamp(Vector2.ZERO, get_viewport_rect().size)


func _on_authority_changed(has_authority: bool) -> void:
	_body.color = LOCAL_COLOR if has_authority else REMOTE_COLOR
