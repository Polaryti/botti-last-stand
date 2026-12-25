class_name UiTheme
## The look of the game: moonlit slate panels, bone-coloured text, and one warm accent, the colour
## of firelight. Everything is flat colour, so it stays sharp on any screen.

const NIGHT := Color("121824") # panels
const DUSK := Color("1c2433") # things that sit on a panel
const STEEL := Color("39455a") # lines
const BONE := Color("efe8d8") # text
const ASH := Color("a9b0bd") # quieter text
const EMBER := Color("efa93f") # what matters most on a screen
const COAL := Color("1b1408") # text on ember
const BLOOD := Color("c8432f") # danger
const MIST := Color("6fb6d6") # mana and mist
const MOSS := Color("7fc08a") # safe
const TWILIGHT := Color("a880ff") # the lands beyond the Mists
const TIDE := Color("5fdcbc") # the drowned kingdom of Vael

# The type scale. Every piece of text on a menu screen uses one of these sizes, nothing in between.
const FS_TITLE := 40 # the name of a screen (title font), and the ways to play on the title screen
const FS_HEAD := 30 # the name of a thing on a page: a class, a place, a card's title
const FS_LEAD := 26 # a line that matters: the result of a night, a heading inside a page
const FS_BODY := 23 # what is read: descriptions, labels over controls
const FS_SMALL := 20 # notes, numbers beside things, tabs in a long row
const FS_TINY := 17 # the least of it: version, fine print

# Buttons come in three heights, each with its own size of words.
const BTN_SHORT := 52 # tabs and choices in a row
const BTN := 60 # an ordinary button
const BTN_TALL := 72 # the one big thing to do on a screen or card
const FS_BTN_SHORT := 21
const FS_BTN := 24
const FS_BTN_TALL := 26

# Space between things, and round the edge of a screen.
const GAP := 12
const GAP_SMALL := 8
const EDGE_X := 44
const EDGE_Y := 18
const RADIUS := 8 # buttons, chips, rows
const RADIUS_CARD := 12 # cards and pages

static var _title: Font
static var _bold: Font


static func title_font() -> Font:
	if _title == null:
		_title = load("res://assets/fonts/Cinzel-Bold.ttf")
	return _title


static func bold_font() -> Font:
	if _bold == null:
		_bold = load("res://assets/fonts/FiraSans-Bold.ttf")
	return _bold


static func flat(bg: Color, border := Color.TRANSPARENT, radius := 8, pad := 14.0, width := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width if border.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing_size = 0.8
	return s


static func make() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/FiraSans-Medium.ttf")
	t.default_font_size = 26
	t.set_font("font", "Button", bold_font())
	t.set_stylebox("normal", "Button", flat(Color(DUSK, 0.94), STEEL))
	t.set_stylebox("hover", "Button", flat(Color(DUSK, 0.94), STEEL))
	t.set_stylebox("pressed", "Button", flat(Color(EMBER, 0.24), EMBER))
	t.set_stylebox("disabled", "Button", flat(Color(DUSK, 0.5), Color(STEEL, 0.5)))
	# Only seen when moving between buttons with keys or a pad; a finger never leaves it behind.
	var focus := flat(Color.TRANSPARENT, Color(EMBER, 0.85), RADIUS + 2, 0.0, 2)
	focus.draw_center = false
	focus.set_expand_margin_all(3.0)
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", BONE)
	t.set_color("font_hover_color", "Button", BONE)
	t.set_color("font_pressed_color", "Button", BONE)
	t.set_color("font_focus_color", "Button", BONE)
	t.set_color("font_hover_pressed_color", "Button", BONE)
	t.set_color("font_disabled_color", "Button", Color(ASH, 0.55))
	t.set_color("font_color", "Label", BONE)
	t.set_font_size("font_size", "Button", FS_BTN)
	t.set_font_size("font_size", "LineEdit", FS_BTN)
	t.set_font_size("font_size", "Label", FS_BODY)
	var panel := flat(Color(NIGHT, 0.96), STEEL, RADIUS_CARD, 26.0)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 24
	t.set_stylebox("panel", "PanelContainer", panel)
	# A slider is a line and a knob. The whole height of the control still takes a thumb.
	var track := flat(STEEL, Color.TRANSPARENT, 4, 0.0)
	track.content_margin_top = 3.0
	track.content_margin_bottom = 3.0
	t.set_stylebox("slider", "HSlider", track)
	var filled := flat(EMBER, Color.TRANSPARENT, 4, 0.0)
	filled.content_margin_top = 3.0
	filled.content_margin_bottom = 3.0
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	var knob: Texture2D = load("res://assets/ui/knob.png")
	t.set_icon("grabber", "HSlider", knob)
	t.set_icon("grabber_highlight", "HSlider", knob)
	t.set_stylebox("normal", "LineEdit", flat(DUSK, STEEL))
	t.set_stylebox("focus", "LineEdit", flat(DUSK, EMBER))
	t.set_stylebox("read_only", "LineEdit", flat(DUSK, STEEL))
	t.set_color("font_color", "LineEdit", BONE)
	t.set_color("font_placeholder_color", "LineEdit", Color(ASH, 0.8))
	t.set_color("caret_color", "LineEdit", EMBER)
	# Scrolling is done with a finger, so the bar only has to say where you are.
	for bar: String in ["VScrollBar", "HScrollBar"]:
		var grab := flat(Color(ASH, 0.45), Color.TRANSPARENT, 4, 3.0)
		t.set_stylebox("grabber", bar, grab)
		t.set_stylebox("grabber_highlight", bar, grab)
		t.set_stylebox("grabber_pressed", bar, grab)
		t.set_stylebox("scroll", bar, flat(Color(0, 0, 0, 0), Color.TRANSPARENT, 4, 3.0))
		t.set_stylebox("scroll_focus", bar, flat(Color(0, 0, 0, 0), Color.TRANSPARENT, 4, 3.0))
	return t


## The one thing on a screen you are most likely to want.
static func primary(b: Button) -> void:
	b.add_theme_stylebox_override("normal", flat(EMBER, Color.TRANSPARENT))
	b.add_theme_stylebox_override("hover", flat(EMBER, Color.TRANSPARENT))
	b.add_theme_stylebox_override("pressed", flat(EMBER.darkened(0.2), Color.TRANSPARENT))
	b.add_theme_stylebox_override("disabled", flat(Color(EMBER, 0.3), Color.TRANSPARENT))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, COAL)
	b.add_theme_color_override("font_disabled_color", Color(BONE, 0.8))


## An option that is on, in a row of options (tabs, choices, the chosen row of a list).
static func selected(b: Button) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, flat(Color(EMBER, 0.22), EMBER))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, EMBER.lightened(0.35))


## One of the three button heights, with the size of words that goes with it: whatever height a
## screen asks for is taken to the nearest of them.
static func size_button(b: Button, height: float) -> void:
	var h := BTN_SHORT if height < 56.0 else (BTN if height <= 66.0 else BTN_TALL)
	b.custom_minimum_size.y = h
	b.add_theme_font_size_override("font_size", FS_BTN_SHORT if h == BTN_SHORT else (FS_BTN if h == BTN else FS_BTN_TALL))


## Every button gives a little under the finger and springs back, so a tap is felt before anything
## happens. Buttons drawn by hand (the HUD's) do the same in their own drawing.
static func give(b: BaseButton) -> void:
	if b.has_meta("gives"):
		return
	b.set_meta("gives", true)
	b.button_down.connect(func() -> void:
		if b.disabled:
			return
		b.pivot_offset = b.size * 0.5
		var t := b.create_tween()
		t.tween_property(b, "scale", Vector2.ONE * 0.96, 0.05).set_trans(Tween.TRANS_QUAD))
	b.button_up.connect(func() -> void:
		var t := b.create_tween()
		t.tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## Back to how the theme draws it.
static func plain(b: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.remove_theme_stylebox_override(state)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.remove_theme_color_override(state)

## Words that must stay on one line in the room they have: they are written smaller, down to `least`, before a letter of
## them is lost (Godot 4.8's own fitting: DEC-053). The room they take does not change.
static func keep_whole(l: Label, most: int, least := FS_TINY) -> void:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS # what is longer still, a player's own name
	l.maximum_font_size = most
	l.minimum_font_size = mini(least, most)
	l.resize_font_to_fit = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.y = maxf(l.custom_minimum_size.y, l.get_theme_font("font").get_height(most))


static func fit_safe_area(margin: MarginContainer, horizontal := 24, vertical := 16) -> void:
	if not margin.is_inside_tree():
		margin.tree_entered.connect(func() -> void: fit_safe_area(margin, horizontal, vertical), CONNECT_ONE_SHOT)
		return
	var apply := func() -> void:
		if not is_instance_valid(margin) or not margin.is_inside_tree(): return
		var pads := [horizontal, horizontal, vertical, vertical]
		if OS.has_feature("android") or OS.has_feature("ios"):
			var window := DisplayServer.window_get_size()
			var safe := DisplayServer.get_display_safe_area()
			var viewport := margin.get_viewport_rect().size
			if window.x > 0 and window.y > 0 and safe.has_area():
				pads = safe_insets(window, safe, viewport, horizontal, vertical)
				# A 180-degree rotation can move the notch without resizing the viewport.
				pads[0] = maxi(pads[0], pads[1])
				pads[1] = pads[0]
				pads[2] = maxi(pads[2], pads[3])
				pads[3] = pads[2]
		for i in 4: margin.add_theme_constant_override("margin_" + ["left", "right", "top", "bottom"][i], pads[i])
	var viewport := margin.get_viewport()
	viewport.size_changed.connect(apply)
	margin.tree_exiting.connect(func() -> void:
		if viewport.size_changed.is_connected(apply): viewport.size_changed.disconnect(apply), CONNECT_ONE_SHOT)
	apply.call()

static func safe_insets(window: Vector2i, safe: Rect2i, viewport: Vector2, horizontal: int, vertical: int) -> Array:
	var scale := viewport / Vector2(window)
	return [maxi(horizontal, ceili(safe.position.x * scale.x) + 20), maxi(horizontal, ceili((window.x - safe.end.x) * scale.x) + 20), maxi(vertical, ceili(safe.position.y * scale.y) + 16), maxi(vertical, ceili((window.y - safe.end.y) * scale.y) + 16)]
