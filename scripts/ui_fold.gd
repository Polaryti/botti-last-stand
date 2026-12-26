class_name UiFold
extends PanelContainer
## A row that opens: what is always seen in `head`, and under it, once the row is tapped, the rest (`body`). It keeps
## a page short: a thing's name is for everyone, what it does is for whoever asks.

var head := HBoxContainer.new()
var body: Control
var open := false:
	set(v):
		open = v
		body.visible = v
		_turn.queue_redraw()
var _turn := Control.new()


func _init(rest: Control, plain := false) -> void:
	body = rest
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_stylebox_override("panel", UiTheme.flat(Color(UiTheme.NIGHT, 0.55) if plain else Color(UiTheme.DUSK, 0.85), Color.TRANSPARENT, UiTheme.RADIUS, 6.0 if plain else 8.0))
	var tap := Button.new()
	tap.name = "Open"
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus"]:
		tap.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(tap)
	tap.pressed.connect(func() -> void:
		Sfx.play("ui_click", -5.0)
		open = not open)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	head.name = "Head"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 10)
	column.add_child(head)
	_turn.name = "Turn"
	_turn.custom_minimum_size = Vector2(20, 20)
	_turn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_turn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn.draw.connect(_draw_turn)
	head.add_child(_turn)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.visible = false
	column.add_child(body)


## A small arrow: to the right while shut, down while open.
func _draw_turn() -> void:
	var c := _turn.size * 0.5
	var p := PackedVector2Array([c + Vector2(-6, -3), c + Vector2(0, 4), c + Vector2(6, -3)]) if open else PackedVector2Array([c + Vector2(-3, -6), c + Vector2(4, 0), c + Vector2(-3, 6)])
	_turn.draw_polyline(p, UiTheme.EMBER, 3.0, true)
