class_name HeadlineSubmission
extends RefCounted
## One player's photo + headline pair.

var player_id: int
var player_name: String
var photo: Texture2D
var headline: String


func _init(p_id: int, p_name: String, p_photo: Texture2D, p_headline: String) -> void:
	player_id = p_id
	player_name = p_name
	photo = p_photo
	headline = p_headline
