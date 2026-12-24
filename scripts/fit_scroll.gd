class_name FitScroll
extends DragScroll
## As tall as what it holds, up to the room the screen has left; past that, it scrolls. For a card whose words
## vary in number (the end of a match), so that it can never run off the screen.

var beside := 0.0 # what the rest of its card takes up and down, with the card's own edges


func _ready() -> void:
	super()
	get_viewport().size_changed.connect(_measure)
	for c in get_children():
		if c is Control:
			(c as Control).minimum_size_changed.connect(_measure)
			(c as Control).resized.connect(_measure) # (words wrap once they know their width)
	_measure()


func _measure() -> void:
	var tall := 0.0
	for c in get_children():
		if c is Control:
			tall = maxf(tall, (c as Control).get_combined_minimum_size().y)
	custom_minimum_size.y = minf(tall, maxf(120.0, get_viewport_rect().size.y - beside))
