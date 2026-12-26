class_name RoomScreen
extends Control
## The game room (Mario, 26 Dec: "they can't just be plain text; the image, theme or something similar needs to
## change so you know which map you're choosing"). The place about to be played fills the screen behind everything, and
## everyone in the room stands before it in the class they have picked. Three pages on that same background:
##   room     who is here, where you are going, and Start
##   where    the kinds of game down the side, and the places each can be played on, by their pictures
##   classes  every class, and the one you are looking at on a stage
## Net holds the truth and says when it changes; this only draws it and asks.

const MODE_ICONS := ["mode_night", "mode_ffa", "mode_teams", "mode_fort", "mode_conquest", "puppeteer"]
const MODE_LINES := ["Survive until dawn, all together.", "Three lives each, and a deadly fog closes in. The last one standing wins.", "Gold against Blue, with the dead all round. The side with the higher score at dawn wins.", "Hold the gates, and what is behind them, until dawn.", "Land on enemy ground and take it, region by region.", "One of you, at random, against all the rest."]
const STARTS := ["Start the night", "Start the fight", "Start the fight", "Start the siege", "Set sail", "Raise the curtain"]
const LEVELS := ["Easy", "Normal", "Hard"]

var main: Main
var view := "room"
var _back := PlacePicture.new("")
var _over := PlacePicture.new("") # the next picture, fading in over the last
var _air := PlaceAir.new()
var _shown := ""
var _tint := ColorRect.new()
var _page := Control.new()
var _crew: RoomCrew
var _figure: RoomCrew
var _turn_left := 0.0
var _turn := 0


func _init(m: Main) -> void:
	main = m
	name = "Room"


func _ready() -> void:
	for p: PlacePicture in [_back, _over]:
		add_child(p)
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.modulate.a = 0.0
	add_child(_air)
	_air.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tint)
	_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for up: bool in [true, false]: # darker at the top and the foot, where the words are
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.34, 1.0] if up else [0.0, 0.5, 1.0])
		fade.colors = PackedColorArray([Color(0.02, 0.025, 0.05, 0.86), Color(0.02, 0.025, 0.05, 0.1), Color(0, 0, 0, 0)] if up else [Color(0, 0, 0, 0), Color(0.02, 0.025, 0.05, 0.2), Color(0.02, 0.025, 0.05, 0.94)])
		var t := GradientTexture2D.new()
		t.gradient = fade
		t.fill_from = Vector2(0, 0)
		t.fill_to = Vector2(0, 1)
		var r := TextureRect.new()
		r.texture = t
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	_page.name = "RoomPage"
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Net.lobby_changed.connect(refresh)
	refresh()


## The figures are kept out of the tree while another page shows (refresh): nobody else would let them go.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for kept: Variant in [_crew, _figure]:
			if is_instance_valid(kept) and (kept as Node).get_parent() == null:
				(kept as Node).free()


func _exit_tree() -> void:
	if Net.lobby_changed.is_connected(refresh):
		Net.lobby_changed.disconnect(refresh)


func _process(delta: float) -> void:
	# A random place: one after another goes by behind.
	if Net.listed_map() == "random":
		_turn_left -= delta
		if _turn_left <= 0.0:
			_turn_left = 3.2
			_turn += 1
			var all := Net.playable_maps()
			_show_place(str(all[_turn % all.size()]))


func _show_place(place: String) -> void:
	if place == _shown:
		return
	var first := _shown == ""
	_shown = place
	_air.place = place
	if first:
		_back.show_place(place)
	else:
		_over.show_place(place)
		_over.modulate.a = 0.0
		var t := _over.create_tween()
		t.tween_property(_over, "modulate:a", 1.0, 0.45)
		t.tween_callback(func() -> void:
			_back.show_place(place)
			_over.modulate.a = 0.0)
	if _crew and is_instance_valid(_crew):
		_crew.light(Places.ALL[place]["color"])


func go(to: String) -> void:
	view = to
	refresh()


func back() -> void:
	if view != "room":
		go("room")
	else:
		main._leave_lobby()


# --- Building a page ------------------------------------------------------------------------------------------------

## Everything again, whenever the room changes. (This can run from inside one of its own buttons' press.)
func refresh() -> void:
	if not is_inside_tree() or not Net.active():
		return
	if Net.listed_map() != "random":
		_show_place(Net.listed_map())
	if view == "where" and not Net.is_host():
		view = "room"
	var kept := 0.0
	var old := _page.find_child("Places", true, false) as DragScroll
	if old:
		kept = old.scroll_vertical
	if _crew and is_instance_valid(_crew) and _crew.get_parent():
		_crew.get_parent().remove_child(_crew) # (kept: the figures in it are slow to make)
	if _figure and is_instance_valid(_figure) and _figure.get_parent():
		_figure.get_parent().remove_child(_figure)
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	var calm := view != "room"
	_tint.color = Color(0.03, 0.04, 0.07, 0.62 if calm else 0.0)
	var margin := MarginContainer.new()
	UiTheme.fit_safe_area(margin, UiTheme.EDGE_X, UiTheme.EDGE_Y)
	_page.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", UiTheme.GAP)
	margin.add_child(box)
	if Net.is_client() and not Net.roster.has(Net.my_id()):
		_bar(box, "Game room", "Leave")
		box.add_child(main._body("Connecting...", UiTheme.FS_HEAD))
		return
	match view:
		"where": _build_where(box, kept)
		"classes": _build_classes(box)
		_: _build_room(box)


func _bar(box: VBoxContainer, title: String, back_text: String) -> HBoxContainer:
	var top := HBoxContainer.new()
	top.name = "TopBar"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 16)
	box.add_child(top)
	var b := main._button(back_text, back, Vector2(116, UiTheme.BTN))
	b.name = "BackButton"
	top.add_child(b)
	var head := main._label(title, UiTheme.FS_TITLE, UiTheme.BONE)
	head.name = "ScreenTitle"
	head.add_theme_font_override("font", UiTheme.title_font())
	_edge(head)
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.keep_whole(head, UiTheme.FS_TITLE)
	top.add_child(head)
	return top


## An outline, for words that stand on a picture.
func _edge(l: Label, thick := 6) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.03, 0.75))
	l.add_theme_constant_override("outline_size", thick)
	return l


func _gap(across := true) -> Control:
	var c := main._expand(not across)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# --- The room -------------------------------------------------------------------------------------------------------

func _build_room(box: VBoxContainer) -> void:
	var top := _bar(box, "Game room", "Leave")
	_how_to_find(top)
	# Where, in the words of a poster.
	var random := Net.listed_map() == "random"
	var place: Dictionary = {} if random else Places.ALL[Net.listed_map()]
	var poster := HBoxContainer.new()
	poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poster.add_theme_constant_override("separation", 18)
	box.add_child(poster)
	var medal := IconView.new(MODE_ICONS[Net.rules], UiTheme.EMBER, 84.0)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	poster.add_child(medal)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -4)
	poster.add_child(words)
	var kind := main._label(Net.RULE_NAMES[Net.rules] if Net.is_host() else "%s · %s" % [Net.RULE_NAMES[Net.rules], LEVELS[Net.difficulty]], UiTheme.FS_LEAD, UiTheme.EMBER)
	kind.name = "Mode"
	kind.add_theme_font_override("font", UiTheme.bold_font())
	words.add_child(_edge(kind))
	var title := main._label("A random place" if random else str(place["name"]), 52, UiTheme.BONE)
	title.name = "Place"
	title.add_theme_font_override("font", UiTheme.title_font())
	UiTheme.keep_whole(title, 52, 30)
	words.add_child(_edge(title, 8))
	var goal := main._label(MODE_LINES[Net.rules] if random or Net.rules in [Net.Rules.FFA, Net.Rules.TEAMS] else str(place["goal"]), UiTheme.FS_SMALL, UiTheme.BONE)
	goal.name = "Goal"
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_edge(goal))
	if Net.is_host():
		var change := main._button("Change game or map", func() -> void: go("where"), Vector2(270, UiTheme.BTN_TALL))
		change.name = "ChangeWhere"
		change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		poster.add_child(change)
	# Who is here.
	var hall := Control.new()
	hall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hall.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(hall)
	if _crew == null or not is_instance_valid(_crew):
		_crew = RoomCrew.new(Net.MAX_PLAYERS)
	hall.add_child(_crew)
	_crew.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_crew.offset_bottom = -54.0
	var ids: Array = Net.roster.keys()
	ids.sort()
	_crew.light(UiTheme.EMBER if random else place["color"])
	_crew.show_crew(ids.map(func(p: int) -> String: return str(Net.roster[p]["class"])))
	var plates := HBoxContainer.new()
	plates.name = "Plates"
	plates.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plates.add_theme_constant_override("separation", 0)
	hall.add_child(plates)
	plates.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in Net.MAX_PLAYERS:
		plates.add_child(_plate(int(ids[i]) if i < ids.size() else 0, i))
	_foot(box)


## What each stands on: their name and class. Under yours, the way to change it; where nobody stands, a bot to call.
func _plate(peer: int, place: int) -> Control:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 1.0
	column.alignment = BoxContainer.ALIGNMENT_END
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.custom_minimum_size.x = 100
	for side: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 8)
	column.add_child(pad)
	if peer == 0:
		if Net.is_host():
			var call_one := main._button("Add a bot", func() -> void: Net.set_bots(Net.bot_count() + 1), Vector2(0, UiTheme.BTN))
			call_one.name = "AddBot%d" % place
			pad.add_child(call_one)
		else:
			var words := main._soft("Free place", UiTheme.FS_SMALL)
			words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			words.custom_minimum_size.y = UiTheme.BTN
			words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			pad.add_child(_edge(words))
		return column
	var info: Dictionary = Net.roster[peer]
	var cls := str(info["class"])
	var me := peer == Net.my_id()
	var side_of := Net.team_colour(int(info["team"])) if Net.rules == Net.Rules.TEAMS else ClassDefs.color(cls).lightened(0.2)
	var card := PanelContainer.new()
	card.name = "Player_%d" % peer
	card.add_theme_stylebox_override("panel", UiTheme.flat(Color(UiTheme.NIGHT, 0.9), UiTheme.EMBER if me else Color(side_of, 0.7), UiTheme.RADIUS, 7.0, 3 if me else 2))
	pad.add_child(card)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 9)
	card.add_child(row)
	row.add_child(IconView.new(ClassDefs.icon(cls), ClassDefs.color(cls), 42.0))
	var names := VBoxContainer.new()
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", -3)
	row.add_child(names)
	var who := main._body(str(info["name"]), UiTheme.FS_SMALL)
	who.add_theme_font_override("font", UiTheme.bold_font())
	UiTheme.keep_whole(who, UiTheme.FS_SMALL)
	names.add_child(who)
	var as_class := main._soft(str(ClassDefs.ALL[cls]["name"]), UiTheme.FS_TINY)
	as_class.add_theme_color_override("font_color", ClassDefs.color(cls).lightened(0.4))
	UiTheme.keep_whole(as_class, UiTheme.FS_TINY, 12)
	names.add_child(as_class)
	if me:
		var change := main._button("Class", func() -> void: go("classes"), Vector2(84, UiTheme.BTN_SHORT))
		change.name = "ChangeClass"
		change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(change)
	elif Net.is_bot(peer) and Net.is_host():
		var away := main._button("Remove", func() -> void: Net.set_bots(Net.bot_count() - 1), Vector2(92, UiTheme.BTN_SHORT))
		away.name = "RemoveBot"
		away.add_theme_font_size_override("font_size", UiTheme.FS_TINY)
		away.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(away)
	return column


## How your friends get here: the room's code, or your address.
func _how_to_find(top: HBoxContainer) -> void:
	if not Net.is_host():
		return
	if Net.way == Net.Way.ONLINE:
		var code := main._label("Room code: %s" % Net.room_code, UiTheme.FS_LEAD if Net.room_problem == "" else UiTheme.FS_SMALL, UiTheme.BONE)
		code.name = "RoomCode"
		code.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(_edge(code))
		top.add_child(main._button("Copy", func() -> void: DisplayServer.clipboard_set(Net.room_code), Vector2(110, UiTheme.BTN_SHORT)))
		top.add_child(main._choice("Public", func() -> void: Net.set_listed(true), Vector2(110, UiTheme.BTN_SHORT), Net.room_listed))
		top.add_child(main._choice("Private", func() -> void: Net.set_listed(false), Vector2(110, UiTheme.BTN_SHORT), not Net.room_listed))
	else:
		var here := Net.local_addresses()
		var l := main._soft("Your address: %s" % (here[0] if not here.is_empty() else "no Wi-Fi?"), UiTheme.FS_SMALL)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(_edge(l))


func _foot(box: VBoxContainer) -> void:
	var foot := HBoxContainer.new()
	foot.name = "LobbyFoot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	box.add_child(foot)
	if Net.is_host():
		for d in 3:
			var level := d
			foot.add_child(main._choice(LEVELS[d], func() -> void: Net.set_difficulty(level), Vector2(104, UiTheme.BTN), Net.difficulty == d))
		foot.add_child(_space(10))
		var watch := main._choice("Spectators: on" if Net.allow_spectators else "Spectators: off", func() -> void: Net.set_allow_spectators(not Net.allow_spectators), Vector2(170, UiTheme.BTN), Net.allow_spectators)
		watch.name = "AllowSpectators"
		foot.add_child(watch)
	if Net.rules == Net.Rules.TEAMS:
		foot.add_child(main._button("Change team", Net.switch_team, Vector2(170, UiTheme.BTN)))
	if Net.room_problem != "" and Net.is_host() and Net.way == Net.Way.ONLINE:
		foot.add_child(_line("%s This longer code still works: copy it and send it to your friends." % Net.room_problem, UiTheme.ASH))
	elif not Net.can_start():
		foot.add_child(_line("Someone is missing: wait for a friend or add a bot." if Net.is_host() else "Someone is still missing.", UiTheme.EMBER.lightened(0.25)))
	elif not Net.is_host():
		foot.add_child(_line("The host starts when everyone is ready.", UiTheme.BONE))
	else:
		foot.add_child(_gap())
	if Net.is_host():
		var start := main._button(STARTS[Net.rules], Net.start_match, Vector2(300, UiTheme.BTN_TALL), true)
		start.name = "Start"
		start.disabled = not Net.can_start()
		foot.add_child(start)


func _space(wide: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = wide
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _line(text: String, col: Color) -> Label:
	var l := main._label(text, UiTheme.FS_SMALL, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return _edge(l)


# --- Which game, and where ------------------------------------------------------------------------------------------

func _build_where(box: VBoxContainer, kept: float) -> void:
	var top := _bar(box, "Choose a game and a map", "Back")
	var done := main._button("Done", func() -> void: go("room"), Vector2(190, UiTheme.BTN), true)
	done.name = "Done"
	top.add_child(done)
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	box.add_child(split)
	var kinds := VBoxContainer.new()
	kinds.name = "Games"
	kinds.custom_minimum_size.x = 316
	kinds.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	split.add_child(kinds)
	for r in Net.RULE_NAMES.size():
		kinds.add_child(_kind_row(r))
	var scroll := DragScroll.new()
	scroll.name = "Places"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(scroll)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", UiTheme.GAP)
	scroll.add_child(right)
	var says := main._label(MODE_LINES[Net.rules], UiTheme.FS_BODY, UiTheme.BONE)
	says.name = "ModeLine"
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_edge(says, 4))
	var grid := GridContainer.new()
	grid.name = "PlaceGrid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", UiTheme.GAP)
	grid.add_theme_constant_override("v_separation", UiTheme.GAP)
	right.add_child(grid)
	var on := Net.listed_map()
	var places := Net.playable_maps()
	grid.columns = mini(3, places.size() if Net.rules in [Net.Rules.CONQUEST, Net.Rules.PUPPETS] else 3)
	for id: String in places:
		grid.add_child(_place_card(id, on == id))
	if Net.rules not in [Net.Rules.CONQUEST, Net.Rules.PUPPETS]:
		grid.add_child(_place_card("random", on == "random"))
	if on != "random":
		var goal := main._label(str(Places.ALL[on]["goal"]), UiTheme.FS_SMALL, UiTheme.BONE)
		goal.name = "Goal"
		goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(_edge(goal, 4))
	if kept > 0.0:
		scroll.scroll_to(kept)
		scroll.scroll_to.call_deferred(kept)


func _kind_row(r: int) -> Button:
	var b := Button.new()
	b.name = "Game_%d" % r
	b.custom_minimum_size = Vector2(300, 78)
	b.focus_mode = Control.FOCUS_NONE
	if Net.rules == r:
		UiTheme.selected(b)
		for state: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiTheme.flat(Color(0.24, 0.17, 0.08, 0.94), UiTheme.EMBER, UiTheme.RADIUS, 10.0, 3))
	UiTheme.give(b)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 9)
	var medal := IconView.new(MODE_ICONS[r], UiTheme.EMBER if Net.rules == r else UiTheme.ASH, 58.0)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(medal)
	var l := main._body(Net.RULE_NAMES[r], UiTheme.FS_LEAD)
	l.add_theme_font_override("font", UiTheme.bold_font())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.keep_whole(l, UiTheme.FS_LEAD)
	row.add_child(l)
	b.pressed.connect(func() -> void:
		Sfx.play("ui_click", -4.0)
		Net.set_rules(r))
	return b


## A place, by its picture, with its name along the foot.
func _place_card(id: String, on: bool) -> Button:
	var few := Net.playable_maps().size() if Net.rules in [Net.Rules.CONQUEST, Net.Rules.PUPPETS] else 9
	var b := card(id, "Random" if id == "random" else str(Places.ALL[id]["name"]), on, 152.0 if few > 2 else 250.0 if few == 2 else 360.0)
	b.name = "RandomMap" if id == "random" else "Place_" + id
	b.pressed.connect(func() -> void:
		Sfx.play("ui_click", -4.0)
		if id == "random":
			Net.set_map_random()
		elif Net.rules == Net.Rules.FORT:
			Net.set_fort_map(id)
		elif Net.rules == Net.Rules.CONQUEST:
			Net.set_conquest_map(id)
		elif Net.rules != Net.Rules.PUPPETS:
			Net.set_night_map(id))
	return b


static func card(id: String, words: String, on: bool, tall: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(150, tall)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	var plain := UiTheme.flat(UiTheme.NIGHT, Color(UiTheme.STEEL, 0.9), 0, 0.0, 2)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, plain)
	UiTheme.give(b)
	if id == "random":
		# Three places, side by side.
		var strip := HBoxContainer.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_theme_constant_override("separation", 0)
		b.add_child(strip)
		strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
		var all := Net.playable_maps()
		for k in 3:
			var part := PlacePicture.new(str(all[(k * 2 + 1) % all.size()]))
			part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			strip.add_child(part)
	else:
		var picture := PlacePicture.new(id)
		b.add_child(picture)
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	var foot := ColorRect.new()
	foot.color = Color(0.02, 0.025, 0.05, 0.72)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(foot)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -38.0
	foot.offset_left = 2.0
	foot.offset_right = -2.0
	foot.offset_bottom = -2.0
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font", UiTheme.bold_font())
	l.add_theme_color_override("font_color", UiTheme.EMBER.lightened(0.35) if on else UiTheme.BONE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.keep_whole(l, UiTheme.FS_BODY, 14)
	b.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -37.0
	l.offset_left = 8.0
	l.offset_right = -8.0
	l.offset_bottom = -4.0
	if on:
		var ring := Panel.new()
		var line := UiTheme.flat(Color.TRANSPARENT, UiTheme.EMBER, 0, 0.0, 5)
		line.draw_center = false
		ring.add_theme_stylebox_override("panel", line)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ring)
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return b


# --- Your class -----------------------------------------------------------------------------------------------------

func _build_classes(box: VBoxContainer) -> void:
	var top := _bar(box, "Choose your class", "Back")
	var done := main._button("Done", func() -> void: go("room"), Vector2(190, UiTheme.BTN), true)
	done.name = "Done"
	top.add_child(done)
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	box.add_child(split)
	var scroll := DragScroll.new()
	scroll.name = "ClassScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.55
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = "LobbyClasses"
	grid.columns = 6 if get_viewport_rect().size.x > 1400.0 else 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiTheme.GAP_SMALL)
	grid.add_theme_constant_override("v_separation", UiTheme.GAP_SMALL)
	scroll.add_child(grid)
	var mine := str(Net.roster[Net.my_id()]["class"])
	for id: String in ClassDefs.available():
		var pick := id
		grid.add_child(main._class_tile(id, mine == id, Net.class_slot_available(id, Net.my_id()), func() -> void: Net.set_my_class(pick)))
	# The one you are, as large as it goes, and what it can do.
	var card_of := PanelContainer.new()
	card_of.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_of.add_theme_stylebox_override("panel", UiTheme.flat(Color(UiTheme.NIGHT, 0.82), Color(ClassDefs.color(mine), 0.65), UiTheme.RADIUS_CARD, 14.0))
	split.add_child(card_of)
	var page := VBoxContainer.new()
	page.name = "ClassPage"
	page.add_theme_constant_override("separation", 6)
	card_of.add_child(page)
	if _figure == null or not is_instance_valid(_figure):
		_figure = RoomCrew.new(1)
	page.add_child(_figure)
	_figure.custom_minimum_size.y = 210
	_figure.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_figure.light(ClassDefs.color(mine))
	_figure.show_crew([mine])
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	page.add_child(head)
	head.add_child(IconView.new(ClassDefs.icon(mine), ClassDefs.color(mine), 52.0))
	var title := main._body(ClassDefs.ALL[mine]["name"], UiTheme.FS_HEAD)
	title.add_theme_font_override("font", UiTheme.title_font())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.keep_whole(title, UiTheme.FS_HEAD)
	head.add_child(title)
	page.add_child(EffectText.label(ClassPresentation.description(mine), UiTheme.FS_SMALL))
	page.add_child(main._soft(ClassPresentation.stats_line(mine), UiTheme.FS_TINY))
	page.add_child(ClassPresentation.weapon_tags(mine))
	if mine == Magitech.ID:
		var bench := main._button("Workshop", func() -> void: main.show_workshop(func() -> void: main.show_lobby("classes")), Vector2(200, UiTheme.BTN_SHORT))
		bench.name = "OpenWorkshop"
		bench.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		page.add_child(bench)
