class_name PlacePicture
extends TextureRect
## The picture of a place (assets/places, painted from the map itself by tools/place_pictures.py), cut to whatever room
## it is given: on the loading screen, behind the game room, and on every card a map is chosen by.

const FOLDER := "res://assets/places/%s.webp"


static func of(place: String) -> Texture2D:
	var path := FOLDER % place
	return load(path) if ResourceLoader.exists(path) else null


func _init(place: String, room := Vector2.ZERO) -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	custom_minimum_size = room
	size_flags_vertical = Control.SIZE_SHRINK_CENTER if room != Vector2.ZERO else Control.SIZE_FILL
	show_place(place)


func show_place(place: String) -> void:
	texture = of(place)
