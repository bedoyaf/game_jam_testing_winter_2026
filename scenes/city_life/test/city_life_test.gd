extends Node3D
## Runs CityLife in the real city. A button starts an incident and moves the camera to it.

const CAMERA_OFFSET: Vector3 = Vector3(0, 5.5, 9.0)

@onready var _life: CityLife = $CityLife
@onready var _camera: Camera3D = $Camera
@onready var _status: Label = %Status
@onready var _buttons: VBoxContainer = %Buttons


func _ready() -> void:
	_add_button("Restart", _restart)
	for definition: IncidentDefinition in _life.catalog.incidents:
		_add_button(String(definition.id), start_and_watch.bind(definition))
	_restart()


func _process(_delta: float) -> void:
	var lines: PackedStringArray = []
	lines.append("FPS %d   agents %d" % [Engine.get_frames_per_second(), _life.agents.size()])
	var names: PackedStringArray = []
	for incident: Incident in _life.director.active:
		names.append(String(incident.definition.id))
	lines.append("active: " + ", ".join(names))
	_status.text = "\n".join(lines)


func start_and_watch(definition: IncidentDefinition) -> void:
	if not _life.director.start_incident(definition):
		_status.text = "%s found no place or cast, press again" % definition.id
		return
	var incident: Incident = _life.director.active.back()
	# Look from the side the incident faces, which is open street.
	var offset: Vector3 = incident.facing * CAMERA_OFFSET.z + Vector3.UP * CAMERA_OFFSET.y
	var at: Vector3 = _life.layout.on_land(incident.location)
	_camera.position = at + offset
	_camera.look_at(at + Vector3.UP)


func _restart() -> void:
	_life.start(TownLayout.build(), randi())
	_camera.position = Vector3(30, 16, 74)
	_camera.look_at(Vector3(0, 4, 30))


func _add_button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(action)
	_buttons.add_child(button)
