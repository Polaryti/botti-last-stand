class_name Main
extends Node
## Top-level flow: menu, game, pause, game over.

var world: World
var hud: Hud
var spectator: SpectatorView # Spectator Mode: the broadcast over a match this phone only watches
var ui_layer: CanvasLayer
var panel: Control
var _theme: Theme
var tree_panel: TreePanel
var _together_tab := 0
var _run_over := false
var _back := Callable() # what the phone's back button does on the current screen
var _warmed := false # see _warm_up
var _warm_models: Array[Resource] = []
var _store_return := Callable() # where the Store's Back goes
var _start_listed := true # online: a new game is public unless you choose private
var updates: Updates
var _update_box: HBoxContainer
var _checked_updates := false
var _pause_root: Control
var _net_go := false

const ARMORY_TABS := ["Paths", "Appearance"]
const ARMORY_MAPS := "maps" # the Armory's Map Upgrades row, beside the classes
var _armory_tab := 0
const TOGETHER_TABS := ["Same Wi-Fi", "Online"]
const ONLINE_TAB := 1
const SPECTATE_RED := Color(0.92, 0.24, 0.2) # a match to watch: its rows, the Play Together glow, the LIVE mark
const TIPS := [
	"Push the stick halfway to walk quietly.",
	"Zombies see you much less in tall wheat.",
	"Roofs stop crows and gargoyles.",
	"Some weapons on the ground bite back.",
	"A scarecrow only walks while you look away.",
	"Stop a Banshee before she calls the horde.",
	"Fire hurts a Wraith twice as much.",
	"Fallen Heroes grow stronger every minute, and drop their weapon.",
	"The night does not wait: open the tree somewhere safe.",
	"In The Village, the bell draws zombies to the church.",
	"Beasts track by scent. Hiding only delays them.",
	"A chime means a familiar has appeared close by. Look for its light.",
	"In the last two minutes, everything comes for you. Save your strength.",
	"Out of arrows or mana? You can still hit with what you hold.",
	"Cross the river on a bridge or at the ford. It pulls you downstream.",
	"The castle has one road up, and several holes in its walls.",
	"Corn hides you better than anything. It also hides them.",
	"Firelight warms you, and everything out there can see you in it.",
	"A crow calls out before it dives. Step aside, then hit it while it hangs low.",
	"In the fort, carry wood close to a damaged gate and it mends as you stand there.",
	"Only you fit through the fort's small doors. Enemies have to break a gate.",
	"Drop off the fort's walls when you need to get out fast. It does not hurt.",
	"A Dread Rider is open to a blow while it turns.",
	"In a storm, run from a glow on the ground. Lightning follows it.",
	"Lure them under the lightning: it hurts them far more than it hurts you.",
	"In All vs All the fog comes for everyone. Watch the map, and be inside before it closes.",
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The Android back button should pause, not close the game mid-run.
	get_tree().quit_on_go_back = false
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	_theme = UiTheme.make()
	# Every button anywhere in the menus gives under the finger, whoever made it.
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is BaseButton:
			UiTheme.give(n as BaseButton))
	Net.game_started.connect(func() -> void: start_game(Net.game_mode()))
	Net.left.connect(_on_net_left)
	Net.game_over.connect(_on_net_over)
	Net.all_ready.connect(func() -> void: _net_go = true)
	Net.back_in_room.connect(_return_to_room)
	updates = Updates.new()
	add_child(updates)
	var auto := AutoQuality.new(self)
	auto.name = "AutoQuality"
	add_child(auto)
	auto.changed.connect(_on_auto_quality)
	add_child(FlightLog.new(self))
	_crash = CrashReport.look()
	if Game.test_map != "":
		# Someone pressed F6 on a map in the editor, so go straight to it.
		var map := Game.test_map
		if map.get_file() == "thalys.tscn":
			Game.fort_map = "thalys"
		start_game(Game.Mode.SANDBOX if map.contains("sandbox") else (Game.Mode.FORT if map.contains("fort") or map.contains("bastion") or map.contains("thalys") or map.contains("gelmar") or map.contains("rodamon") else Game.Mode.NIGHT))
		return
	show_menu()


## Auto graphics picked a level (on the title screen) or stepped down (in a match). The pick takes
## hold at once for sharpness and effects, and in full with the next world that is built.
func _on_auto_quality(quality: int, in_match: bool) -> void:
	if in_match:
		if world and is_instance_valid(world):
			world._grade()
			FlightLog.note("graphics down to %d" % quality)
			world.director.local_banner("Graphics lowered to %s to keep the game smooth" % ["Low", "Medium", "High"][quality], 4.0)


func _quit() -> void:
	get_tree().quit()


func _fill(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The first time a class is shown turning on its stand (the Store, choosing a class) its model has to
## be read and its look prepared for drawing, which made those screens hitch as they opened. The
## models are read in the background as the menu first appears and kept, and one is drawn once out of
## sight a moment later, while nothing else is happening.
func _warm_up() -> void:
	# A headless run has nothing to warm. Its dummy renderer can race with the threaded GLB loads.
	if _warmed or DisplayServer.get_name() == "headless":
		return
	_warmed = true
	var paths := PackedStringArray()
	for model: String in ["clever", "magic", "beast"]:
		var path := "res://assets/characters/%s.glb" % model
		paths.append(path)
		ResourceLoader.load_threaded_request(path)
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		for path in paths:
			_warm_models.append(ResourceLoader.load_threaded_get(path))
		var view := ModelView.new(Vector2(96, 96))
		view.position = Vector2(-4000, -4000)
		add_child(view)
		view.show_class(Game.player_class if ClassDefs.ALL.has(Game.player_class) else "infantry")
		get_tree().create_timer(0.4).timeout.connect(view.queue_free))


func _clear_ui() -> void:
	for c in ui_layer.get_children():
		c.queue_free()
	panel = null
	hud = null
	spectator = null
	tree_panel = null


func _clear_world() -> void:
	if world:
		world.queue_free()
		world = null


func _new_world(mode: int) -> void:
	_clear_world()
	world = World.new()
	add_child(world)
	world.setup(mode)


func show_menu(rebuild := false) -> void:
	get_tree().paused = false
	Net.leave()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear_ui()
	Game.mode = Game.Mode.MENU
	_back = _quit
	# Back from a match: worth looking again for a new version, which may have come out while playing.
	var from_match := world != null and world.mode != Game.Mode.MENU
	# Coming back from another menu screen, the Valleys behind it can simply stay.
	if rebuild or world == null or world.mode != Game.Mode.MENU:
		_new_world(Game.Mode.MENU)
	Sfx.ambient(true)
	Sfx.set_mood(0.0, 0.0)
	_warm_up()
	var root := Control.new()
	root.theme = _theme
	ui_layer.add_child(root)
	_fill(root)
	var shade := TextureRect.new()
	shade.texture = load("res://assets/ui/menu_shade.png")
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	_fill(shade)
	var deeper := shade.duplicate() as TextureRect # (the sky behind is bright: the words want more shade than a night did)
	deeper.modulate.a = 0.75
	root.add_child(deeper)
	_fill(deeper)
	var margin := _screen_margin(64, 26)
	root.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	margin.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var mark := TextureRect.new()
	mark.texture = load("res://assets/ui/wordmark.png")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(590, 80)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# (The expansion's name goes under the game's: beside it, a 16:9 screen had no room left for the Store.)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -8)
	top.add_child(names)
	names.add_child(mark)
	var update_title := _label("Times of Conquest", UiTheme.FS_HEAD, Color("ffe2ad"))
	update_title.add_theme_font_override("font", UiTheme.title_font())
	update_title.name = "UpdateTitle"
	update_title.custom_minimum_size.x = 590
	update_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	names.add_child(update_title)
	top.add_child(_expand())
	top.add_child(_purse_button())
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	box.add_child(gap)
	# The ways to play down the side; everything else along the foot, so that it all fits the shortest phone.
	box.add_child(_menu_row("Survive the Night", "Hold out until dawn, wherever you choose.", "mode_night", func() -> void: show_map_picker()))
	box.add_child(_menu_row("Conquest", "Land on enemy ground and take it, region by region.", "mode_conquest", func() -> void: show_conquest_picker()))
	box.add_child(_menu_row("Defend the Fort", "Hold the gates and keep what is behind them.", "mode_fort", func() -> void: show_fort_picker()))
	var together := _menu_row("Play Together", "Up to four players, nearby or online.", "mode_together", show_together)
	together.name = "PlayTogether"
	box.add_child(together)
	_scout_sessions(together)
	box.add_child(_expand(true))
	# Where a new version shows, when there is one.
	_update_box = HBoxContainer.new()
	_update_box.add_theme_constant_override("separation", 10)
	box.add_child(_update_box)
	if not updates.changed.is_connected(_fill_update_box):
		updates.changed.connect(_fill_update_box)
	_fill_update_box()
	# (Once a new version has been found, the offer stands until it is taken.)
	if not _checked_updates or (from_match and updates.state != Updates.State.AVAILABLE):
		_checked_updates = true
		updates.check()
	var above := Control.new()
	above.custom_minimum_size.y = 10
	box.add_child(above)
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.add_theme_constant_override("separation", 10)
	box.add_child(foot)
	foot.add_child(_button("Armory", show_armory, Vector2(0, UiTheme.BTN)))
	foot.add_child(_button("Leaderboard", show_leaderboard, Vector2(0, UiTheme.BTN)))
	foot.add_child(_button("Sandbox", func() -> void: show_class_picker(Game.Mode.SANDBOX), Vector2(0, UiTheme.BTN)))
	foot.add_child(_expand())
	foot.add_child(_button("Codex", show_codex, Vector2(0, UiTheme.BTN)))
	var notes := _button("Changelog", show_changelog, Vector2(0, UiTheme.BTN))
	notes.name = "ChangelogButton"
	foot.add_child(notes)
	if ChangelogPanel.has_news():
		# New notes since you last read them: the button glows on and off until you do.
		notes.set_meta("news", true)
		var glow := notes.create_tween().set_loops()
		glow.tween_property(notes, "self_modulate", Color(1.0, 0.62, 0.25), 0.55).set_trans(Tween.TRANS_SINE)
		glow.tween_property(notes, "self_modulate", Color.WHITE, 0.55).set_trans(Tween.TRANS_SINE)
	foot.add_child(_button("Settings", show_settings, Vector2(0, UiTheme.BTN)))
	var version := _soft("v%s" % ProjectSettings.get_setting("application/config/version"), UiTheme.FS_SMALL)
	version.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Tapped five times running, it opens the benchmark.
	version.mouse_filter = Control.MOUSE_FILTER_STOP
	version.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			var now := Time.get_ticks_msec()
			_version_taps = _version_taps + 1 if now - _version_at < 900 else 1
			_version_at = now
			if _version_taps >= VERSION_TAPS:
				_version_taps = 0
				show_benchmark())
	foot.add_child(version)
	panel = root
	if Board.needs_name() and _asks_for_name():
		show_name_prompt(true)
	elif _asks_for_name():
		_collect_prizes()


const VERSION_TAPS := 5
var _version_taps := 0
var _version_at := 0
var bench: Bench
var _crash := "" # why the last run ended, if it broke (CrashReport)


## The benchmark (Bench): how fast this phone draws every map. Not in any menu: it is for finding out what
## to make cheaper, and it is opened by tapping the version on the title screen.
func show_benchmark(result := {}) -> void:
	var root := _screen("Benchmark", show_menu)
	_back = show_menu
	var box: VBoxContainer = root.get_meta("box")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	box.add_child(row)
	row.add_child(_button("Measure at %s" % Bench.LEVELS[Game.quality], _run_benchmark.bind([Game.quality]), Vector2(250, UiTheme.BTN), true))
	row.add_child(_button("All three", _run_benchmark.bind([0, 1, 2]), Vector2(170, UiTheme.BTN)))
	if result.is_empty():
		result = Bench.saved()
	if not result.is_empty():
		row.add_child(_button("Copy results", func() -> void: DisplayServer.clipboard_set(Bench.as_text(result)), Vector2(190, UiTheme.BTN)))
	if CrashReport.saved() != "":
		row.add_child(_button("Copy crash report", func() -> void: DisplayServer.clipboard_set(CrashReport.saved()), Vector2(250, UiTheme.BTN)))
	var page := UiScreen.page(box)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var inside := VBoxContainer.new()
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inside)
	if result.is_empty():
		var about := _body("Walks through every map with enemies about and counts the frames. Leave the phone alone until it is done. A hot phone, or one saving battery, measures slow. All three graphics levels take three times as long.", UiTheme.FS_BODY)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		inside.add_child(about)
		return
	inside.add_child(_soft("%s, %s, version %s, %s" % [result.get("phone", "?"), result.get("graphics", "?"), result.get("version", "?"), result.get("when", "")], UiTheme.FS_SMALL))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 26)
	inside.add_child(grid)
	for head: String in ["Map", "Graphics", "Frames a second", "Slowest 1%", "Game", "Draws", "Load"]:
		grid.add_child(_soft(head, UiTheme.FS_SMALL))
	for r: Dictionary in result["rows"]:
		var fps := float(r["fps"])
		var cells := [Bench.place_name(r["map"]), Bench.LEVELS[int(r["level"])], "%.0f" % fps, "%.0f" % float(r["low"]), "%.1f ms" % float(r["game_ms"]), "%d" % int(r["draws"]), "%.1f s" % float(r["load_s"])]
		for i in cells.size():
			var cell := _body(cells[i], UiTheme.FS_BODY)
			cell.autowrap_mode = TextServer.AUTOWRAP_OFF
			if i == 2:
				cell.add_theme_color_override("font_color", Color(0.5, 0.9, 0.5) if fps >= 55.0 else Color(1.0, 0.8, 0.35) if fps >= 38.0 else Color(1.0, 0.45, 0.35))
			grid.add_child(cell)


func _run_benchmark(levels: Array) -> void:
	_clear_ui()
	_clear_world()
	bench = Bench.new()
	add_child(bench)
	var cover := Control.new()
	cover.theme = _theme
	ui_layer.add_child(cover)
	_fill(cover)
	var margin := _screen_margin(64, 26)
	cover.add_child(margin)
	var side := VBoxContainer.new()
	margin.add_child(side)
	var line := _body("", UiTheme.FS_HEAD)
	side.add_child(line)
	var stop := _button("Stop", func() -> void: bench.stopped = true, Vector2(140, UiTheme.BTN))
	stop.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.add_child(stop)
	panel = cover
	_back = func() -> void: bench.stopped = true
	bench.stage.connect(func(text: String) -> void: line.text = text)
	bench.finished.connect(func(result: Dictionary) -> void:
		bench.queue_free()
		bench = null
		show_menu(true)
		show_benchmark(result))
	bench.run(levels)


## Each time the menu shows, a look for games: on the Wi-Fi for a few seconds, and online. Play
## Together then glows as Changelog does when a game is open to join, glows red when a match can be
## watched, and does both, one after the other, when there are both.
const SCOUT_TIME := 6.0
const JOIN_GLOW := Color(1.0, 0.62, 0.25)

func _scout_sessions(row: Button) -> void:
	var found := {"open": false, "live": false}
	var look := func() -> void:
		if not is_instance_valid(row):
			return
		var open := false
		var live := false
		for info: Dictionary in Net.rooms.values():
			if not info.get("version_ok", false):
				continue
			if info.get("watchable", false):
				live = true
			elif not info.get("live", false) and int(info.get("players", 1)) < Net.MAX_PLAYERS:
				open = true
		for room: Dictionary in Net.public_rooms:
			if room.get("live", false):
				live = true
			elif room.get("waiting", true):
				open = true
		if open != found["open"] or live != found["live"]:
			found["open"] = open
			found["live"] = live
			_show_sessions(row, open, live)
	Net.rooms_changed.connect(look)
	Net.public_rooms_changed.connect(look)
	var searching := [true]
	Net.public_rooms.clear() # what was found before is not what is open now
	Net.start_search()
	if EpicNet.available():
		Net.look_for_rooms()
	var stop := func() -> void:
		if searching[0]:
			searching[0] = false
			Net.stop_search_keep_rooms_counted()
	get_tree().create_timer(SCOUT_TIME).timeout.connect(stop)
	row.tree_exiting.connect(func() -> void:
		stop.call()
		if Net.rooms_changed.is_connected(look):
			Net.rooms_changed.disconnect(look)
		if Net.public_rooms_changed.is_connected(look):
			Net.public_rooms_changed.disconnect(look))
	look.call()


func _show_sessions(row: Button, open: bool, live: bool) -> void:
	row.set_meta("open", open)
	row.set_meta("live", live)
	var title := row.find_child("Title", true, false) as Label
	var line := row.find_child("Line", true, false) as Label
	if row.has_meta("glow"):
		(row.get_meta("glow") as Tween).kill()
		row.remove_meta("glow")
	title.self_modulate = Color.WHITE
	if not open and not live:
		line.text = "Up to four phones, nearby or online."
		return
	line.text = "A game is open to join, and a match to watch." if open and live else ("A game is open to join." if open else "A match is live: watch it.")
	var glow := title.create_tween().set_loops()
	if open:
		glow.tween_property(title, "self_modulate", JOIN_GLOW, 0.55).set_trans(Tween.TRANS_SINE)
		glow.tween_property(title, "self_modulate", Color.WHITE, 0.55).set_trans(Tween.TRANS_SINE)
	if live:
		glow.tween_property(title, "self_modulate", SPECTATE_RED.lightened(0.15), 0.55).set_trans(Tween.TRANS_SINE)
		glow.tween_property(title, "self_modulate", Color.WHITE, 0.55).set_trans(Tween.TRANS_SINE)
	row.set_meta("glow", glow)


## A new version on the game's page: on Android, one tap fetches it and Android asks to install it.
## On an iPhone, where the game cannot install itself, it says where to find it.
func _fill_update_box() -> void:
	if _update_box == null or not is_instance_valid(_update_box):
		return
	for c in _update_box.get_children():
		_update_box.remove_child(c)
		c.queue_free()
	var line := ""
	var action := ""
	var press := Callable()
	match updates.state:
		Updates.State.AVAILABLE:
			if Updates.can_install():
				line = "Version %s is out." % updates.latest
				action = "Update"
				press = updates.download
			else:
				line = "Version %s is out. Install it the way you installed this one." % updates.latest
				action = "See it"
				press = func() -> void: OS.shell_open(updates.page)
		Updates.State.DOWNLOADING:
			line = "Downloading version %s: %d%%" % [updates.latest, roundi(updates.progress() * 100.0)]
			get_tree().create_timer(0.3).timeout.connect(_fill_update_box)
		Updates.State.READY:
			line = "Version %s is ready." % updates.latest
			action = "Install"
			press = updates.install
		Updates.State.FAILED:
			line = updates.problem
			action = "Try again"
			press = updates.download
	if line == "" and _crash != "":
		line = "The game closed by itself last time. The report says why: copy it and send it to Mario."
		action = "Copy"
		press = func() -> void:
			DisplayServer.clipboard_set(_crash)
			_crash = ""
			_fill_update_box()
	if line == "":
		return
	var l := _body(line, UiTheme.FS_BODY)
	l.add_theme_color_override("font_color", UiTheme.EMBER)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_update_box.add_child(l)
	if action != "":
		_update_box.add_child(_button(action, press, Vector2(150, UiTheme.BTN), true))


## A margin that also keeps clear of the camera cut-out, on whichever side it is.
func _screen_margin(side: int, top_bottom: int) -> MarginContainer:
	var margin := MarginContainer.new()
	UiTheme.fit_safe_area(margin, side, top_bottom)
	_fill(margin)
	return margin


func _expand(tall := false) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tall:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## One way to play: its emblem, a large name and what it means, with nothing round it until you touch it.
func _menu_row(title: String, line: String, icon: String, action: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(700, 94)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var clear := UiTheme.flat(Color(0, 0, 0, 0), Color.TRANSPARENT, 8, 12.0)
	b.add_theme_stylebox_override("normal", clear)
	b.add_theme_stylebox_override("hover", clear)
	var held := UiTheme.flat(Color(UiTheme.EMBER, 0.2), Color.TRANSPARENT, 8, 12.0)
	b.add_theme_stylebox_override("pressed", held)
	var side := HBoxContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("separation", 18)
	b.add_child(side)
	side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	var emblem := TextureRect.new() # (its own picture, on nothing: in a disc it was too small to read)
	emblem.texture = Icons.glyph(icon)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(80, 80)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_child(emblem)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", -2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_child(words)
	var head := _label(title, UiTheme.FS_TITLE, UiTheme.BONE)
	head.name = "Title"
	head.add_theme_font_override("font", UiTheme.bold_font())
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(head)
	var sub := _soft(line, UiTheme.FS_BODY)
	sub.name = "Line"
	sub.add_theme_color_override("font_color", Color("d5d2cc"))
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(sub)
	b.pressed.connect(func() -> void: Sfx.play("ui_click", -3.0))
	b.pressed.connect(action)
	return b


## How many doubloons you have. It is also the way to the Store.
func _purse_button() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 64)
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	row.add_child(_coin(44.0))
	var count := _label("%d" % Game.doubloons, UiTheme.FS_HEAD, UiTheme.BONE)
	count.add_theme_font_override("font", UiTheme.bold_font())
	row.add_child(count)
	var word := _soft("Store", UiTheme.FS_LEAD)
	word.add_theme_color_override("font_color", UiTheme.EMBER)
	row.add_child(word)
	b.custom_minimum_size.x = 64.0 + 44.0 + 30.0 + _text_width(str(Game.doubloons), UiTheme.FS_HEAD) + _text_width("Store", UiTheme.FS_LEAD)
	for c in row.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		(c as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: Sfx.play("ui_click", -3.0))
	b.pressed.connect(func() -> void: show_store())
	return b


func _text_width(text: String, fs: int) -> float:
	return UiTheme.bold_font().get_string_size(Lingo.say(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _coin(px: float) -> TextureRect:
	var c := TextureRect.new()
	c.texture = load("res://assets/ui/doubloon.png")
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	c.custom_minimum_size = Vector2.ONE * px
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _vignette() -> TextureRect:
	var v := TextureRect.new()
	v.texture = load("res://assets/ui/vignette.png")
	v.stretch_mode = TextureRect.STRETCH_SCALE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func show_settings(from_pause := false, scrolled := 0.0) -> void:
	var root := _screen("Settings", func() -> void: _back.call(), "Kept on this phone." if not from_pause else ("The night goes on while you are here." if Net.active() else ""))
	_back = func() -> void:
		root.queue_free()
		_back = _resume if from_pause else _quit
	var page := UiScreen.page(root.get_meta("box"))
	var scroll := DragScroll.new()
	scroll.name = "SettingsScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.name = "SettingsRows"
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", UiTheme.GAP)
	scroll.add_child(inner)
	if scrolled > 0.0:
		# Opened again after a change: back where it was, once the rows have their sizes.
		var settle := func() -> void:
			if is_instance_valid(scroll):
				scroll.scroll_to(scrolled)
		settle.call_deferred()
		get_tree().process_frame.connect(settle, CONNECT_ONE_SHOT)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 40)
	inner.add_child(columns)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for side: VBoxContainer in [left, right]:
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
		columns.add_child(side)
	if not from_pause:
		# Who you are to other players and on the leaderboard: first, as it is who you are.
		_section(left, "You", true)
		var name_row := HBoxContainer.new()
		name_row.name = "NameRow"
		name_row.add_theme_constant_override("separation", UiTheme.GAP)
		left.add_child(name_row)
		var name_title := _soft("Your name", UiTheme.FS_BODY)
		name_title.custom_minimum_size.x = 130
		name_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_row.add_child(name_title)
		var rename := _button(Game.player_name, func() -> void:
			root.queue_free()
			show_name_prompt(false, func() -> void: show_settings()), Vector2(0, UiTheme.BTN))
		rename.name = "Rename"
		rename.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rename.tooltip_text = "Change your name"
		name_row.add_child(rename)
		var code_row := HBoxContainer.new()
		code_row.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
		left.add_child(code_row)
		var code := LineEdit.new()
		code.placeholder_text = "Redeem a code"
		code.custom_minimum_size = Vector2(0, UiTheme.BTN)
		code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		code_row.add_child(code)
		var answer := _soft("", UiTheme.FS_SMALL)
		code_row.add_child(_button("Redeem", func() -> void: _try_code(code, answer), Vector2(140, UiTheme.BTN)))
		answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		left.add_child(answer)
		# Both of these only apply to a new night, so they stay out of a running game.
		_section(left, "Game")
		left.add_child(_soft("Difficulty", UiTheme.FS_BODY))
		left.add_child(_choices(["Easy", "Normal", "Hard"], Game.difficulty, 380.0, func(i: int) -> void:
			Game.difficulty = i
			Game.save_settings()
			_settings_again(root)))
		left.add_child(_soft("Graphics" if not Game.quality_auto else "Graphics (Auto: %s now)" % ["Low", "Medium", "High"][Game.quality], UiTheme.FS_BODY))
		left.add_child(_choices(["Auto", "Low", "Medium", "High"], 0 if Game.quality_auto else Game.quality + 1, 380.0, func(i: int) -> void:
			Game.quality_auto = i == 0
			if i == 0:
				Game.quality_measured = false # look again
				Game.quality = 1
			else:
				Game.quality = i - 1
			Game.apply_quality()
			Game.save_settings()
			# The Valleys behind the menu are built again at the new level; Settings stays open.
			_settings_again(root, true)))
	_section(left, "Sound", from_pause)
	_slider(left, "Music", 0.0, 1.0, Game.music_volume, func(v: float) -> void:
		Game.music_volume = v
		Sfx.apply_volumes())
	_slider(left, "Sounds", 0.0, 1.0, Game.sound_volume, func(v: float) -> void:
		Game.sound_volume = v
		Sfx.apply_volumes())
	_section(right, "Language", true)
	var tongues: Array = Lingo.LANGUAGES.keys()
	var languages := _choices(Lingo.LANGUAGES.values(), tongues.find(Game.language), 380.0, func(i: int) -> void:
		if Game.language == tongues[i]:
			return
		Game.language = tongues[i]
		Lingo.speak(Game.language)
		Game.save_settings()
		_settings_again(root, false, from_pause))
	languages.name = "Languages"
	right.add_child(languages)
	_section(right, "Controls")
	_slider(right, "Look sensitivity", 0.4, 2.5, Game.sensitivity, func(v: float) -> void: Game.sensitivity = v)
	right.add_child(_toggle("Auto-jump", func() -> bool: return Game.auto_jump, func(on: bool) -> void: Game.auto_jump = on))
	right.add_child(_toggle("Vibration", func() -> bool: return Game.vibration, func(on: bool) -> void: Game.vibration = on))
	_section(right, "Screen")
	right.add_child(_toggle("Damage numbers", func() -> bool: return Game.damage_numbers, func(on: bool) -> void: Game.damage_numbers = on))
	right.add_child(_toggle("Steady brightness", func() -> bool: return Game.steady_brightness, func(on: bool) -> void:
		Game.steady_brightness = on
		PhoneScreen.apply_brightness()))
	_slider(right, "Screen brightness, when steady", 0.1, 1.0, Game.brightness if Game.brightness > 0.0 else PhoneScreen.current_level(), func(v: float) -> void:
		Game.brightness = v
		PhoneScreen.apply_brightness())


## Settings opened again after a change that shows on the page itself, at the same place in its list.
## With rebuild_world, the scene behind the menu is built again first (a new graphics level).
func _settings_again(root: Control, rebuild_world := false, from_pause := false) -> void:
	var scroll := root.find_child("SettingsScroll", true, false) as DragScroll
	var at := float(scroll.scroll_vertical) if scroll else 0.0
	if rebuild_world and world != null and world.mode == Game.Mode.MENU:
		_new_world(Game.Mode.MENU)
	root.queue_free()
	show_settings(from_pause, at)


## The heading of a group of settings (or of any part of a page).
func _section(box: Control, title: String, first := false) -> void:
	if not first:
		var gap := Control.new()
		gap.custom_minimum_size.y = 10
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(gap)
	var head := _label(title, UiTheme.FS_LEAD, UiTheme.EMBER)
	head.add_theme_font_override("font", UiTheme.bold_font())
	head.add_theme_constant_override("outline_size", 0)
	box.add_child(head)


func _try_code(code: LineEdit, answer: Label) -> void:
	if code.text.strip_edges() == "":
		return
	var said := Game.redeem(code.text)
	match str(said["result"]):
		"opened":
			answer.text = "%s unlocked." % ClassDefs.ALL[said["class"]]["name"]
			answer.add_theme_color_override("font_color", UiTheme.MOSS)
			code.text = ""
			Sfx.play("level", -3.0)
		"disabled":
			answer.text = "%s is not available at this time. Keep the code for later." % ClassDefs.ALL[said["class"]]["name"]
			answer.add_theme_color_override("font_color", UiTheme.ASH)
		"doubloons":
			answer.text = "%d Botti Doubloons added. You have %d." % [int(said["amount"]), Game.doubloons]
			answer.add_theme_color_override("font_color", UiTheme.MOSS)
			code.text = ""
			Sfx.play("level", -3.0)
		"used":
			answer.text = "This code has already been redeemed."
			answer.add_theme_color_override("font_color", UiTheme.ASH)
		_:
			answer.text = "That code does not work. Check the spelling."
			answer.add_theme_color_override("font_color", UiTheme.BLOOD.lightened(0.25))


## A row of options, one of them on.
func _choices(names: Array, on: int, width: float, picked: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for i in names.size():
		var index := i
		var b := _button(str(names[i]), func() -> void: picked.call(index), Vector2((width - 6.0 * (names.size() - 1)) / names.size(), UiTheme.BTN_SHORT))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == on:
			UiTheme.selected(b)
		row.add_child(b)
	return row


func _slider(box: VBoxContainer, title: String, low: float, high: float, value: float, changed: Callable) -> void:
	box.add_child(_soft(title, UiTheme.FS_BODY))
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(360, 44)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float) -> void:
		changed.call(v)
		Game.save_settings())
	box.add_child(slider)


## A name on the left, and a switch at the right that says whether it is on. The whole row is the
## thing to tap.
func _toggle(title: String, read: Callable, write: Callable) -> Button:
	var b := _button("", func() -> void: pass, Vector2(380, UiTheme.BTN))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTheme.GAP)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	var name_label := _body(title, UiTheme.FS_BODY)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_label)
	var knob := UiSwitch.new(read.call())
	knob.name = "Switch"
	row.add_child(knob)
	b.pressed.connect(func() -> void:
		write.call(not read.call())
		Game.save_settings()
		knob.on = read.call())
	return b


## The Magitechian's page in the Armory. `back_to`: where Back goes, if not the Armory.
func show_workshop(back_to := Callable()) -> void:
	_clear_ui()
	var back := back_to if back_to.is_valid() else func() -> void: show_armory(Magitech.ID)
	var c := WorkshopPanel.new()
	c.theme = _theme
	ui_layer.add_child(c)
	_fill(c)
	c.build()
	c.closed.connect(back)
	_back = back
	panel = c


func show_codex() -> void:
	_clear_ui()
	var c := CodexPanel.new()
	c.theme = _theme
	ui_layer.add_child(c)
	_fill(c)
	c.build()
	c.closed.connect(show_menu)
	_back = show_menu
	panel = c


## What changed in each version, read from CHANGELOG.md so the game and the repository always agree.
func show_changelog() -> void:
	_clear_ui()
	ChangelogPanel.mark_read()
	var c := ChangelogPanel.new()
	c.theme = _theme
	ui_layer.add_child(c)
	_fill(c)
	c.build()
	c.closed.connect(show_menu)
	_back = show_menu
	panel = c


func _label(text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("outline_size", 4)
	return l


## Plain text, for a panel.
func _body(text: String, fs: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", UiTheme.BONE)
	return l


## Quieter text.
func _soft(text: String, fs: int) -> Label:
	var l := _body(text, fs)
	l.add_theme_color_override("font_color", UiTheme.ASH)
	return l


func _button(text: String, action: Callable, min_size: Vector2, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	UiTheme.size_button(b, min_size.y)
	if primary:
		UiTheme.primary(b)
	b.pressed.connect(func() -> void: Sfx.play("ui_click", -3.0))
	b.pressed.connect(action)
	return b


## One of a row of options, marked when it is the one chosen. (A choice is never drawn as the big
## thing to do on a screen: that is what a primary button is for.)
func _choice(text: String, action: Callable, min_size: Vector2, on: bool) -> Button:
	var b := _button(text, action, min_size)
	if on:
		UiTheme.selected(b)
	return b


# --- Choosing a class, and the Store ------------------------------------------

## The list of classes on the left, what the chosen one is on the right.
## Where to spend the night.
func show_map_picker() -> void:
	Game.conquest = false
	_show_atlas(Game.Mode.NIGHT)


const CONQUESTS := "Conquests of the Magitechian Navy"


## Which land to take.
func show_conquest_picker() -> void:
	Game.conquest = true
	_show_atlas(Game.Mode.NIGHT)


## Which stronghold to hold.
func show_fort_picker() -> void:
	Game.conquest = false
	_show_atlas(Game.Mode.FORT)


## Where to play, chosen on the world atlas: the places this mode can be played in are lit, the rest
## dimmed. Tapping a place shows what it is; Play here goes on to choosing a class.
func _show_atlas(mode: int) -> void:
	_clear_ui()
	_back = show_menu
	var fort := mode == Game.Mode.FORT
	var taking := Game.conquest and not fort
	var root := _screen("Defend the Fort" if fort else CONQUESTS if taking else "Survive the Night", func() -> void: _back.call(), "Where will you hold the line?" if fort else "" if taking else "Where will you spend the night?")
	root.name = "Atlas"
	var box: VBoxContainer = root.get_meta("box")
	# Which chart is shown (the Known World or the Archipelago), and a random place instead of one.
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	tabs.visible = not taking # (the Navy sails by a chart of its own)
	box.add_child(tabs)
	var panes := HBoxContainer.new()
	panes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panes.add_theme_constant_override("separation", 16)
	box.add_child(panes)
	var allowed: Array = (Game.FORT_MAPS if fort else Game.CONQUEST_MAPS if taking else Game.MAPS).keys()
	var atlas := WorldAtlas.new(allowed, Game.fort_map if fort else Game.conquest_map if taking else Game.night_map)
	atlas.name = "WorldAtlas"
	atlas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atlas.size_flags_stretch_ratio = 1.9
	panes.add_child(atlas)
	var page := PanelContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panes.add_child(page)
	var detail := VBoxContainer.new()
	detail.name = "PlaceDetail"
	detail.add_theme_constant_override("separation", 10)
	page.add_child(detail)
	var show_place := func(id: String) -> void:
		for c in detail.get_children():
			detail.remove_child(c) # at once, so the new page's names (PlayHere) are never taken
			c.queue_free()
		var place: Dictionary = Places.ALL[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		detail.add_child(row)
		row.add_child(IconView.new(place["icon"], (place["color"] as Color).darkened(0.55), 64.0))
		var title := _label(place["name"], UiTheme.FS_HEAD, UiTheme.BONE)
		title.add_theme_font_override("font", UiTheme.title_font())
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(title)
		var goal := _label(place["goal"], UiTheme.FS_LEAD, UiTheme.BONE)
		goal.name = "Goal"
		goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		goal.custom_minimum_size.x = 300
		detail.add_child(goal)
		detail.add_child(_expand(true))
		var chosen := id
		var go := _button("Play here", func() -> void:
			if fort:
				Game.fort_map = chosen
				Game.fort_random = false
			elif taking:
				Game.conquest_map = chosen
			else:
				Game.night_map = chosen
				Game.night_random = false
			Game.save_settings()
			show_class_picker(mode), Vector2(0, UiTheme.BTN_TALL), true)
		go.name = "PlayHere"
		detail.add_child(go)
	# A random place: its own page, and the night rolls where it is each time it begins.
	var chips := {} # the view tabs by view, and "random": shared by the lambdas below
	var mark := func(random_on: bool) -> void:
		for v: String in WorldAtlas.VIEWS:
			if atlas.view == v: UiTheme.selected(chips[v])
			else: UiTheme.plain(chips[v])
		if random_on: UiTheme.selected(chips["random"])
		else: UiTheme.plain(chips["random"])
	var show_random := func() -> void:
		for c in detail.get_children():
			detail.remove_child(c)
			c.queue_free()
		atlas.selected = ""
		var title := _label("A random place", UiTheme.FS_HEAD, UiTheme.BONE)
		title.add_theme_font_override("font", UiTheme.title_font())
		detail.add_child(title)
		var names := allowed.map(func(id: String) -> String: return str(Places.ALL[id]["name"]))
		var says := _label("Somewhere new each time: %s." % ", ".join(names), UiTheme.FS_BODY, UiTheme.ASH)
		says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		says.custom_minimum_size.x = 300
		detail.add_child(says)
		detail.add_child(_expand(true))
		var go := _button("Play here", func() -> void:
			if fort:
				Game.fort_random = true
			else:
				Game.night_random = true
			Game.save_settings()
			show_class_picker(mode), Vector2(0, UiTheme.BTN_TALL), true)
		go.name = "PlayHere"
		detail.add_child(go)
	for v: String in WorldAtlas.VIEWS:
		var which := v
		var tab := _button("The Known World" if v == WorldAtlas.WORLD else "The Archipelago" if v == WorldAtlas.ARCHIPELAGO else "The Navy's Chart", func() -> void: atlas.show_view(which), Vector2(0, UiTheme.BTN_SHORT))
		tab.name = "View_" + v
		chips[v] = tab
		tabs.add_child(tab)
	tabs.add_child(_expand(false))
	var dice := _button("Random place", func() -> void:
		show_random.call()
		mark.call(true), Vector2(0, UiTheme.BTN_SHORT))
	dice.name = "RandomPlace"
	chips["random"] = dice
	tabs.add_child(dice)
	atlas.viewed.connect(func(_v: String) -> void: mark.call(atlas.selected == ""))
	atlas.picked.connect(func(id: String) -> void:
		show_place.call(id)
		mark.call(false))
	var random_now: bool = Game.fort_random if fort else Game.night_random and not taking
	if random_now:
		show_random.call()
	else:
		show_place.call(atlas.selected)
	mark.call(random_now)
	panel = root


func show_class_picker(mode: int) -> void:
	_clear_ui()
	_back = show_conquest_picker if mode == Game.Mode.NIGHT and Game.conquest else show_map_picker if mode == Game.Mode.NIGHT else show_fort_picker if mode == Game.Mode.FORT else show_menu
	var root := _two_panes("Choose your class", true)
	var list: VBoxContainer = root.get_meta("list")
	var detail: VBoxContainer = root.get_meta("detail")
	var ids := ClassDefs.ALL.keys().filter(func(id: String) -> bool: return not ClassDefs.disabled(id))
	if mode == Game.Mode.SANDBOX:
		ids = ClassDefs.available()
	var rows := {}
	var pick := func(id: String) -> void:
		for other: String in rows:
			UiTheme.plain(rows[other])
		UiTheme.selected(rows[id])
		_fill_class_detail(detail, id, mode)
	for id: String in ids:
		var row := _class_row(id)
		rows[id] = row
		var chosen := id
		row.pressed.connect(func() -> void:
			Sfx.play("ui_click", -5.0)
			pick.call(chosen))
		list.add_child(row)
	pick.call(Game.player_class if rows.has(Game.player_class) else "infantry")
	panel = root


## Header, a list down the left and a page on the right. Used by the classes and the Store.
func _two_panes(title: String, purse := false) -> Control:
	var root := _screen(title, func() -> void: _back.call())
	var box: VBoxContainer = root.get_meta("box")
	if purse:
		(root.get_meta("right") as Control).add_child(_purse())
	var panes := HBoxContainer.new()
	panes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panes.add_theme_constant_override("separation", 16)
	box.add_child(panes)
	var scroll := DragScroll.new()
	scroll.custom_minimum_size.x = 340
	panes.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	var page := PanelContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panes.add_child(page)
	# The page scrolls when what it says is longer than the screen; when it is shorter, its last
	# button still sits at the bottom.
	var reading := DragScroll.new()
	reading.name = "DetailScroll"
	reading.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(reading)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 10)
	reading.add_child(detail)
	root.set_meta("panes", panes)
	root.set_meta("list", list)
	root.set_meta("detail", detail)
	return root


func _class_row(id: String) -> Button:
	var c: Dictionary = ClassDefs.ALL[id]
	var owned := Game.owns_class(id)
	var row := Button.new()
	row.custom_minimum_size = Vector2(320, 72)
	var inner := HBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 12)
	row.add_child(inner)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var medal := IconView.new(ClassDefs.icon(id), ClassDefs.color(id), 54.0)
	medal.dim = not owned
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inner.add_child(medal)
	var name_label := _body(c["name"], UiTheme.FS_LEAD)
	name_label.add_theme_font_override("font", UiTheme.bold_font())
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not owned:
		name_label.add_theme_color_override("font_color", UiTheme.ASH)
	inner.add_child(name_label)
	if not owned:
		var lock := TextureRect.new()
		lock.texture = Icons.glyph("lock")
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.custom_minimum_size = Vector2(30, 30)
		lock.modulate = UiTheme.ASH
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inner.add_child(lock)
	return row


## What a class is. With mode set, the button at the bottom starts a game; in the Store it buys.
func _fill_class_detail(detail: VBoxContainer, id: String, mode: int, in_store := false) -> void:
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	var c: Dictionary = ClassDefs.ALL[id]
	var owned := Game.owns_class(id)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	detail.add_child(head)
	if in_store:
		var view := ModelView.new(Vector2(170, 210))
		view.show_class(id)
		head.add_child(view)
	else:
		head.add_child(IconView.new(ClassDefs.icon(id), ClassDefs.color(id), 92.0))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	head.add_child(words)
	var title := _body(c["name"], UiTheme.FS_TITLE)
	title.add_theme_font_override("font", UiTheme.title_font())
	words.add_child(title)
	words.add_child(_soft(ClassPresentation.stats_line(id), UiTheme.FS_BODY))
	words.add_child(ClassPresentation.weapon_tags(id))
	# The preview and action stay visible; prose can grow without stretching the screen.
	var scroll := DragScroll.new()
	scroll.name = "ClassDescriptionScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(scroll)
	var prose := VBoxContainer.new()
	prose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prose.add_theme_constant_override("separation", 12)
	scroll.add_child(prose)
	prose.add_child(EffectText.label(ClassPresentation.description(id), UiTheme.FS_LEAD))
	for spec: Dictionary in AbilityData.tree(id)["specs"]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		prose.add_child(line)
		var emblem := IconView.new("spec_%s" % spec["id"], ClassDefs.color(id), 44.0)
		emblem.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(emblem)
		var spec_name := _body(spec["name"], UiTheme.FS_BODY)
		spec_name.add_theme_font_override("font", UiTheme.bold_font())
		spec_name.custom_minimum_size.x = 190
		spec_name.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(spec_name)
		var spec_desc := EffectText.label(ClassPresentation.profession(spec) + ("" if Game.owns_spec(spec) else "\n" + Game.spec_earn_text(spec)), UiTheme.FS_BODY, UiTheme.ASH)
		spec_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(spec_desc)
	if id == Magitech.ID and not in_store and owned:
		var bench := _button("Workshop", func() -> void: show_workshop(func() -> void: show_class_picker(mode)), Vector2(240, UiTheme.BTN))
		bench.name = "OpenWorkshop"
		bench.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		prose.add_child(bench)
	if id == "ranger" and not in_store and ShopDefs.PETS.any(func(p: String) -> bool: return Game.owns_item(p)):
		var pets := HBoxContainer.new()
		pets.add_theme_constant_override("separation", 6)
		prose.add_child(pets)
		pets.add_child(_body("Pet", UiTheme.FS_BODY))
		for pet: String in ShopDefs.PETS:
			if pet == "wolf" or Game.owns_item(pet):
				var chosen_pet := pet
				pets.add_child(_choice(pet.capitalize(), func() -> void:
					Game.choose_pet(chosen_pet)
					_fill_class_detail(detail, id, mode, in_store), Vector2(120, UiTheme.BTN_SHORT), Game.pet == pet))
	if not owned and c.get("unavailable", false):
		var how := _body(CodexPanel.acquisition(id), UiTheme.FS_LEAD)
		how.add_theme_color_override("font_color", UiTheme.ASH)
		detail.add_child(how)
	elif not owned and c.has("earned"):
		var how := _body(Game.earn_text(id), UiTheme.FS_LEAD)
		how.add_theme_color_override("font_color", UiTheme.EMBER)
		how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(how)
	elif not owned:
		_buy_row(detail, id, mode, in_store)
	elif in_store:
		var have := _body("You own this class.", UiTheme.FS_LEAD)
		have.add_theme_color_override("font_color", UiTheme.MOSS)
		detail.add_child(have)
	else:
		var chosen := id
		var go := _button("Play as %s" % c["name"], func() -> void:
			Sfx.play("ui_choose", -3.0)
			Game.player_class = chosen
			Game.save_settings()
			start_game(mode), Vector2(0, UiTheme.BTN_TALL), true)
		detail.add_child(go)


## The price and the way to pay it. The first press asks, so a stray thumb cannot spend a week of nights.
func _buy_row(detail: VBoxContainer, id: String, mode: int, in_store: bool) -> void:
	var price := ClassDefs.price(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	detail.add_child(row)
	row.add_child(_coin(52.0))
	var cost := _body("%d" % price, UiTheme.FS_HEAD)
	cost.add_theme_font_override("font", UiTheme.bold_font())
	cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cost)
	var left := Control.new()
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	if not in_store:
		row.add_child(_button("Go to Store", func() -> void: show_store(id, mode), Vector2(220, UiTheme.BTN_TALL), true))
		return
	var buy := _button("Buy", func() -> void: pass, Vector2(260, UiTheme.BTN_TALL), true)
	buy.disabled = Game.doubloons < price
	if buy.disabled:
		buy.text = "Need %d more" % (price - Game.doubloons)
	var asked := [false]
	buy.pressed.connect(func() -> void:
		if not asked[0]:
			asked[0] = true
			buy.text = "Tap again to buy"
			return
		if Game.buy_class(id):
			Sfx.play("level", -3.0)
			show_store("", mode, "classes", _store_return, id))
	row.add_child(buy)


## Everything for sale, by section. What you pick turns slowly beside its description.
## back_to: where Back goes, when the Store was opened from somewhere other than the menu or a class.
## Moving around inside the Store keeps it.
func show_store(focus := "", from_mode := -1, section := "", back_to := Callable(), just_bought := "") -> void:
	# After a purchase the list stays where it was, and the page beside it shows what came after the
	# thing just bought (or, at the end of the list, what came before it).
	var kept_at := 0.0
	if just_bought != "" and is_instance_valid(panel) and panel.has_meta("store_ids"):
		var old_list: Control = panel.get_meta("list")
		if old_list.get_parent() is DragScroll:
			kept_at = float((old_list.get_parent() as DragScroll).scroll_vertical)
		var old_ids: Array = panel.get_meta("store_ids")
		var at := old_ids.find(just_bought)
		if focus == "" and at >= 0:
			focus = str(old_ids[at + 1]) if at + 1 < old_ids.size() else (str(old_ids[at - 1]) if at > 0 else "")
	_clear_ui()
	if back_to.is_valid():
		_store_return = back_to
	elif from_mode >= 0:
		_store_return = func() -> void: show_class_picker(from_mode)
	else:
		_store_return = show_menu
	_back = _store_return
	var here := _store_return
	if section == "":
		section = "classes"
		if ShopDefs.ITEMS.has(focus):
			section = str(ShopDefs.ITEMS[focus]["section"])
	var root := _two_panes("Store", true)
	var list: VBoxContainer = root.get_meta("list")
	var detail: VBoxContainer = root.get_meta("detail")
	var keys: Array = ShopDefs.SECTIONS.keys()
	var tabs := UiScreen.tabs(root.get_meta("box"), keys.map(func(k: String) -> String: return ShopDefs.SECTIONS[k]), keys.find(section), func(i: int) -> void: show_store("", from_mode, keys[i], here))
	tabs.get_parent().move_child(tabs, 1)
	# What you own is not for sale any more: it leaves the list, and lives in the Armory.
	var ids: Array[String] = []
	ids.assign((ClassDefs.for_sale() if section == "classes" else ShopDefs.in_section(section)).filter(func(id: String) -> bool:
		return not (Game.owns_class(id) if section == "classes" else Game.owns_item(id))))
	if section != "classes":
		# What you can buy now first; what waits for a class you do not own yet after it, in the same order.
		var open_now: Array[String] = []
		var locked_now: Array[String] = []
		for id: String in ids:
			(locked_now if Game.item_locked(id) else open_now).append(id)
		ids.assign(open_now + locked_now)
	if just_bought != "":
		var name_of: String = ClassDefs.ALL[just_bought]["name"] if ClassDefs.ALL.has(just_bought) else ShopDefs.ITEMS[just_bought]["name"]
		var where := "It is yours now, in the Armory."
		if ShopDefs.ITEMS.has(just_bought) and ShopDefs.ITEMS[just_bought].has("map"):
			where = "It works on %s from now on, for everyone in your matches." % Places.ALL[ShopDefs.ITEMS[just_bought]["map"]]["name"]
		var bought := _body("Bought: %s. %s" % [name_of, where], UiTheme.FS_BODY)
		bought.name = "JustBought"
		bought.add_theme_color_override("font_color", UiTheme.MOSS)
		list.add_child(bought)
		bought.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if ids.is_empty():
		var none := _soft("You own everything here.", UiTheme.FS_BODY)
		none.name = "NothingLeft"
		list.add_child(none)
		# The other pane says where it all went, and takes you there.
		var gone := _body("Everything in %s is yours. Equip it, or take it off, in the Armory." % ShopDefs.SECTIONS.get(section, "Classes"), UiTheme.FS_LEAD)
		gone.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(gone)
		if section == "maps":
			# Map Upgrades are not worn: they work on their map, for the whole match.
			gone.text = "Every Map Upgrade is yours. Each works on its map for everyone in your matches. Switch them On or Off in the Armory."
			var to_maps := _button("Open the Armory", func() -> void: show_armory(ARMORY_MAPS), Vector2(280, UiTheme.BTN), true)
			to_maps.name = "OpenArmory"
			to_maps.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			detail.add_child(to_maps)
			panel = root
			_store_keep(root, 0.0)
			return
		var to_class := ""
		if ShopDefs.ITEMS.has(just_bought):
			to_class = str(ShopDefs.ITEMS[just_bought]["class"])
		elif ClassDefs.ALL.has(just_bought):
			to_class = just_bought
		var to_tab := 1 if section == "cosmetics" else 0
		var go := _button("Open the Armory", func() -> void: show_armory(to_class, to_tab), Vector2(280, UiTheme.BTN), true)
		go.name = "OpenArmory"
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		detail.add_child(go)
		panel = root
		_store_keep(root, 0.0)
		return
	var rows := {}
	var pick := func(id: String) -> void:
		for other: String in rows:
			UiTheme.plain(rows[other])
		UiTheme.selected(rows[id])
		if section == "classes":
			_fill_class_detail(detail, id, from_mode, true)
		else:
			_fill_item_detail(detail, id, from_mode)
	for id: String in ids:
		var row := _class_row(id) if section == "classes" else _item_row(id)
		rows[id] = row
		var chosen := id
		row.pressed.connect(func() -> void:
			Sfx.play("ui_click", -5.0)
			pick.call(chosen))
		list.add_child(row)
	pick.call(focus if rows.has(focus) else ids[0])
	panel = root
	root.set_meta("store_ids", ids)
	if just_bought != "":
		_store_keep(root, kept_at)


## Whether a class can be bought in the Store (rather than earned, or unlocked with a code).
static func _class_for_sale(class_id: String) -> bool:
	return ClassDefs.for_sale().has(class_id)


## For something of a class you do not own, in the Armory: the way to the class in the Store, or,
## for a class that is earned rather than bought, a button that says it is locked and does nothing.
func _unlock_class_button(class_id: String, back: Callable, min_size: Vector2) -> Button:
	if _class_for_sale(class_id):
		return _button("Unlock class", func() -> void: show_store(class_id, -1, "classes", back), min_size)
	var b := _button("Class locked", func() -> void: pass, min_size)
	b.disabled = true
	b.tooltip_text = CodexPanel.acquisition(class_id)
	return b


## After a purchase the Store's list goes back to where it was (`at`, in pixels) and the page beside
## it starts from its top. Now, and again once the new lists have their sizes.
func _store_keep(root: Control, at: float) -> void:
	var list: Control = root.get_meta("list")
	var listing: DragScroll = list.get_parent() as DragScroll
	var reading := root.find_child("DetailScroll", true, false) as DragScroll
	var settle := func() -> void:
		if is_instance_valid(listing):
			listing.scroll_to(at)
		if is_instance_valid(reading):
			reading.scroll_to(0.0)
	settle.call()
	settle.call_deferred()
	get_tree().process_frame.connect(settle, CONNECT_ONE_SHOT)


func _item_row(id: String) -> Button:
	var d: Dictionary = ShopDefs.ITEMS[id]
	var owned := Game.owns_item(id)
	var row := Button.new()
	row.custom_minimum_size = Vector2(320, 80)
	var inner := HBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 12)
	row.add_child(inner)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var locked := Game.item_locked(id)
	var medal := IconView.new(str(d["icon"]).split("+")[0] + "+lock" if locked else str(d["icon"]), ShopDefs.color_of(id), 54.0)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medal.dim = locked
	inner.add_child(medal)
	var name_label := _body(d["name"], UiTheme.FS_BODY)
	name_label.add_theme_font_override("font", UiTheme.bold_font())
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not owned:
		name_label.add_theme_color_override("font_color", UiTheme.ASH)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(name_label)
	var whose := _soft("Needs the %s class" % ClassDefs.ALL[d["class"]]["name"] if locked else Places.ALL[d["map"]]["name"] if d.has("map") else ShopDefs.whose(id), UiTheme.FS_TINY)
	whose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART # (in Valencian some take two lines)
	whose.add_theme_constant_override("line_spacing", -3)
	words.add_child(whose)
	inner.add_child(words)
	return row


func _fill_item_detail(detail: VBoxContainer, id: String, from_mode: int) -> void:
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	var d: Dictionary = ShopDefs.ITEMS[id]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	head.size_flags_vertical = Control.SIZE_FILL
	detail.add_child(head)
	var view := ModelView.new(Vector2(250, 270))
	view.show_item(id)
	head.add_child(view)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 8)
	head.add_child(words)
	var title := _body(d["name"], UiTheme.FS_HEAD)
	title.add_theme_font_override("font", UiTheme.title_font())
	words.add_child(title)
	var owner_row := HBoxContainer.new()
	owner_row.add_theme_constant_override("separation", 10)
	if d.has("map"):
		owner_row.add_child(IconView.new(str(Places.ALL[d["map"]]["icon"]), ShopDefs.color_of(id), 46.0))
	else:
		owner_row.add_child(IconView.new(ClassDefs.icon(d["class"]), ClassDefs.color(d["class"]), 46.0))
	if d["spec"] != "":
		owner_row.add_child(IconView.new("spec_%s" % d["spec"], ClassDefs.color(d["class"]), 46.0))
	var owner_words := _soft(ShopDefs.whose(id), UiTheme.FS_BODY)
	owner_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	owner_row.add_child(owner_words)
	words.add_child(owner_row)
	words.add_child(EffectText.label(d["desc"], UiTheme.FS_BODY))
	if Game.owns_item(id):
		var have := _body("You own this. Switch it On or Off in the Armory, under Map Upgrades." if d.has("map") else "You own this. Find it in the Armory.", UiTheme.FS_LEAD)
		have.add_theme_color_override("font_color", UiTheme.MOSS)
		have.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(have)
		return
	var price := int(d["price"])
	if Game.item_locked(id):
		# Only for a class you own: the class first, then what it can wear and learn.
		var whose_class := str(d["class"])
		var class_name_of: String = ClassDefs.ALL[whose_class]["name"]
		var locked := _body("Locked until the %s class is yours; then it costs %d Doubloons. %s" % [class_name_of, price, CodexPanel.acquisition(whose_class)], UiTheme.FS_LEAD)
		locked.name = "ItemLocked"
		locked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		locked.add_theme_color_override("font_color", UiTheme.EMBER)
		detail.add_child(locked)
		if _class_for_sale(whose_class):
			var see := _button("See the %s" % class_name_of, func() -> void: show_store(whose_class, from_mode, "classes", _store_return), Vector2(300, UiTheme.BTN_TALL), true)
			see.name = "SeeClass"
			see.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			detail.add_child(see)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	detail.add_child(row)
	row.add_child(_coin(52.0))
	var cost := _body("%d" % price, UiTheme.FS_HEAD)
	cost.add_theme_font_override("font", UiTheme.bold_font())
	cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cost)
	var left := Control.new()
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var buy := _button("Buy", func() -> void: pass, Vector2(260, UiTheme.BTN_TALL), true)
	buy.disabled = Game.doubloons < price
	if buy.disabled:
		buy.text = "Need %d more" % (price - Game.doubloons)
	var asked := [false]
	buy.pressed.connect(func() -> void:
		if not asked[0]:
			asked[0] = true
			buy.text = "Tap again to buy"
			return
		if Game.buy_item(id):
			Sfx.play("level", -3.0)
			show_store("", from_mode, str(ShopDefs.ITEMS[id]["section"]), _store_return, id))
	row.add_child(buy)


## What you own for each class, to switch on and off.
## `tab`: 0 the paths and their Class Upgrades, 1 the class's looks.
func show_armory(focus := "", tab := 0) -> void:
	_armory_tab = tab
	_clear_ui()
	_back = show_menu
	var root := _two_panes("Armory", true)
	var list: VBoxContainer = root.get_meta("list")
	var detail: VBoxContainer = root.get_meta("detail")
	var rows := {}
	var pick := func(id: String) -> void:
		for other: String in rows:
			UiTheme.plain(rows[other])
		UiTheme.selected(rows[id])
		if id == ARMORY_MAPS:
			_fill_armory_maps(detail)
		else:
			_fill_armory(detail, id)
	# Map Upgrades first: they are not any class's, and they are what you take to every match.
	var maps_row := _maps_row()
	rows[ARMORY_MAPS] = maps_row
	maps_row.pressed.connect(func() -> void:
		Sfx.play("ui_click", -5.0)
		pick.call(ARMORY_MAPS))
	list.add_child(maps_row)
	var classes: Array = ClassDefs.ALL.keys().filter(func(key: String) -> bool: return not ClassDefs.disabled(key))
	for id: String in classes:
		var row := _class_row(id)
		rows[id] = row
		var chosen := id
		row.pressed.connect(func() -> void:
			Sfx.play("ui_click", -5.0)
			pick.call(chosen))
		list.add_child(row)
	pick.call(focus if rows.has(focus) else classes[0])
	panel = root


## The Armory's row for the Map Upgrades, above the classes.
func _maps_row() -> Button:
	var row := Button.new()
	row.name = "MapUpgradesRow"
	row.custom_minimum_size = Vector2(320, 72)
	var inner := HBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 12)
	row.add_child(inner)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var medal := IconView.new("compass", UiTheme.EMBER, 54.0)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inner.add_child(medal)
	var name_label := _body(ShopDefs.SECTIONS["maps"], UiTheme.FS_LEAD)
	name_label.add_theme_font_override("font", UiTheme.bold_font())
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inner.add_child(name_label)
	return row


## Every Map Upgrade: what each level does, and, for the ones you own, a switch that says whether you
## bring it to your matches.
func _fill_armory_maps(detail: VBoxContainer) -> void:
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	var title := _body(ShopDefs.SECTIONS["maps"], UiTheme.FS_HEAD)
	title.add_theme_font_override("font", UiTheme.title_font())
	detail.add_child(title)
	detail.add_child(_body("Each works on its map for everyone in the match. Every player who brings one adds a level, up to Level %d. Switched Off, yours stays at home." % ShopDefs.MAP_LEVELS, UiTheme.FS_BODY))
	var scroll := DragScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 22)
	scroll.add_child(content)
	for id: String in ShopDefs.in_section("maps"):
		var d: Dictionary = ShopDefs.ITEMS[id]
		var block := VBoxContainer.new()
		block.name = "Map_" + id
		block.add_theme_constant_override("separation", 6)
		content.add_child(block)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 12)
		block.add_child(head)
		var medal := IconView.new(str(d["icon"]), ShopDefs.color_of(id), 58.0)
		medal.dim = not Game.owns_item(id)
		head.add_child(medal)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_theme_constant_override("separation", 0)
		head.add_child(words)
		var name_label := _body(d["name"], UiTheme.FS_LEAD)
		name_label.add_theme_font_override("font", UiTheme.bold_font())
		words.add_child(name_label)
		words.add_child(_soft(Places.ALL[d["map"]]["name"], UiTheme.FS_SMALL))
		if not Game.owns_item(id):
			var chosen := id
			var go := _button("In the Store", func() -> void: show_store(chosen, -1, "maps", func() -> void: show_armory(ARMORY_MAPS)), Vector2(190, UiTheme.BTN_SHORT))
			go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(go)
		var levels: Array = d.get("levels", [])
		for i in levels.size():
			block.add_child(EffectText.label("Level %d: %s" % [i + 1, levels[i]], UiTheme.FS_SMALL, UiTheme.ASH))
		if Game.owns_item(id):
			var item := id
			var knob := _toggle("Bring it to my matches", func() -> bool: return Game.item_active(item), func(on: bool) -> void: Game.set_item_on(item, on))
			knob.name = "MapSwitch_" + id
			block.add_child(knob)
	_wrap_labels(detail)


func _fill_armory(detail: VBoxContainer, id: String) -> void:
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	if not Game.owns_class(id):
		_armory_locked(detail, id)
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	head.size_flags_vertical = Control.SIZE_FILL
	detail.add_child(head)
	# On the Appearance tab the stage below is the class's; up here, only its name and line.
	var looks_tab := _armory_tab == 1
	if not looks_tab:
		var view := ModelView.new(Vector2(170, 180))
		view.show_class(id)
		head.add_child(view)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 8)
	head.add_child(words)
	var title := _body(ClassDefs.ALL[id]["name"], UiTheme.FS_HEAD)
	title.add_theme_font_override("font", UiTheme.title_font())
	words.add_child(title)
	words.add_child(EffectText.label(ClassPresentation.description(id), UiTheme.FS_BODY))
	if looks_tab:
		_armory_tabs(detail, id)
		detail.add_child(_appearance(id))
		_wrap_labels(detail)
		return
	var d: Dictionary = ClassDefs.ALL[id]
	var start := "Starting weapon: %s" % WeaponDefs.ALL[d["weapon"]]["name"]
	if id == Magitech.ID:
		start = "Starting weapon: %s" % Magitech.title(Game.workshop.frame)
	if d.has("second"):
		start = "Starting weapons: %s and %s" % [WeaponDefs.ALL[d["weapon"]]["name"], WeaponDefs.ALL[d["second"]]["name"]]
	words.add_child(_soft("%s\n%s · Starting arrows: %d" % [ClassPresentation.stats_line(id), start, int(d["arrows"])], UiTheme.FS_SMALL))
	words.add_child(ClassPresentation.weapon_tags(id))
	_armory_tabs(detail, id)
	var scroll := DragScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 22)
	scroll.add_child(content)
	if id == Magitech.ID:
		_armory_machine(content)
		_wrap_labels(detail)
		return
	var tree := AbilityData.tree(id)
	var items := ShopDefs.for_class(id)
	for spec: Dictionary in tree["specs"]:
		# Each path keeps its Class Upgrades close under its own words, apart from the next path.
		var section := HBoxContainer.new()
		section.name = "Profession_" + str(spec["id"])
		section.add_theme_constant_override("separation", 12)
		content.add_child(section)
		var emblem := IconView.new(spec["entry"]["icon"], ClassDefs.color(id), 58.0)
		emblem.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		section.add_child(emblem)
		var block := VBoxContainer.new()
		block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		block.add_theme_constant_override("separation", 6)
		section.add_child(block)
		block.add_child(_body(spec["name"], UiTheme.FS_HEAD))
		block.add_child(EffectText.label(ClassPresentation.profession(spec), UiTheme.FS_BODY))
		if not Game.owns_spec(spec):
			block.add_child(_soft(Game.spec_earn_text(spec), UiTheme.FS_SMALL))
		var upgrades := items.filter(func(item: String) -> bool: return ShopDefs.ITEMS[item]["spec"] == spec["id"])
		if not upgrades.is_empty():
			block.add_child(_armory_profession_upgrades(id, upgrades))
		else:
			block.add_child(_soft("No Class Upgrades available for this profession.", UiTheme.FS_SMALL))
	_wrap_labels(detail)


## The Magitechian in the Armory: what it takes to a match, and the way into its Workshop.
func _armory_machine(content: VBoxContainer) -> void:
	var b := Game.workshop
	b.mend()
	var go := _button("Open the Workshop", func() -> void: show_workshop(), Vector2(320, UiTheme.BTN_TALL), true)
	go.name = "OpenWorkshop"
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(go)
	for id: String in [b.frame, b.core, b.style]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		content.add_child(row)
		row.add_child(IconView.new(Magitech.icon(id), Magitech.colour(id), 58.0))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var title := _body(Magitech.title(id), UiTheme.FS_LEAD)
		title.add_theme_font_override("font", UiTheme.bold_font())
		words.add_child(title)
		words.add_child(EffectText.label(Magitech.says(id), UiTheme.FS_BODY))
	content.add_child(_soft("%d upgrades in your deck. %d of %d synergies discovered. %d Class Points to spend." % [b.deck.size(), b.seen.size(), Magitech.SYNERGIES.size(), b.points], UiTheme.FS_BODY))


## A class you don't own, in the Armory: locked, with nothing of it shown but its name, crest and
## how to unlock it; a class sold in the Store gets a button straight to it there.
func _armory_locked(detail: VBoxContainer, id: String) -> void:
	var page := VBoxContainer.new()
	page.name = "LockedClass"
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_theme_constant_override("separation", 14)
	detail.add_child(page)
	var crest := IconView.new(ClassDefs.icon(id), ClassDefs.color(id), 120.0)
	crest.dim = true
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(crest)
	var lock := TextureRect.new()
	lock.texture = Icons.glyph("lock")
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.custom_minimum_size = Vector2(44, 44)
	lock.modulate = UiTheme.ASH
	lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(lock)
	var title := _body(ClassDefs.ALL[id]["name"], UiTheme.FS_HEAD)
	title.add_theme_font_override("font", UiTheme.title_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(title)
	var how := _body(armory_unlock_text(id), UiTheme.FS_LEAD)
	how.name = "UnlockRequirement"
	how.add_theme_color_override("font_color", UiTheme.EMBER)
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(how)
	if _class_for_sale(id):
		var go := _button("Go to the Store", func() -> void: show_store(id, -1, "classes", func() -> void: show_armory(id)), Vector2(280, UiTheme.BTN_TALL), true)
		go.name = "ToStore"
		go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		page.add_child(go)
	_wrap_labels(detail)


## How a class is unlocked, for the Armory's locked page: its price when the Store sells it.
static func armory_unlock_text(id: String) -> String:
	if _class_for_sale(id):
		return "Unlock it in the Store for %d Botti Doubloons." % ClassDefs.price(id)
	return CodexPanel.acquisition(id)


func _armory_tabs(detail: VBoxContainer, id: String) -> void:
	UiScreen.tabs(detail, ["Build", ARMORY_TABS[1]] if id == Magitech.ID else ARMORY_TABS, _armory_tab, func(i: int) -> void:
		_armory_tab = i
		_fill_armory(detail, id))


func _wrap_labels(detail: Control) -> void:
	for label: Label in detail.find_children("*", "Label", true, false):
		if not label.get_parent().has_meta("tag"):
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## The Armory's Appearance tab: a stage showing a look, and beside it the class's looks (the one it
## starts with and those from the Store's Cosmetics), each on a small stage of its own. Tapping a look
## shows it on the big stage; a look you own is worn from here, one you do not is a tap from the Store.
func _appearance(class_id: String) -> Control:
	var section := VBoxContainer.new()
	section.name = "CosmeticsSection"
	section.size_flags_vertical = Control.SIZE_EXPAND_FILL
	section.add_theme_constant_override("separation", 8)
	var skins: Array = ShopDefs.for_class(class_id).filter(func(item: String) -> bool: return ShopDefs.ITEMS[item]["section"] == "cosmetics")
	if skins.is_empty() or not ShopDefs.DEFAULT_LOOKS.has(class_id):
		var own := ModelView.new(Vector2(220, 240))
		own.show_class(class_id)
		section.add_child(own)
		section.add_child(_soft("Default appearance. No other looks for this class yet.", UiTheme.FS_BODY))
		return section
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	section.add_child(row)
	var stage := VBoxContainer.new()
	stage.add_theme_constant_override("separation", 4)
	row.add_child(stage)
	var view := ModelView.new(Vector2(280, 270))
	view.name = "LookStage"
	stage.add_child(view)
	var caption := _body("", UiTheme.FS_SMALL)
	caption.name = "StageCaption"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(caption)
	var list := VBoxContainer.new()
	list.name = "Looks"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	row.add_child(list)
	list.add_child(_soft("Tap a look to see it on the stage.", UiTheme.FS_SMALL))
	var looks: Array[String] = [""]
	looks.append_array(skins)
	var cards: Array[PanelContainer] = []
	var show_look := func(look: String) -> void:
		for card in cards:
			card.add_theme_stylebox_override("panel", UiTheme.flat(UiTheme.DUSK, UiTheme.EMBER if card.get_meta("look") == look else UiTheme.STEEL, UiTheme.RADIUS_CARD, 10.0))
			(card.get_meta("update") as Callable).call()
		var d: Dictionary = ShopDefs.ITEMS[look] if look != "" else ShopDefs.DEFAULT_LOOKS[class_id]
		view.show_mount(look != "" and str(d.get("skin", "")) == "stag")
		caption.text = ("Wearing: %s" if _look_worn(class_id, look) else "Trying on: %s") % d["name"]
	for look: String in looks:
		var card := _look_card(class_id, look, show_look)
		cards.append(card)
		list.add_child(card)
	var worn := ""
	for look: String in looks:
		if _look_worn(class_id, look):
			worn = look
	show_look.call(worn)
	return section


## One look: its small stage, its name and state, and the button that wears it (or finds it in the Store).
func _look_card(class_id: String, look: String, show_look: Callable) -> PanelContainer:
	var d: Dictionary = ShopDefs.ITEMS[look] if look != "" else ShopDefs.DEFAULT_LOOKS[class_id]
	var card := PanelContainer.new()
	card.name = "Look_%s" % (look if look != "" else "default")
	card.set_meta("look", look)
	card.add_theme_stylebox_override("panel", UiTheme.flat(UiTheme.DUSK, UiTheme.STEEL, UiTheme.RADIUS_CARD, 10.0))
	# The whole card shows the look on the stage; its button wears or buys it.
	var tap := Button.new()
	tap.name = "TryOn"
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	card.add_child(tap)
	tap.pressed.connect(func() -> void:
		Sfx.play("ui_click", -5.0)
		show_look.call(look))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(line)
	var thumb := ModelView.new(Vector2(120, 100))
	thumb.show_mount(look != "" and str(d.get("skin", "")) == "stag")
	line.add_child(thumb)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	words.add_child(_body(str(d["name"]), UiTheme.FS_BODY))
	var state := _soft("", UiTheme.FS_SMALL)
	words.add_child(state)
	var owned := look == "" or Game.owns_item(look)
	var act := _button("", func() -> void: pass, Vector2(150, UiTheme.BTN_SHORT))
	act.name = "LookButton"
	act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(act)
	card.set_meta("update", func() -> void:
		var on := _look_worn(class_id, look)
		if not owned and Game.item_locked(look):
			state.text = "%d Doubloons, once the class is yours" % int(d["price"])
			act.text = "Unlock class" if _class_for_sale(class_id) else "Class locked"
			act.disabled = not _class_for_sale(class_id)
			UiTheme.plain(act)
		elif not owned:
			state.text = "%d Doubloons" % int(d["price"])
			act.text = "In the Store"
			UiTheme.plain(act)
		else:
			state.text = "Worn" if on else "Yours"
			act.text = "Worn" if on else "Wear"
			if on: UiTheme.selected(act)
			else: UiTheme.plain(act)
		UiTheme.size_button(act, UiTheme.BTN_SHORT))
	act.pressed.connect(func() -> void:
		if not owned and Game.item_locked(look):
			if _class_for_sale(class_id):
				show_store(class_id, -1, "classes", func() -> void: show_armory(class_id, 1))
			return
		if not owned:
			show_store(look, -1, "", func() -> void: show_armory(class_id, 1))
			return
		# Wearing one look takes off the others of the same class.
		for other: String in ShopDefs.ITEMS:
			if ShopDefs.ITEMS[other]["section"] == "cosmetics" and ShopDefs.ITEMS[other]["class"] == class_id and Game.owns_item(other):
				Game.set_item_on(other, other == look)
		show_look.call(look))
	return card


## Whether this look ("" for the class's own) is the one worn.
static func _look_worn(class_id: String, look: String) -> bool:
	if look != "":
		return ShopDefs.skin_on(look)
	for other: String in ShopDefs.ITEMS:
		if ShopDefs.ITEMS[other]["section"] == "cosmetics" and ShopDefs.ITEMS[other]["class"] == class_id and ShopDefs.skin_on(other):
			return false
	return true


## The upgrades available to one profession.
func _armory_profession_upgrades(class_id: String, items: Array) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.add_child(_body("Class Upgrades", UiTheme.FS_BODY))
	if ShopDefs.ITEMS[items[0]].get("pet", false):
		column.add_child(_pet_row())
	else:
		for item: String in items:
			column.add_child(_item_switch(class_id, item))
	return column


## One item's name and what it does, with Equipped / Not equipped when you own it, or the way to the
## Store when you do not.
func _item_switch(class_id: String, item: String) -> Control:
	var d: Dictionary = ShopDefs.ITEMS[item]
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	column.add_child(line)
	var name_label := _soft(d["name"], UiTheme.FS_BODY)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	column.add_child(EffectText.label(d["desc"], UiTheme.FS_SMALL, UiTheme.ASH))
	if Game.item_locked(item):
		# The class first: the Store's page for it, and back here after (or, earned, how to earn it).
		line.add_child(_unlock_class_button(class_id, func() -> void: show_armory(class_id), Vector2(190, UiTheme.BTN_SHORT)))
		return column
	if not Game.owns_item(item):
		line.add_child(_button("In the Store", func() -> void: show_store(item, -1, "", func() -> void: show_armory(class_id)), Vector2(190, UiTheme.BTN_SHORT)))
		return column
	var on := Game.item_active(item)
	var toggle := _choice("Equipped" if on else "Not equipped", func() -> void: pass, Vector2(190, UiTheme.BTN_SHORT), on)
	line.add_child(toggle)
	toggle.pressed.connect(func() -> void:
		Game.set_item_on(item, not Game.item_active(item))
		var active := Game.item_active(item)
		toggle.text = "Equipped" if active else "Not equipped"
		if active: UiTheme.selected(toggle)
		else: UiTheme.plain(toggle))
	return column


static func _spec_name(class_id: String, spec: String) -> String:
	for s: Dictionary in AbilityData.tree(class_id)["specs"]:
		if s["id"] == spec:
			return s["name"]
	return spec


## The Beastmaster's companion. Whichever is chosen shows on the stage.
func _pet_row() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var row := HBoxContainer.new()
	row.name = "PetChoices"
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var shown := ModelView.new(Vector2(200, 130))
	shown.name = "PetStage"
	var buttons := {}
	for pet: String in ShopDefs.PETS:
		var owned := pet == "wolf" or Game.owns_item(pet)
		var chosen := pet
		var label: String = pet.capitalize()
		var b := _choice(label, func() -> void:
			if not owned:
				show_store(chosen, -1, "", func() -> void: show_armory("ranger"))
				return
			# Chosen here, in place: the page stays where it was scrolled to, and only the stage
			# and the buttons change.
			Game.choose_pet(chosen)
			for other: String in buttons:
				if other == chosen:
					UiTheme.selected(buttons[other])
				else:
					UiTheme.plain(buttons[other])
			shown.show_pet(chosen), Vector2(0, UiTheme.BTN_SHORT), Game.pet == pet)
		b.name = "Pet_" + pet
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not owned:
			b.modulate = Color(1, 1, 1, 0.55)
		buttons[pet] = b
		row.add_child(b)
	shown.show_pet(Game.pet)
	box.add_child(shown)
	return box


func toggle_tree() -> void:
	if tree_panel:
		close_tree()
		return
	if hud == null or world == null or world.player == null:
		return
	hud.release_all()
	hud.menu_open = true
	_back = close_tree
	tree_panel = FitPanel.new() if world.player.rig else TreePanel.new()
	tree_panel.theme = _theme
	tree_panel.player = world.player
	ui_layer.add_child(tree_panel)
	_fill(tree_panel)
	tree_panel.build()
	tree_panel.closed.connect(close_tree)
	world.player.damaged.connect(_hurt_with_tree_open)


## Something got to you while you were reading: back to the fight.
func _hurt_with_tree_open(_amount: float, _source: String) -> void:
	close_tree()


func close_tree() -> void:
	if tree_panel:
		if world and is_instance_valid(world) and world.player and world.player.damaged.is_connected(_hurt_with_tree_open):
			world.player.damaged.disconnect(_hurt_with_tree_open)
		tree_panel.queue_free()
		tree_panel = null
	if hud:
		hud.menu_open = false
		_back = show_pause


func start_game(mode: int) -> void:
	Game.begin_run()
	Game.mode = mode
	if not Net.active():
		Game.roll_random_map()
	get_tree().paused = false
	_run_over = false
	_rewards.clear()
	_clear_ui()
	_back = Callable()
	# The slow part runs in one go, so the loading screen must be drawn before it starts.
	var loading := _loading_screen()
	await get_tree().process_frame
	await get_tree().process_frame
	_net_go = false
	_new_world(mode)
	var current := world
	world.player_died.connect(_on_player_died)
	world.dawn_reached.connect(_on_dawn)
	world.fort_lost.connect(_on_fort_lost)
	world.astra_lost.connect(_on_astra_lost)
	hud = Hud.new()
	hud.theme = _theme
	hud.player = world.player
	world.player.command_target_requested.connect(show_command_map)
	hud.director = world.director
	hud.visible = false
	ui_layer.add_child(hud)
	_fill(hud)
	hud.pause_requested.connect(show_pause)
	hud.tree_requested.connect(toggle_tree)
	hud.map_requested.connect(open_map)
	hud.sandbox_requested.connect(show_sandbox_menu)
	# Nothing moves until the shaders are ready and the screen is showing the game.
	world.process_mode = Node.PROCESS_MODE_DISABLED
	await world.warm_up()
	if world != current or not is_instance_valid(world) or not is_instance_valid(loading):
		return
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	if Net.active():
		# Nobody starts until every phone has finished loading.
		Net.report_loaded()
		while not _net_go and world == current and Net.active():
			await get_tree().process_frame
		if world != current or not Net.active():
			return
	loading.queue_free()
	if Net.spectating:
		_start_spectating()
		return
	hud.visible = true
	_back = show_pause
	if mode == Game.Mode.SANDBOX:
		world.player.grant_all_points()
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Where the match is about to be played, painted across the screen, with its name, what to do
## there and a hint for it, and the class you are bringing. Shown while the world is built.
func _loading_screen() -> Control:
	var where := Places.of_match(Game.mode)
	var place: Dictionary = Places.ALL.get(where, {})
	var root := Control.new()
	root.name = "Loading"
	root.theme = _theme
	ui_layer.add_child(root)
	_fill(root)
	var vista := PlaceVista.new(where if where != "" else "village")
	vista.name = "Vista"
	root.add_child(vista)
	_fill(vista)
	# A darker band at the bottom, so the words read over any sky.
	var shade := TextureRect.new()
	shade.texture = load("res://assets/ui/menu_shade.png")
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.flip_h = true
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.modulate = Color(1, 1, 1, 0.85)
	root.add_child(shade)
	_fill(shade)
	if where in ["astravale", "endins"]: # the two places drawn by day: the words need a dark of their own
		shade.flip_h = false
		var low := Gradient.new()
		low.offsets = PackedFloat32Array([0.0, 0.4, 0.62, 1.0])
		low.colors = PackedColorArray([Color(0.02, 0.05, 0.12, 0.0), Color(0.02, 0.05, 0.12, 0.0), Color(0.02, 0.05, 0.12, 0.6), Color(0.02, 0.05, 0.12, 0.88)])
		var fade := GradientTexture2D.new()
		fade.gradient = low
		fade.fill_from = Vector2(0, 0)
		fade.fill_to = Vector2(0, 1)
		var band := TextureRect.new()
		band.texture = fade
		band.stretch_mode = TextureRect.STRETCH_SCALE
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(band)
		_fill(band)
	var margin := _screen_margin(64, 40)
	root.add_child(margin)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	var mode_word := "Sandbox"
	if Net.active():
		mode_word = Net.RULE_NAMES[Net.rules]
	elif Game.mode == Game.Mode.NIGHT:
		mode_word = "Conquest" if Game.conquest else "Survive the Night"
	elif Game.mode == Game.Mode.FORT:
		mode_word = "Defend the Fort"
	var caption := _label(mode_word, UiTheme.FS_LEAD, UiTheme.EMBER)
	caption.name = "Mode"
	box.add_child(caption)
	var title := _label(str(place.get("name", "Sandbox")), 64, UiTheme.BONE)
	title.name = "Place"
	title.add_theme_font_override("font", UiTheme.title_font())
	box.add_child(title)
	var goal := _label(str(place.get("goal", "Try any weapon, item or class you own.")), UiTheme.FS_HEAD, UiTheme.BONE)
	goal.name = "Goal"
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.custom_minimum_size.x = 900
	goal.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(goal)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	box.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var medal := IconView.new(ClassDefs.icon(Game.player_class), ClassDefs.color(Game.player_class), 72.0)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(medal)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	words.add_child(_label(str(ClassDefs.ALL[Game.player_class]["name"]), UiTheme.FS_HEAD, UiTheme.BONE))
	var hints: Array = place.get("tips", []).duplicate()
	if where in ["village", "fort", ""]:
		hints.append_array(TIPS)
	var tip := EffectText.label(str(hints[randi() % hints.size()]), UiTheme.FS_BODY, UiTheme.ASH)
	tip.name = "Tip"
	tip.custom_minimum_size.x = 760
	words.add_child(tip)
	row.add_child(_expand())
	var preparing := _label("Boarding" if Game.conquest and Game.mode == Game.Mode.NIGHT else "Preparing the night" if Game.mode != Game.Mode.SANDBOX else "Preparing the yard", UiTheme.FS_BODY, UiTheme.BONE)
	preparing.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(preparing)
	return root


func _modal(title: String) -> Control:
	var root := Control.new()
	root.theme = _theme
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	ui_layer.add_child(root)
	_fill(root)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.07, 0.6)
	root.add_child(shade)
	_fill(shade)
	var center := CenterContainer.new()
	root.add_child(center)
	_fill(center)
	var card := PanelContainer.new()
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size.x = 480
	card.add_child(box)
	var head := _body(title, UiTheme.FS_TITLE)
	head.add_theme_font_override("font", UiTheme.title_font())
	box.add_child(head)
	root.set_meta("box", box)
	panel = root
	return root


## A menu screen in the one layout every screen shares (UiScreen): the way back at the top left, the
## name of the screen beside it. Its metas: box (everything under the bar), top, right, back.
func _screen(title: String, on_back: Callable, line := "", back_text := "Back") -> Control:
	var root := Control.new()
	root.theme = _theme
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	ui_layer.add_child(root)
	_fill(root)
	var parts := UiScreen.frame(root, title, on_back, line, back_text)
	for key: String in parts:
		root.set_meta(key, parts[key])
	# A screen covers whatever it was opened over (the title menu, the HUD and the Pause card) and
	# gives it back when it closes.
	var under: Array[Control] = []
	for c in ui_layer.get_children():
		if c != root and c is Control and (c as Control).visible:
			under.append(c)
			(c as Control).visible = false
	root.tree_exiting.connect(func() -> void:
		for c: Control in under:
			if is_instance_valid(c) and not c.is_queued_for_deletion():
				c.visible = true)
	panel = root
	return root


## How many Doubloons you have, for the right end of a screen's bar.
func _purse() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Purse"
	row.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	row.add_child(_coin(40.0))
	var count := _label("%d" % Game.doubloons, UiTheme.FS_HEAD, UiTheme.BONE)
	count.add_theme_font_override("font", UiTheme.bold_font())
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(count)
	return row


## A setting with its name in a column of its own, so a page of them lines up.
## A setting's name in a column and, beside it, the place for its choices, which wrap onto more lines
## when there are more than the screen is wide (the Place row, with every map).
func _setting_row(box: Control, title: String) -> HFlowContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	box.add_child(row)
	var name_label := _soft(title, UiTheme.FS_BODY)
	name_label.custom_minimum_size.x = 150
	name_label.custom_minimum_size.y = UiTheme.BTN_SHORT
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(name_label)
	var choices := HFlowContainer.new()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("h_separation", UiTheme.GAP_SMALL)
	choices.add_theme_constant_override("v_separation", UiTheme.GAP_SMALL)
	row.add_child(choices)
	return choices


func show_pause() -> void:
	# Tapping pause again changes nothing.
	if _pause_root and is_instance_valid(_pause_root):
		return
	close_tree()
	if hud:
		hud.release_all()
		hud.menu_open = true
	# The others keep playing, so a shared night cannot stop for one player.
	get_tree().paused = not Net.active()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var root := _modal("The night goes on" if Net.active() else "Paused")
	_pause_root = root
	_back = _resume
	var box: VBoxContainer = root.get_meta("box")
	box.add_child(_button("Resume", _resume, Vector2(480, UiTheme.BTN_TALL), true))
	box.add_child(_button("Map", show_map, Vector2(480, UiTheme.BTN_TALL)))
	box.add_child(_button("Settings", func() -> void: show_settings(true), Vector2(480, UiTheme.BTN_TALL)))
	box.add_child(_button("Leave the game" if Net.active() else "Quit to menu", show_menu, Vector2(480, UiTheme.BTN_TALL)))


func show_map() -> void:
	var root := _screen("Map", func() -> void: _back.call(), str(Places.ALL.get(world.map_id, {}).get("name", "")))
	_back = func() -> void:
		root.queue_free()
		_back = _resume
	var map := _square_map(root.get_meta("box"))
	map.legend = true
	map.world = world
	var room := get_viewport().get_visible_rect().size
	if room.x > room.y * 1.55: # beside it, and the map still in the middle
		var fit := map.get_parent()
		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		fit.add_sibling(row)
		var key := Control.new()
		key.name = "MapKey"
		row.add_child(key)
		fit.reparent(row)
		var even := Control.new()
		row.add_child(even)
		map.key_face = key
		even.custom_minimum_size.x = key.custom_minimum_size.x


## The whole map, from the minimap (or M): as from the pause menu, and closing it goes straight back
## to the game.
func open_map() -> void:
	if world == null or hud == null or hud.menu_open or tree_panel:
		return
	show_pause()
	if _pause_root == null:
		return
	show_map()
	var close := _back
	_back = func() -> void:
		close.call()
		_resume()


## A map as big as the screen allows under its bar, and square.
func _square_map(box: VBoxContainer) -> MapPanel:
	var fit := AspectRatioContainer.new()
	fit.ratio = 1.0
	fit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(fit)
	var map := MapPanel.new()
	fit.add_child(map)
	return map


func _resume() -> void:
	if _pause_root and is_instance_valid(_pause_root):
		_pause_root.queue_free()
	_pause_root = null
	get_tree().paused = false
	if hud:
		hud.menu_open = false
	_back = show_pause
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_player_died() -> void:
	if Game.mode == Game.Mode.SANDBOX:
		# Nothing is at stake here: back on your feet in a moment.
		var here := world
		await get_tree().create_timer(1.5).timeout
		if world == here and is_instance_valid(world) and world.player.dead:
			world.player.respawn(world.player_start(0))
		return
	if _run_over:
		return
	_run_over = true
	close_tree()
	if hud:
		hud.release_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var seconds := world.director.elapsed
	var kills := world.player.kills
	var is_best := Game.mode == Game.Mode.NIGHT and Game.record_run(seconds, kills, false)
	var earned := Game.award_doubloons(seconds, kills, false, false) if Game.is_night() else 0
	var points_line := _board_line(seconds, kills, false) if Game.is_night() else ""
	var current := world
	await get_tree().create_timer(1.2).timeout
	if world != current or not is_inside_tree():
		return
	var pl := world.player
	var cause := "Slain by %s." % pl.hit_by if pl.hit_by != "" else "You fell."
	if pl.hit_by == "flames":
		cause = "Burned alive."
	elif pl.hit_by == "lightning":
		cause = "Struck by lightning."
	_end_screen("You fell", "%s\nSurvived %s as %s: %d kills, level %d.%s" % [cause, Game.clock(seconds), _character_name(pl), kills, pl.level, (" New best!" if is_best else "") + _earned_line(earned) + points_line])


func _on_dawn() -> void:
	if Net.active():
		if Net.is_host():
			var night := world
			# Let the sunrise and the burning zombies play first.
			await get_tree().create_timer(3.5).timeout
			if world == night and Net.is_host():
				Net.on_dawn_reached()
		return
	if _run_over:
		return
	_run_over = true
	Game.note_mists_win()
	Game.note_beyond_win()
	if world.last_light:
		Game.note_last_light()
	if world.map_id == "vael":
		Game.note_vael_night()
	close_tree()
	if hud:
		hud.release_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var kills := world.player.kills
	Game.record_run(Game.night_length(), kills, true)
	var earned := Game.award_doubloons(Game.night_length(), kills, true, false)
	var current := world
	var who := _character_name(world.player)
	var line := "%s survived the night" % who
	if world.last_light:
		line = "%s brought the Lantern Barge to the Isle of Lamps" % who
	elif world.astra_war:
		line = world.astra_war.land.took % [who, Game.clock(world.director.elapsed)]
	line += ": %d kills, level %d.%s" % [kills, world.player.level, _earned_line(earned)] # (once: it adds the rows too)
	# The Mists can run past ten minutes, until the Regent falls.
	line += _board_line(maxf(Game.night_length(), world.director.elapsed), kills, true)
	# Let the sunrise and the burning zombies play first.
	await get_tree().create_timer(3.5).timeout
	if world != current or not is_inside_tree():
		return
	_end_screen("The lighthouse burns!" if world.last_light else world.astra_war.land.taken if world.astra_war else "Dawn!", line)


## The Navy has gone home (AstraWar): what was taken, and what it was worth.
func _on_astra_lost() -> void:
	if _run_over:
		return
	_run_over = true
	close_tree()
	if hud:
		hud.release_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var seconds := world.director.elapsed
	var kills := world.player.kills
	var taken := world.astra_war.owned_count()
	var earned := Game.award_doubloons(seconds, kills, false, false)
	_end_screen("The Navy withdraws", "%s: %d regions were yours after %s, and you broke %d of its guardians.%s" % [world.astra_war.land.name, taken, Game.clock(seconds), kills, _earned_line(earned) + _board_line(seconds, kills, false)])


func _on_fort_lost() -> void:
	if _run_over:
		return
	_run_over = true
	close_tree()
	if hud:
		hud.release_all()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var seconds := world.director.elapsed
	var kills := world.player.kills
	var earned := Game.award_doubloons(seconds, kills, false, false)
	_end_screen("The %s has fallen" % world.fort.heart_name.to_lower(), "The fort held for %s, and you took %d with you.%s" % [Game.clock(seconds), kills, _earned_line(earned) + _board_line(seconds, kills, false)])


## What the match earned is listed under the end screen's words, each with its picture: doubloons
## with a doubloon, a class unlocked with its emblem, and the leaderboard points. Returns "" so it
## can stand where the words of the end screen are put together.
func _earned_line(earned: int) -> String:
	if earned > 0:
		_rewards.append({"coin": true, "text": "+%d Botti Doubloons" % earned})
	if Game.workshop.last_earned > 0 and Game.player_class == Magitech.ID:
		_rewards.append({"class": Magitech.ID, "text": "+%d Class Points for the Workshop" % Game.workshop.last_earned})
		Game.workshop.last_earned = 0
	elif Game.workshop.last_earned > 0:
		# The class's own points, and what they are for once there is a Workshop to spend them in.
		var gift := Magitech.legacy_of(Game.player_class)
		var name: String = ClassDefs.ALL[Game.player_class]["name"]
		_rewards.append({"class": Game.player_class, "text": "+%d %s Points" % [Game.workshop.last_earned, name]})
		if Game.workshop.can_buy(gift) and Game.owns_class(Magitech.ID):
			_rewards.append({"class": Magitech.ID, "text": "%s: its upgrade is ready for you in the Workshop" % name})
		Game.workshop.last_earned = 0
	for feat: String in Game.workshop.fresh:
		_rewards.append({"class": Magitech.ID, "text": "Feat: %s. Opened: %s" % [Magitech.title(feat), ", ".join(Magitech.gives(feat).map(func(id: String) -> String: return Magitech.title(id)))]})
	Game.workshop.fresh.clear()
	Game.note_game_finished()
	for id: String in Game.fresh_unlocks:
		_rewards.append({"class": id, "text": "%s unlocked!" % ClassDefs.ALL[id]["name"]})
	Game.fresh_unlocks.clear()
	for id: String in Game.fresh_specs:
		for cls: String in ClassDefs.ALL:
			for spec: Dictionary in AbilityData.tree(cls)["specs"]:
				if spec.get("earned", "") == id:
					_rewards.append({"spec": spec["id"], "color": spec["color"], "text": "%s unlocked!" % spec["name"]})
	Game.fresh_specs.clear()
	return ""


## The rows of what the match earned, under the end screen's words.
func _reward_rows(box: VBoxContainer) -> void:
	for i in _rewards.size():
		var reward: Dictionary = _rewards[i]
		var row := HBoxContainer.new()
		row.name = "Reward%d" % i
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		if reward.has("coin"):
			row.add_child(_coin(40.0))
		elif reward.has("class"):
			var id: String = reward["class"]
			var emblem := IconView.new(ClassDefs.icon(id), ClassDefs.color(id), 44.0)
			emblem.name = "ClassIcon"
			row.add_child(emblem)
		elif reward.has("spec"):
			var emblem := IconView.new("spec_%s" % reward["spec"], reward["color"], 44.0)
			emblem.name = "SpecIcon"
			row.add_child(emblem)
		else:
			var star := IconView.new("star", UiTheme.STEEL, 40.0)
			star.name = "PointsIcon"
			row.add_child(star)
		var words := _body(reward["text"], UiTheme.FS_LEAD)
		words.add_theme_font_override("font", UiTheme.bold_font())
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(words)
	_rewards.clear()


## Spectator Mode: the broadcast instead of the player's view and its controls.
func _start_spectating() -> void:
	hud.visible = false
	spectator = SpectatorView.new(world)
	spectator.theme = _theme
	ui_layer.add_child(spectator)
	_fill(spectator)
	spectator.leave_requested.connect(show_menu)
	_back = show_menu
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_net_over(title: String, line: String, reached_dawn: bool) -> void:
	if _run_over or world == null:
		return
	_run_over = true
	if Net.spectating:
		# Watching earns nothing: the result, and the way out.
		_back = show_menu
		_end_card(title, line, [["Menu", show_menu]])
		return
	var won := reached_dawn or Net.last_winner == Net.my_id() or world.land != null and world.land.won_by_me()
	if reached_dawn:
		Game.note_mists_win()
		if world.last_light:
			Game.note_last_light()
		if world.map_id == "vael":
			Game.note_vael_night()
	if won:
		Game.note_beyond_win()
	if not Net.pvp():
		var p := world.player
		var credit: int = p.support_counts[0] + p.support_counts[1] + p.support_counts[2]
		line += "\nSupport · %d assists · %d interrupts · %d saves" % p.support_counts
		if credit > 0:
			var id := p.spec_id if p.spec_id != "" else p.class_id
			var total := Game.award_support_mastery(id, credit)
			_rewards.append({"text": "+%d support mastery for %s (%d total)" % [credit, _character_name(p), total]})
	line += _earned_line(Game.award_doubloons(world.director.elapsed, world.player.kills, won, not Net.pvp() and Net.humans() > 1))
	line += _board_line(world.director.elapsed, world.player.kills, won)
	close_tree()
	if hud:
		hud.release_all()
		hud.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_back = show_menu
	_close_screens()
	if Net.is_host():
		_end_card(title, line, [["Back to the room", Net.return_to_room], ["Menu", show_menu]])
	else:
		_end_card(title, line + "\nYour host can take everyone back to the room for another night.", [["Menu", show_menu]])


## Everyone still here, back in the room the night began from.
func _return_to_room() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_run_over = false
	_clear_world()
	_clear_ui()
	_new_world(Game.Mode.MENU)
	Game.mode = Game.Mode.MENU
	Sfx.set_mood(0.0, 0.0)
	show_lobby()


func _on_net_left(reason: String) -> void:
	# Whoever is already reading the results can finish reading them.
	if _run_over and hud:
		return
	# From a game, back to the menu. From the Play Together screens, back to where this began.
	if hud:
		show_menu()
	elif panel:
		show_together()
	var root := _modal("Play Together")
	var box: VBoxContainer = root.get_meta("box")
	var l := _body(reason, UiTheme.FS_LEAD)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	box.add_child(_button("OK", func() -> void: root.queue_free(), Vector2(480, UiTheme.BTN_TALL), true))


# --- Play together -----------------------------------------------------------

## What you can ask for in the Sandbox. The world waits while this is open.
func show_sandbox_menu() -> void:
	if world == null or Game.mode != Game.Mode.SANDBOX or (_pause_root and is_instance_valid(_pause_root)):
		return
	if hud:
		hud.release_all()
		hud.menu_open = true
	get_tree().paused = true
	var root := _screen("Sandbox", _resume, "The world waits while you are here.", "Back to it")
	_pause_root = root
	_back = _resume
	var page := UiScreen.page(root.get_meta("box"))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	page.add_child(box)
	_section(box, "Bring in an enemy, a few steps in front of you", true)
	# Every enemy in the game no longer fits on one screen: the list scrolls, the rest stays put.
	var enemy_scroll := DragScroll.new()
	enemy_scroll.name = "SandboxEnemies"
	enemy_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(enemy_scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiTheme.GAP_SMALL)
	grid.add_theme_constant_override("v_separation", UiTheme.GAP_SMALL)
	enemy_scroll.add_child(grid)
	var enemies: Array = ["dummy"]
	# A War Wyvern's rider is only ever seated on one: it comes with the wyvern, not by itself.
	enemies.append_array(ZombieDefs.ALL.keys().filter(func(k: String) -> bool: return not ZombieDefs.ALL[k].get("carried", false)))
	for id: String in enemies:
		var chosen := id
		var b := _button(str(ZombieDefs.def_of(id)["name"]), func() -> void:
			world.sandbox_spawn(chosen), Vector2(0, UiTheme.BTN_SHORT))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		grid.add_child(b)
	var lower := HBoxContainer.new()
	lower.add_theme_constant_override("separation", 40)
	box.add_child(lower)
	var you := VBoxContainer.new()
	you.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	you.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	lower.add_child(you)
	_section(you, "You")
	var pl := world.player
	var safe := _toggle("Cannot be hurt", func() -> bool: return pl.guard_left > 100.0, func(on: bool) -> void: pl.guard_left = 9999.0 if on else 0.0)
	you.add_child(safe)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	you.add_child(row)
	for b: Button in [_button("New skill tree", func() -> void: start_game(Game.Mode.SANDBOX), Vector2(0, UiTheme.BTN)), _button("Clear enemies", func() -> void: world.sandbox_clear(), Vector2(0, UiTheme.BTN))]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	var place := VBoxContainer.new()
	place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	place.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	lower.add_child(place)
	_section(place, "Weather")
	place.add_child(_choices(["Clear", "Rain", "Storm", "Windy"], world.weather.kind, 380.0, func(i: int) -> void: world.weather.set_kind(i)))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	place.add_child(foot)
	for b: Button in [_button("Change class", func() -> void: show_class_picker(Game.Mode.SANDBOX), Vector2(0, UiTheme.BTN)), _button("Quit to menu", show_menu, Vector2(0, UiTheme.BTN))]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(b)


## The four ways to play together, and what each one needs.
func show_together(tab := -1) -> void:
	if tab >= 0:
		_together_tab = clampi(tab, 0, TOGETHER_TABS.size() - 1)
	_clear_ui()
	_back = show_menu
	var root := _screen("Play Together", show_menu, "Up to four phones, nearby or online.")
	# Who you play as is shown, not changed, here: the name is changed in Settings.
	var right: HBoxContainer = root.get_meta("right")
	var playing := _soft("Playing as", UiTheme.FS_BODY)
	playing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_child(playing)
	var who := _label(Game.player_name, UiTheme.FS_LEAD, UiTheme.BONE)
	who.name = "PlayingAs"
	who.add_theme_font_override("font", UiTheme.bold_font())
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_child(who)
	UiScreen.tabs(root.get_meta("box"), TOGETHER_TABS, _together_tab, func(i: int) -> void: show_together(i))
	var page := UiScreen.page(root.get_meta("box"))
	var scroll := DragScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", UiTheme.GAP)
	scroll.add_child(box)
	# What this way needs on the left; starting a game on the right, the same on every tab.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UiTheme.GAP)
	box.add_child(top)
	var about := _body(["Everyone on the same Wi-Fi network.", "Over the internet, from almost any network, mobile data included."][_together_tab], UiTheme.FS_LEAD)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(about)
	if _together_tab == ONLINE_TAB:
		if EpicNet.available():
			top.add_child(_button("Start a game", _start_online, Vector2(280, UiTheme.BTN_TALL), true))
	else:
		top.add_child(_button("Start a game", func() -> void:
			var problem := Net.host_game()
			if problem == OK:
				show_lobby()
			else:
				_on_net_left("Could not start a game here (%d)." % problem), Vector2(280, UiTheme.BTN_TALL), true))
	match _together_tab:
		0:
			_nearby_games(box, root)
		ONLINE_TAB:
			_online_tab(box)


func _nearby_games(box: VBoxContainer, root: Control) -> void:
	_section(box, "Games nearby")
	var rooms := VBoxContainer.new()
	rooms.custom_minimum_size.y = 80
	rooms.add_theme_constant_override("separation", 6)
	box.add_child(rooms)
	var fill := func() -> void:
		if not is_instance_valid(rooms):
			return
		for c in rooms.get_children():
			c.queue_free()
		var open := Net.rooms.keys().filter(func(a: String) -> bool: return not Net.rooms[a].get("live", false))
		var live := Net.rooms.keys().filter(func(a: String) -> bool: return Net.rooms[a].get("watchable", false))
		if open.is_empty():
			rooms.add_child(_body("Looking...", UiTheme.FS_BODY))
		for address: String in open:
			var info: Dictionary = Net.rooms[address]
			rooms.add_child(_button("%s's game: %s, %d of %d players" % [info["name"], Net.RULE_NAMES[int(info["rules"])], info["players"], Net.MAX_PLAYERS], func() -> void: _join(address), Vector2(0, UiTheme.BTN)))
		if not live.is_empty():
			_section(rooms, "Matches to watch")
		for address: String in live:
			rooms.add_child(_live_row(Net.rooms[address], func() -> void: _watch(address)))
	Net.rooms_changed.connect(fill)
	# The screen shows at once; the search (which reaches into the phone's Wi-Fi settings and opens a
	# socket, and can take a moment) starts just after it is on screen.
	var searching := [false]
	root.tree_exiting.connect(func() -> void:
		Net.rooms_changed.disconnect(fill)
		if searching[0]:
			Net.stop_search())
	fill.call()
	# Held weakly: the screen may be gone (another tab) before the timer fires.
	var screen: WeakRef = weakref(root)
	get_tree().create_timer(0.05).timeout.connect(func() -> void:
		var still := screen.get_ref() as Control
		if still and still.is_inside_tree() and not searching[0]:
			searching[0] = true
			Net.start_search())
	var manual := HBoxContainer.new()
	manual.add_theme_constant_override("separation", 10)
	box.add_child(manual)
	var by := _soft("Join by address", UiTheme.FS_BODY)
	by.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	manual.add_child(by)
	var address_edit := LineEdit.new()
	address_edit.placeholder_text = _example_address()
	address_edit.custom_minimum_size = Vector2(400, UiTheme.BTN)
	# Number keyboards on Android allow a single dot, and an address has three.
	address_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	manual.add_child(address_edit)
	manual.add_child(_button("Join", func() -> void:
		if address_edit.text.strip_edges() != "":
			_join(address_edit.text.strip_edges()), Vector2(140, UiTheme.BTN)))


func _online_tab(box: VBoxContainer) -> void:
	if not EpicNet.available():
		var missing := _body("This build has no online play.", UiTheme.FS_BODY)
		missing.add_theme_color_override("font_color", UiTheme.EMBER)
		box.add_child(missing)
		return
	# Whether the game you start shows in everyone's list, or is found only with its code.
	var kind := HBoxContainer.new()
	kind.add_theme_constant_override("separation", 8)
	box.add_child(kind)
	var new_game := _soft("New game", UiTheme.FS_BODY)
	new_game.custom_minimum_size.x = 150
	new_game.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kind.add_child(new_game)
	kind.add_child(_choice("Public", func() -> void:
		_start_listed = true
		show_together(ONLINE_TAB), Vector2(150, UiTheme.BTN_SHORT), _start_listed))
	kind.add_child(_choice("Private", func() -> void:
		_start_listed = false
		show_together(ONLINE_TAB), Vector2(150, UiTheme.BTN_SHORT), not _start_listed))
	var says := _soft("Anyone can find it in the list below, or join with its code." if _start_listed else "Only friends with its code can join.", UiTheme.FS_SMALL)
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kind.add_child(says)
	var join := HBoxContainer.new()
	join.add_theme_constant_override("separation", 10)
	box.add_child(join)
	var code_title := _soft("Room code", UiTheme.FS_BODY)
	code_title.custom_minimum_size.x = 150
	code_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	join.add_child(code_title)
	var code_edit := LineEdit.new()
	code_edit.placeholder_text = "ABC234"
	code_edit.max_length = EpicNet.USER_ID_LENGTH
	code_edit.custom_minimum_size = Vector2(260, UiTheme.BTN)
	join.add_child(code_edit)
	join.add_child(_button("Join", func() -> void:
		if code_edit.text.strip_edges() != "":
			_join_online(code_edit.text), Vector2(140, UiTheme.BTN)))
	# A private match under way can be watched by whoever has its code.
	var watch_code := _button("Watch", func() -> void:
		if code_edit.text.strip_edges() != "":
			_watch_online(code_edit.text), Vector2(140, UiTheme.BTN))
	watch_code.name = "WatchByCode"
	join.add_child(watch_code)
	_public_games(box)


## Games other people started as public, waiting for players. Looked up again every few seconds.
func _public_games(box: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var title := VBoxContainer.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_section(title, "Public games")
	head.add_child(title)
	head.add_child(_button("Refresh", func() -> void: Net.look_for_rooms(), Vector2(150, UiTheme.BTN_SHORT)))
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", UiTheme.GAP_SMALL)
	box.add_child(rows)
	var fill := func() -> void:
		if not is_instance_valid(rows):
			return
		for c in rows.get_children():
			rows.remove_child(c)
			c.queue_free()
		var waiting := Net.public_rooms.filter(func(room: Dictionary) -> bool: return room.get("waiting", true))
		var live := Net.public_rooms.filter(func(room: Dictionary) -> bool: return room.get("live", false))
		if waiting.is_empty():
			var empty := "Looking..." if Net.looking_up else ("Could not look: %s" % Net.lookup_problem if Net.lookup_problem != "" else "No public games right now. Start one, or join a friend's with a code.")
			var l := _soft(empty, UiTheme.FS_BODY)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rows.add_child(l)
		for room: Dictionary in waiting:
			rows.add_child(_public_room_row(room))
		if not live.is_empty():
			_section(rows, "Matches to watch")
		for room: Dictionary in live:
			var host := str(room["host"])
			rows.add_child(_live_row(room, func() -> void: _watch_online(host)))
	Net.public_rooms_changed.connect(fill)
	var timer := Timer.new()
	timer.wait_time = 6.0
	timer.autostart = true
	timer.timeout.connect(func() -> void: Net.look_for_rooms())
	box.add_child(timer)
	box.tree_exiting.connect(func() -> void:
		if Net.public_rooms_changed.is_connected(fill):
			Net.public_rooms_changed.disconnect(fill))
	fill.call()
	Net.look_for_rooms()


func _public_room_row(room: Dictionary) -> Button:
	var map_name: String = "a random place" if str(room["map"]) == "random" else Game.MAPS.get(str(room["map"]), {}).get("name", "")
	var rules: String = Net.RULE_NAMES[clampi(int(room["rules"]), 0, Net.RULE_NAMES.size() - 1)]
	var what := rules if int(room["rules"]) != Net.Rules.COOP or map_name == "" else "%s, %s" % [rules, map_name]
	var b := _button("%s's game: %s. %d of %d players" % [room["name"], what, int(room["players"]), Net.MAX_PLAYERS], func() -> void: _join_online(str(room["host"])), Vector2(0, UiTheme.BTN))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


func _online_wait() -> void:
	_clear_ui()
	var root := _modal("Play Together")
	var box: VBoxContainer = root.get_meta("box")
	box.custom_minimum_size.x = 600
	box.add_child(_body("Connecting...", UiTheme.FS_HEAD))


func _start_online() -> void:
	_online_wait()
	var problem := await Net.host_online(_start_listed)
	if problem != "":
		_on_online_failed(problem)
	else:
		show_lobby()


func _join_online(code: String) -> void:
	_online_wait()
	var problem := await Net.join_online(code)
	if problem != "":
		_on_online_failed(problem)
	else:
		show_lobby()


func _on_online_failed(problem: String) -> void:
	show_together(ONLINE_TAB)
	_on_net_left(problem)


## An example from this phone's own network, since a game on the same Wi-Fi will share the start of it.
func _example_address() -> String:
	var mine := Net.local_addresses()
	if mine.is_empty():
		return "192.168.1.20"
	return mine[0].substr(0, mine[0].rfind(".") + 1) + "20"


func _join(address: String) -> void:
	if Net.join_game(address) == OK:
		show_lobby()
	else:
		_on_net_left("That address does not look right.")


## A match under way, in a list: who hosts it, what and where, how many watch, and the way in.
func _live_row(room: Dictionary, watch: Callable) -> Button:
	var map_id := str(room.get("map", ""))
	var place: String = Places.ALL.get(map_id, {}).get("name", "") if map_id != "" else ""
	var rules: String = Net.RULE_NAMES[clampi(int(room["rules"]), 0, Net.RULE_NAMES.size() - 1)]
	var what := rules if place == "" else "%s, %s" % [rules, place]
	var b := _button("Watch %s's match: %s. %d watching" % [room["name"], what, int(room.get("watchers", 0))], watch, Vector2(0, UiTheme.BTN))
	b.name = "WatchRow"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_color", SPECTATE_RED.lightened(0.35))
	return b


func _watch(address: String) -> void:
	if Net.watch_game(address) == OK:
		_watch_wait()
	else:
		_on_net_left("That address does not look right.")


func _watch_online(code: String) -> void:
	_online_wait()
	var problem := await Net.watch_online(code)
	if problem != "":
		_on_online_failed(problem)
	else:
		_watch_wait()


## Joining a match to watch it: a moment while the host says yes and the world is built.
func _watch_wait() -> void:
	_clear_ui()
	_back = func() -> void:
		Net.leave()
		show_together()
	var root := _modal("Spectator Mode")
	var box: VBoxContainer = root.get_meta("box")
	box.custom_minimum_size.x = 600
	box.add_child(_body("Joining the match to watch it...", UiTheme.FS_HEAD))
	box.add_child(_button("Cancel", func() -> void:
		Net.leave()
		show_together(), Vector2(240, UiTheme.BTN)))


## Who is here, and what the game will be.
func show_lobby() -> void:
	_clear_ui()
	_back = _leave_lobby
	var root := _screen("Game room", _leave_lobby, "", "Leave")
	var box: VBoxContainer = root.get_meta("box")
	var page := UiScreen.page(box)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", UiTheme.GAP)
	page.add_child(inside)
	var scroll := DragScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inside.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	# Start and Leave stay in reach below the scrolling part, however long the room gets.
	var foot := HBoxContainer.new()
	foot.name = "LobbyFoot"
	foot.add_theme_constant_override("separation", UiTheme.GAP)
	inside.add_child(foot)
	body.set_meta("foot", foot)
	var refresh := func() -> void: _fill_lobby(body)
	Net.lobby_changed.connect(refresh)
	root.tree_exiting.connect(func() -> void: Net.lobby_changed.disconnect(refresh))
	refresh.call()


func _leave_lobby() -> void:
	Net.leave()
	show_together()


func _fill_lobby(body: VBoxContainer) -> void:
	if not is_instance_valid(body):
		return
	var foot: HBoxContainer = body.get_meta("foot")
	for holder: Node in [body, foot]:
		for c in holder.get_children():
			# This can run from inside one of these buttons' own press.
			holder.remove_child(c)
			c.queue_free()
	if Net.is_client() and not Net.roster.has(Net.my_id()):
		body.add_child(_body("Connecting...", UiTheme.FS_HEAD))
		return
	if Net.is_host():
		if Net.way == Net.Way.ONLINE:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			body.add_child(row)
			var shown := _body("Room code: %s" % Net.room_code, UiTheme.FS_HEAD if Net.room_problem == "" else UiTheme.FS_BODY)
			shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(shown)
			row.add_child(_button("Copy", func() -> void: DisplayServer.clipboard_set(Net.room_code), Vector2(120, UiTheme.BTN_SHORT)))
			row.add_child(_choice("Public", func() -> void: Net.set_listed(true), Vector2(130, UiTheme.BTN_SHORT), Net.room_listed))
			row.add_child(_choice("Private", func() -> void: Net.set_listed(false), Vector2(130, UiTheme.BTN_SHORT), not Net.room_listed))
			if Net.room_problem != "":
				var why := _soft("%s This longer code still works: copy it and send it to your friends." % Net.room_problem, UiTheme.FS_BODY)
				why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				body.add_child(why)
		else:
			var where := Net.local_addresses()
			body.add_child(_body("Your address, if someone needs it: %s" % (where[0] if not where.is_empty() else "no Wi-Fi?"), UiTheme.FS_BODY))
		# Each setting of the night on its own line, its name in a column, its choices beside it.
		var kinds := _setting_row(body, "Game")
		for r in Net.RULE_NAMES.size():
			var pick := r
			kinds.add_child(_choice(Net.RULE_NAMES[r], func() -> void: Net.set_rules(pick), Vector2(210, UiTheme.BTN_SHORT), Net.rules == r))
		var maps := _setting_row(body, "Place")
		if Net.rules == Net.Rules.FORT:
			for id: String in Game.FORT_MAPS:
				var chosen_fort := id
				maps.add_child(_choice(Game.FORT_MAPS[id]["name"], func() -> void: Net.set_fort_map(chosen_fort), Vector2(210, UiTheme.BTN_SHORT), Net.fort_map == id and not Net.map_random))
		elif Net.rules == Net.Rules.CONQUEST:
			for id: String in Game.CONQUEST_MAPS:
				var chosen_land := id
				maps.add_child(_choice(Game.CONQUEST_MAPS[id]["name"], func() -> void: Net.set_conquest_map(chosen_land), Vector2(210, UiTheme.BTN_SHORT), Net.conquest_map == id))
		elif Net.rules == Net.Rules.PUPPETS:
			for id: String in Game.PUPPET_MAPS:
				maps.add_child(_choice(Game.PUPPET_MAPS[id]["name"], func() -> void: pass, Vector2(210, UiTheme.BTN_SHORT), true))
		else:
			for id: String in Game.MAPS:
				if Net.pvp() and id not in Game.VERSUS_MAPS:
					continue
				var chosen_map := id
				maps.add_child(_choice(Game.MAPS[id]["name"], func() -> void: Net.set_night_map(chosen_map), Vector2(210, UiTheme.BTN_SHORT), Net.night_map == id and not Net.map_random))
		var dice := _choice("Random", func() -> void: Net.set_map_random(), Vector2(150, UiTheme.BTN_SHORT), Net.map_random)
		dice.name = "RandomMap"
		dice.visible = Net.rules not in [Net.Rules.CONQUEST, Net.Rules.PUPPETS]
		maps.add_child(dice)
		var levels := _setting_row(body, "Difficulty")
		for d in 3:
			var level := d
			levels.add_child(_choice(["Easy", "Normal", "Hard"][d], func() -> void: Net.set_difficulty(level), Vector2(150, UiTheme.BTN_SHORT), Net.difficulty == d))
		var bots_row := _setting_row(body, "Bots")
		for n in Net.MAX_PLAYERS - Net.humans() + 1:
			var wanted := n
			bots_row.add_child(_choice(str(n), func() -> void: Net.set_bots(wanted), Vector2(72, UiTheme.BTN_SHORT), Net.bot_count() == n))
		var watch_row := _setting_row(body, "Spectators")
		var allow := _choice("Allowed", func() -> void: Net.set_allow_spectators(true), Vector2(150, UiTheme.BTN_SHORT), Net.allow_spectators)
		allow.name = "AllowSpectators"
		watch_row.add_child(allow)
		var refuse := _choice("Not allowed", func() -> void: Net.set_allow_spectators(false), Vector2(180, UiTheme.BTN_SHORT), not Net.allow_spectators)
		refuse.name = "RefuseSpectators"
		watch_row.add_child(refuse)
		var watch_says := _soft("Up to %d more can watch once it starts." % Net.MAX_SPECTATORS if Net.allow_spectators else "Nobody can watch this match.", UiTheme.FS_SMALL)
		watch_says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		watch_row.add_child(watch_says)
	else:
		body.add_child(_body("Game: %s, %s. The host starts when everyone is ready." % [Net.RULE_NAMES[Net.rules], ["Easy", "Normal", "Hard"][Net.difficulty]], UiTheme.FS_BODY))
	if Net.rules == Net.Rules.FFA:
		body.add_child(_soft("Three lives each, and a deadly fog closes in. The last one standing wins.", UiTheme.FS_BODY))
	elif Net.rules == Net.Rules.PUPPETS:
		var how := _soft("One of you, at random, becomes the Puppeteer. The rest cut the three knots that hold up the cross, then bring them down.", UiTheme.FS_BODY)
		how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(how)
	if not Net.can_start():
		var need := "All vs All needs someone to fight." if Net.rules == Net.Rules.FFA else "The Puppeteer needs somebody to play with." if Net.rules == Net.Rules.PUPPETS else "Teams needs a player or bot on each side."
		if Net.is_host():
			need += " Wait for a friend or add a bot."
		var why := _soft(need, UiTheme.FS_BODY)
		why.add_theme_color_override("font_color", UiTheme.EMBER)
		body.add_child(why)
	# Who is in the room on the left, the class you play on the right.
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	body.add_child(split)
	var people := VBoxContainer.new()
	people.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	people.add_theme_constant_override("separation", 6)
	split.add_child(people)
	people.add_child(_soft("In the room", UiTheme.FS_BODY))
	var ids: Array = Net.roster.keys()
	ids.sort()
	for peer: int in ids:
		people.add_child(_lobby_person(peer))
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 6)
	split.add_child(side)
	side.add_child(_soft("Your class", UiTheme.FS_BODY))
	var classes := GridContainer.new()
	classes.name = "LobbyClasses"
	classes.columns = 4
	classes.add_theme_constant_override("h_separation", 8)
	classes.add_theme_constant_override("v_separation", 8)
	side.add_child(classes)
	var mine := str(Net.roster[Net.my_id()]["class"])
	for id: String in ClassDefs.available():
		var pick := id
		classes.add_child(_class_tile(id, mine == id, Net.class_slot_available(id, Net.my_id()), func() -> void: Net.set_my_class(pick)))
	if Net.rules == Net.Rules.TEAMS:
		foot.add_child(_button("Change team", Net.switch_team, Vector2(240, UiTheme.BTN)))
	foot.add_child(_expand())
	if Net.is_host():
		var go := _button("Set sail" if Net.rules == Net.Rules.CONQUEST else "Raise the curtain" if Net.rules == Net.Rules.PUPPETS else "Start the night", Net.start_match, Vector2(360, UiTheme.BTN_TALL), true)
		go.disabled = not Net.can_start()
		foot.add_child(go)


## One person in the room: the emblem of their class, their name, the class and, in Teams, their side.
func _lobby_person(peer: int) -> PanelContainer:
	var info: Dictionary = Net.roster[peer]
	var cls := str(info["class"])
	var card := PanelContainer.new()
	var me := peer == Net.my_id()
	card.add_theme_stylebox_override("panel", UiTheme.flat(Color(UiTheme.EMBER, 0.12) if me else Color(UiTheme.DUSK, 0.7), Color(UiTheme.EMBER, 0.55) if me else Color.TRANSPARENT, 8, 8.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(IconView.new(ClassDefs.icon(cls), ClassDefs.color(cls), 54.0))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var who := _body(str(info["name"]) + (" (you)" if me else ""), UiTheme.FS_LEAD)
	who.add_theme_font_override("font", UiTheme.bold_font())
	UiTheme.keep_whole(who, UiTheme.FS_LEAD)
	words.add_child(who)
	var as_class := _soft(str(ClassDefs.ALL[cls]["name"]), UiTheme.FS_SMALL)
	as_class.add_theme_color_override("font_color", ClassDefs.color(cls).lightened(0.35))
	words.add_child(as_class)
	if Net.rules == Net.Rules.TEAMS:
		var team := _body("Team %s" % ("Gold" if int(info["team"]) == 0 else "Blue"), UiTheme.FS_BODY)
		team.add_theme_color_override("font_color", Net.team_colour(int(info["team"])))
		team.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(team)
	return card


## A class to pick in the room: its emblem over its name, lit when it is yours. A class that cannot be
## taken (a second Commander) is faded and says why.
func _class_tile(id: String, chosen: bool, can: bool, action: Callable) -> Button:
	var col := ClassDefs.color(id)
	var b := _button(String(ClassDefs.ALL[id]["name"]).get_slice(" ", 0), action, Vector2(128, 112))
	b.name = "Class_" + id
	b.add_theme_font_size_override("font_size", UiTheme.FS_SMALL)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# The name sits under the emblem: the top of the button is left for it.
	var look := {
		"normal": UiTheme.flat(Color(UiTheme.DUSK, 0.9), UiTheme.STEEL, 10, 8.0),
		"hover": UiTheme.flat(Color(UiTheme.DUSK.lightened(0.08), 0.95), col.lightened(0.2), 10, 8.0),
		"pressed": UiTheme.flat(Color(UiTheme.DUSK.darkened(0.2), 0.95), col, 10, 8.0),
		"disabled": UiTheme.flat(Color(UiTheme.DUSK, 0.45), Color.TRANSPARENT, 10, 8.0),
	}
	if chosen:
		for state: String in ["normal", "hover", "pressed"]:
			look[state] = UiTheme.flat(Color(UiTheme.EMBER, 0.22), UiTheme.EMBER, 10, 8.0, 3)
	for state: String in look:
		var box: StyleBoxFlat = look[state]
		box.content_margin_top = 70.0
		box.content_margin_bottom = 6.0
		b.add_theme_stylebox_override(state, box)
	b.add_theme_color_override("font_color", UiTheme.EMBER if chosen else UiTheme.BONE)
	b.add_theme_color_override("font_hover_color", UiTheme.EMBER if chosen else UiTheme.BONE)
	var emblem := IconView.new(ClassDefs.icon(id), col, 58.0)
	emblem.dim = not can
	emblem.position = Vector2(35, 9)
	b.add_child(emblem)
	b.disabled = not can
	b.tooltip_text = "Only one Commander per match" if not can else ""
	return b


func _character_name(pl: Player) -> String:
	if pl.spec_id != "":
		return String(pl.spec_def()["name"])
	return String(pl.class_def()["name"])


## Whatever was open over the night (the Map, Settings, the Pause card) goes when the night ends,
## so the end of it is never shown on top of a screen left open.
func _close_screens() -> void:
	for c in ui_layer.get_children():
		if c != hud and not c.is_queued_for_deletion():
			c.queue_free()
	_pause_root = null


func _end_screen(title: String, line: String) -> void:
	if hud:
		hud.menu_open = true # touches now belong to these buttons, not the character behind them
	_back = show_menu
	_close_screens()
	_end_card(title, line, [["Play again", func() -> void: start_game(Game.mode)], ["Change class", func() -> void: show_class_picker(Game.mode)], ["Menu", show_menu]])


## What a match came to: its words and what it earned, which scroll if they are more than the screen can hold, and
## under them, always in sight, what to do next (the first is the main one).
func _end_card(title: String, line: String, doors: Array) -> void:
	var root := _modal(title)
	var box: VBoxContainer = root.get_meta("box")
	box.custom_minimum_size.x = 760
	var list := FitScroll.new()
	list.name = "Summary"
	list.beside = 60.0 + UiTheme.FS_TITLE * 1.5 + UiTheme.BTN_TALL + 24.0 + 40.0 # the card's edges, its title, its buttons, the gaps, and air
	var said := VBoxContainer.new()
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.add_theme_constant_override("separation", 10)
	list.add_child(said)
	var l := _body(line, UiTheme.FS_LEAD)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.add_child(l)
	_reward_rows(said)
	box.add_child(list)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for i in doors.size():
		var b := _button(doors[i][0], doors[i][1], Vector2(0, UiTheme.BTN_TALL), i == 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		if hud and hud.visible and not get_tree().paused and not _run_over:
			show_pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and _back.is_valid():
		_back.call()


func show_command_map() -> void:
	if world == null or world.player.dead or hud.menu_open:
		return
	hud.release_all()
	hud.menu_open = true
	world.player.input_fire = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var root := _screen("Artillery target", func() -> void: _back.call(), "The circle (%d m radius) starts on you: call it there, or tap the map to move it. Impact in %d seconds; %d-second barrage, %d-second fires." % [int(CommanderKit.BARRAGE_RADIUS), int(CommanderKit.BARRAGE_DELAY), int(CommanderKit.BARRAGE_TIME), int(CommanderKit.FIRE_TIME)], "Cancel")
	var close := func() -> void:
		root.queue_free()
		if hud:
			hud.menu_open = false
		_back = show_pause
		if not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var map := _square_map(root.get_meta("box"))
	map.targeting = true
	map.world = world
	map.selected_spot = world.player.global_position
	var confirm := _button("Call barrage", func() -> void:
		if world == null or world.player.dead:
			close.call()
			return
		world.player.command_target = map.selected_spot
		world.player.command_target_ready = true
		close.call()
		world.player.use_art(), Vector2(260, UiTheme.BTN), true)
	confirm.name = "CallBarrage"
	(root.get_meta("right") as Control).add_child(confirm)
	_back = close


# --- Your name and the leaderboard -------------------------------------------

## The game itself asks for a name. Tests and capture scenes that host this menu ask for one only
## when they mean to.
func _asks_for_name() -> bool:
	var scene := get_tree().current_scene
	return scene == null or scene == self


## Your display name: shown to others in games together and on the leaderboard. Names are unique.
## When `required`, there is no way out but choosing one.
func show_name_prompt(required: bool, after := Callable()) -> void:
	var root := _modal("Choose your name" if required else "Your name")
	var box: VBoxContainer = root.get_meta("box")
	box.custom_minimum_size.x = 640
	var was_back := _back
	var close := func() -> void:
		root.queue_free()
		_back = was_back
		if after.is_valid():
			after.call()
		elif Game.mode == Game.Mode.MENU:
			show_menu()
	if not required:
		_back = close
	var line := "Other players see this name in games together and on the leaderboard. Each name belongs to one player."
	if Board.name_state == Board.NameState.TAKEN:
		line = ("\"%s\" isn't allowed on the leaderboard. Choose another name." if Board.taken_blocked else "Someone else took \"%s\" while you were offline. Choose another name.") % Board.taken_name
	var about := _soft(line, UiTheme.FS_BODY)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(about)
	var edit := LineEdit.new()
	edit.text = Game.player_name if Board.name_state != Board.NameState.TAKEN else ""
	edit.placeholder_text = "3 to 16 letters"
	edit.max_length = Board.NAME_MAX
	edit.custom_minimum_size = Vector2(640, 64)
	edit.add_theme_font_size_override("font_size", UiTheme.FS_HEAD)
	edit.select_all_on_focus = true
	box.add_child(edit)
	var problem := _body("", UiTheme.FS_BODY)
	problem.add_theme_color_override("font_color", UiTheme.EMBER)
	problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(problem)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var save := _button("Save", func() -> void: pass, Vector2(0, UiTheme.BTN), true)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var choose := func() -> void:
		if save.disabled:
			return
		save.disabled = true
		save.text = "Checking…"
		problem.text = ""
		var answer: String = await Board.choose_name(edit.text)
		if not is_instance_valid(root):
			return
		save.disabled = false
		save.text = "Save"
		if answer == "":
			close.call()
		else:
			problem.text = answer
			edit.grab_focus()
	save.pressed.connect(choose)
	edit.text_submitted.connect(func(_t: String) -> void: choose.call())
	edit.text_changed.connect(func(t: String) -> void: problem.text = Board.name_problem(t) if t.strip_edges() != "" else "")
	if not required:
		row.add_child(_button("Cancel", close, Vector2(180, UiTheme.BTN)))
	row.add_child(save)
	edit.grab_focus.call_deferred()


## This match's points for the leaderboard, as a line for the end screen.
func _board_line(seconds: float, kills: int, won: bool) -> String:
	if Game.mode == Game.Mode.SANDBOX or world == null or world.player == null:
		return ""
	var mode := "fort" if Game.mode == Game.Mode.FORT else "night"
	if Net.active():
		mode = {Net.Rules.COOP: "coop", Net.Rules.FFA: "ffa", Net.Rules.TEAMS: "teams", Net.Rules.FORT: "fort", Net.Rules.PUPPETS: "teams"}.get(Net.rules, "coop")
	var map := Game.current_map()
	var difficulty: int = Net.difficulty if Net.active() else Game.difficulty
	var points := Board.record_match(seconds, kills, won, mode, map, world.player.class_id, world.player.spec_id, difficulty)
	_rewards.append({"points": true, "text": "+%d leaderboard points" % points})
	return ""


var _rewards: Array[Dictionary] = [] # what the match earned, for the end screen
var _prizes_checked := -1e9


## Weekly prizes: collected quietly when the menu opens, and announced when there is one.
func _collect_prizes() -> void:
	if not Board.configured() or Board.registered == "" or Time.get_ticks_msec() - _prizes_checked < 5 * 60 * 1000.0:
		return
	_prizes_checked = Time.get_ticks_msec()
	var won: Array = await Board.collect_prizes()
	if won.is_empty() or not is_instance_valid(panel) or Game.mode != Game.Mode.MENU:
		return
	var root := _modal("A leaderboard prize")
	var box: VBoxContainer = root.get_meta("box")
	for reward: Dictionary in won:
		var place: String = ["first", "second", "third"][clampi(int(reward.get("rank", 1)) - 1, 0, 2)]
		var start := Time.get_datetime_dict_from_unix_time(int(reward.get("week", 0)) * 7 * 86400 + 4 * 86400)
		var l := _body("You finished %s in the week of %d %s. +%d doubloons." % [place, start["day"], ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][int(start["month"]) - 1], int(reward.get("doubloons", 0))], UiTheme.FS_LEAD)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 560
		box.add_child(l)
	var close := func() -> void:
		root.queue_free()
		show_menu()
	box.add_child(_button("Close", close, Vector2(480, UiTheme.BTN_TALL), true))


var _board_period := "all" # "all", "week" or "mine"
var _board_kind := "all"


## The leaderboard: the top 50 of all time or of this week, on every match or one kind of match,
## and your own last matches.
func show_leaderboard(period := "", kind := "") -> void:
	if period != "":
		_board_period = period
	if kind != "":
		_board_kind = kind
	_clear_ui()
	_back = show_menu
	var root := _screen("Leaderboard", show_menu, "Points from every finished night, the best of each player.")
	var box: VBoxContainer = root.get_meta("box")
	var periods := [["all", "All time"], ["week", "This week"], ["mine", "Your matches"]]
	UiScreen.tabs(box, periods.map(func(t: Array) -> String: return t[1]), periods.map(func(t: Array) -> String: return t[0]).find(_board_period), func(i: int) -> void: show_leaderboard(periods[i][0]))
	# Which matches count: every one, or one kind. Chosen in the same way, a row below.
	if _board_period != "mine":
		var ids: Array = Board.BOARDS.keys()
		var kinds := UiScreen.tabs(box, ids.map(func(id: String) -> String: return Board.BOARDS[id]), ids.find(_board_kind), func(i: int) -> void: show_leaderboard("", ids[i]))
		kinds.name = "BoardKinds"
	var note := _soft("", UiTheme.FS_SMALL)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var page := UiScreen.page(box)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 4)
	page.add_child(inside)
	if _board_period == "mine":
		inside.add_child(_history_row("When", "Match", "Played as", "Kills", "Result", "Points", true))
	else:
		inside.add_child(_board_row("#", "Player", "Points", "Most played", UiTheme.ASH, true))
	var scroll := DragScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	var mine := _body("", UiTheme.FS_BODY)
	mine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mine.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inside.add_child(mine)
	(root.get_meta("right") as Control).add_child(_button("Refresh", func() -> void: _fill_leaderboard(list, note, mine, true), Vector2(150, UiTheme.BTN)))
	panel = root
	_fill_leaderboard(list, note, mine, false)


func _fill_leaderboard(list: VBoxContainer, note: Label, mine: Label, fresh: bool) -> void:
	for c in list.get_children():
		c.queue_free()
	var period := _board_period
	var kind := _board_kind
	mine.text = ""
	note.text = ""
	if not Board.configured():
		list.add_child(_soft("This version of the game has no leaderboard.", UiTheme.FS_BODY))
		return
	var asking := _soft("Asking the leaderboard…", UiTheme.FS_BODY)
	list.add_child(asking)
	if period == "mine":
		note.text = "Your last 30 matches on the leaderboard, newest first."
		var got: Dictionary = await Board.history()
		if not is_instance_valid(list) or _board_period != period:
			return
		asking.queue_free()
		if not got["ok"]:
			list.add_child(_board_problem(got["error"]))
		elif got["matches"].is_empty():
			list.add_child(_soft("No matches yet. Finish a match outside the Sandbox and it shows here.", UiTheme.FS_BODY))
		for m: Dictionary in got.get("matches", []):
			var played := _match_word(str(m.get("mode", "")), str(m.get("map", "")))
			var as_class := Board.class_label(str(m.get("class", "")), str(m.get("spec", "")))
			var result := ("Won" if m.get("outcome", "") == "won" else "Lost") + ", " + Game.clock(float(m.get("seconds", 0)))
			list.add_child(_history_row(_ago(int(m.get("at", 0))), played, as_class, str(int(m.get("kills", 0))), result, str(int(m.get("points", 0))), false))
		_note_pending(mine)
		return
	var result: Dictionary = await Board.fetch(period, fresh, kind)
	if not is_instance_valid(list) or _board_period != period or _board_kind != kind:
		return
	asking.queue_free()
	var what: String = "every match" if kind == "all" else {"night": "Survive the Night in the Village and the Valleys of Mesenlla", "mists": "nights in the Mists, alone or together", "fort": "Defend the Fort, Mist Bastion and Thalys", "coop": "Co-op nights in the Village and the Valleys of Mesenlla", "versus": "All vs All and Teams"}[kind]
	note.text = ("Points from %s, since the leaderboard began." if period == "all" else "Points from %s since Monday 00:00 UTC.") % what
	if not result["ok"]:
		list.add_child(_board_problem(result["error"]))
	else:
		var entries: Array = result["entries"]
		if entries.is_empty():
			list.add_child(_soft("No one has scored here yet%s. Finish a match to be the first." % (" this week" if period == "week" else ""), UiTheme.FS_BODY))
		for e: Dictionary in entries:
			var me_row := str(e.get("name", "")) == Game.player_name and Board.registered != ""
			var rank := int(e.get("rank", 0))
			var col: Color = [UiTheme.EMBER, Color(0.66, 0.76, 0.92), Color(0.8, 0.55, 0.35)][rank - 1] if rank >= 1 and rank <= 3 else UiTheme.BONE
			var row := _board_row(str(rank), str(e.get("name", "")), str(int(e.get("points", 0))), Board.class_label(str(e.get("class", "")), str(e.get("spec", ""))), col, false)
			_board_badge(row, str(e.get("class", "")), str(e.get("spec", "")))
			if me_row:
				var mark := UiTheme.flat(Color(UiTheme.EMBER, 0.18), Color(UiTheme.EMBER, 0.6), 6, 4.0)
				row.add_theme_stylebox_override("panel", mark)
			list.add_child(row)
		if period == "week" and int(result.get("week_end", 0)) > 0:
			var left := int(result["week_end"]) - int(Time.get_unix_time_from_system())
			note.text += " A new week starts in %s." % _span(left)
			var prizes: Array = result.get("prizes", [])
			if prizes.size() == 3 and kind == "all":
				note.text += " The top three of the week win %d, %d and %d doubloons." % [int(prizes[0]), int(prizes[1]), int(prizes[2])]
	_note_pending(mine)


func _board_problem(error: String) -> Label:
	var why := "Can't reach the leaderboard. Check your connection and try again."
	if error == "wrong_board":
		why = "The leaderboard answered for another version of the game, so it was ignored."
	var l := _soft(why, UiTheme.FS_BODY)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _note_pending(mine: Label) -> void:
	if not Board.pending.is_empty():
		mine.text += ("  " if mine.text != "" else "") + ("%d of your matches haven't been sent yet." % Board.pending.size() if Board.pending.size() > 1 else "One of your matches hasn't been sent yet.")


static func _map_word(map: String) -> String:
	return {"village": "Village", "mists": "Mists", "fort": "Fort", "mesenlla": "Mesenlla", "bastion": "Mist Bastion", "vael": "Port Vael", "lantern_road": "Port Vael", "fontanova": "Fontanova", "thalys": "Thalys", "selvaria": "Selvaria", "campanara": "Campanara", "astravale": "Astravale", "gelmar": "Gelmar", "rodamon": "Rodamón", "alhora": "Alhora", "endins": "Endins", "titella": "Titella"}.get(map, map.capitalize())


## "Night · Mists", "Co-op · Village", "All vs All · Village"; the Fort is its own map, so just "Fort",
## and Mist Bastion "Fort · Mist Bastion".
static func _match_word(mode: String, map: String) -> String:
	var word: String = {"night": "Night", "coop": "Co-op", "fort": "Fort", "ffa": "All vs All", "teams": "Teams"}.get(mode, mode.capitalize())
	if Game.CONQUEST_MAPS.has(map) and mode == "night":
		word = "Conquest"
	return word if map == "fort" or map == "" else word + " · " + _map_word(map)


## "Just now", "12 min ago", "3 h ago", "2 days ago", then the date.
static func _ago(unix: int) -> String:
	var s := int(Time.get_unix_time_from_system()) - unix
	if s < 90:
		return "Just now"
	if s < 3600:
		return "%d min ago" % (s / 60)
	if s < 86400:
		return "%d h ago" % (s / 3600)
	if s < 7 * 86400:
		return "%d days ago" % (s / 86400) if s >= 2 * 86400 else "1 day ago"
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%d %s" % [d["day"], ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][int(d["month"]) - 1]]


func _history_row(when: String, played: String, as_class: String, kills: String, result: String, points: String, header: bool) -> PanelContainer:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UiTheme.flat(Color(0, 0, 0, 0), Color.TRANSPARENT, 6, 4.0))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	row.add_child(line)
	var size := UiTheme.FS_SMALL if header else UiTheme.FS_BODY
	var cells: Array = [[when, 150.0, HORIZONTAL_ALIGNMENT_LEFT], [played, 200.0, HORIZONTAL_ALIGNMENT_LEFT], [as_class, 0.0, HORIZONTAL_ALIGNMENT_LEFT],
		[kills, 80.0, HORIZONTAL_ALIGNMENT_RIGHT], [result, 170.0, HORIZONTAL_ALIGNMENT_LEFT], [points, 90.0, HORIZONTAL_ALIGNMENT_RIGHT]]
	for i in cells.size():
		var cell: Array = cells[i]
		var l := _body(str(cell[0]), size)
		l.horizontal_alignment = cell[2]
		UiTheme.keep_whole(l, size)
		l.add_theme_color_override("font_color", UiTheme.ASH if header or i == 0 else UiTheme.BONE)
		if i == 2:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			l.custom_minimum_size.x = cell[1]
		if not header and i == 5:
			l.add_theme_font_override("font", UiTheme.bold_font())
			l.add_theme_color_override("font_color", UiTheme.EMBER)
		line.add_child(l)
	return row


## "2 days 5 hours", "3 hours 10 minutes", "12 minutes".
static func _span(seconds: int) -> String:
	seconds = maxi(seconds, 60)
	var days := seconds / 86400
	var hours := (seconds % 86400) / 3600
	var minutes := (seconds % 3600) / 60
	var plural := func(n: int, word: String) -> String: return {"day": "1 day", "hour": "1 hour", "minute": "1 minute"}[word] if n == 1 else {"day": "%d days", "hour": "%d hours", "minute": "%d minutes"}[word] % n
	if days > 0:
		return "%s, %s" % [plural.call(days, "day"), plural.call(hours, "hour")]
	if hours > 0:
		return "%s, %s" % [plural.call(hours, "hour"), plural.call(minutes, "minute")]
	return plural.call(minutes, "minute")


## The emblem of what a player plays most, in front of its name: the profession's when there is
## one, else the class's.
func _board_badge(row: PanelContainer, cls: String, spec: String) -> void:
	if not ClassDefs.ALL.has(cls):
		return
	var line: HBoxContainer = row.get_child(0)
	var icon := ClassDefs.icon(cls)
	if spec != "" and Icons.exists("spec_" + spec):
		icon = "spec_" + spec
	var badge := IconView.new(icon, ClassDefs.color(cls), 38.0)
	badge.name = "Played"
	line.add_child(badge)
	line.move_child(badge, line.get_child_count() - 2)


func _board_row(rank: String, who: String, points: String, played: String, col: Color, header: bool) -> PanelContainer:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UiTheme.flat(Color(0, 0, 0, 0), Color.TRANSPARENT, 6, 4.0))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	row.add_child(line)
	var size := UiTheme.FS_SMALL if header else UiTheme.FS_LEAD
	var cells: Array = [[rank, 64.0, HORIZONTAL_ALIGNMENT_RIGHT], [who, 300.0, HORIZONTAL_ALIGNMENT_LEFT], [points, 140.0, HORIZONTAL_ALIGNMENT_RIGHT], [played, 0.0, HORIZONTAL_ALIGNMENT_LEFT]]
	for i in cells.size():
		var cell: Array = cells[i]
		var l := _body(str(cell[0]), size)
		l.horizontal_alignment = cell[2]
		UiTheme.keep_whole(l, size)
		l.add_theme_color_override("font_color", UiTheme.ASH if header else (col if i < 2 else UiTheme.BONE))
		if i == 3:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if not header:
				l.add_theme_color_override("font_color", UiTheme.ASH)
		else:
			l.custom_minimum_size.x = cell[1]
		if not header and i == 1:
			l.add_theme_font_override("font", UiTheme.bold_font())
		line.add_child(l)
	return row
