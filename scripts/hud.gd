class_name Hud
extends Control
## Touch HUD. It reads raw multi-touch itself, because normal UI buttons only follow
## one finger, and a shooter needs to move, aim and attack at the same time.

signal pause_requested
signal tree_requested
signal sandbox_requested
signal command_map_requested
signal map_requested

const UNLINKED := Color(1.0, 0.5, 0.34) # the beacon button, when a beacon planted now would link to nothing
const JOY_R := 88.0
const KI_COLOUR := Color(1.0, 0.78, 0.28)
const COL_BG := Color(0.05, 0.05, 0.07, 0.72)
const COL_LINE := Color(1, 1, 1, 0.7)
const COL_FIRE := Color(0.62, 0.13, 0.09, 0.8)
const COL_ACCENT := Color(1.0, 0.78, 0.3)
# The HUD's own text scale: a few sizes, each for one kind of thing.
const HUD_CLOCK := 32 # the time left
const HUD_TEXT := 20 # names, chips, the weapon you hold
const HUD_SMALL := 17 # numbers on bars and icons, labels under buttons
const HUD_TOAST := 28 # a word for what just happened, in the middle
const CHIP_H := 30.0
const BACKING := Color(0.04, 0.05, 0.08, 0.55) # behind anything that sits on the world
## Dropping a weapon takes a held press, so a thumb passing over the button never throws one away.
const DROP_HOLD := 0.5

var player: Player
var director: Director
var font: Font
var title: Font
var _glass: Texture2D
var _ring: Texture2D
var menu_open := false

var _buttons := {}
var _fingers := {} # finger index -> role
var _joy_origin := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _joy_finger := -1
var _pad := 24.0
var _crosshair: Texture2D
var _status_bottom := 110.0
var _centre_y := 64.0 # how far down the middle column (clock, chips, stance, Fort) has got this frame
var _backing := UiTheme.flat(BACKING, Color.TRANSPARENT, 12, 0.0)
var _track := UiTheme.flat(Color(UiTheme.NIGHT, 0.72), Color.TRANSPARENT, 5, 0.0)
var _fill := UiTheme.flat(Color.WHITE, Color.TRANSPARENT, 5, 0.0)
var _capsule := UiTheme.flat(Color(UiTheme.NIGHT, 0.6), Color.TRANSPARENT, 10, 0.0)
var _capsule_soft := UiTheme.flat(BACKING, Color.TRANSPARENT, 15, 0.0)
var _was_dead := false
## The overlay is three sheets, because to draw it all sixty times a second was a third of what a frame cost
## (LL-129): this one, each frame, for what is pinned to the world or flashes; `_panel` over it, for who you are, the
## chips, what you carry and the buttons, a few times a second and at once when one of them changes; and `_over`, for
## the words across the middle, only while there are any. Everything here is drawn with `pen`: the sheet being drawn.
var pen: CanvasItem
var _panel: Control
var _signs_on: Control # its icons and its words lie on sheets of their own over it, like after like: drawn as they came,
var _words_on: Control # box, icon, word, box, each took the graphics chip a call to itself, some seventy a frame
var _signs: Array[Array] = [] # [texture, where, colour], or [null, the icon's square, the badge's name]
var _words := {} # [size, outline] -> [[text, place, colour]]
var _over: Control
const PANEL_FPS := 12.0
const LIVELY_FPS := 30.0 # while something on it pulses
var _panel_left := 0.0
var _panel_marks := [] # what it showed: a change is drawn at once
var _lively := false
var _words_shown := false
var minimap: MapPanel # the land round you, top right; a tap (or M) opens the whole map
const MINI_SIDE := 168.0
## Buttons that act when the finger lifts, still on them (Mario, 14 Dec 2026): the menus, the minimap and
## the tap-to-toggle ones. A thumb that lands on one and slides away looks around instead, and nothing
## opens. Fighting buttons (attack, jump, the arts) still act the moment they are touched.
const ON_RELEASE := ["pause", "tree", "sandbox", "switch", "zoom", "take", "horse", "leap", "broadside", "land"]
const SLIDE_OFF := 1.35 # of a button's reach: a finger further than this has left it
var _taps := {} # finger -> where it went down, for a button that acts on release
var _drop_held := 0.0 # how long the drop button has been held, or -1 once it has dropped


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _ready() -> void:
	font = UiTheme.bold_font()
	title = UiTheme.title_font()
	_crosshair = load("res://assets/sprites/crosshair.png")
	_glass = load("res://assets/ui/glass.png")
	_ring = load("res://assets/ui/ring.png")
	pen = self
	_panel = _sheet("Panel", _draw_panel)
	_signs_on = _sheet("Signs", _draw_signs)
	_words_on = _sheet("Words", _draw_words)
	_over = _sheet("Over", _draw_over)
	minimap = MapPanel.new()
	minimap.name = "Minimap"
	minimap.follow = true
	add_child(minimap)
	resized.connect(_layout)
	_layout()


func _sheet(called: String, draws: Callable) -> Control:
	var c := Control.new()
	c.name = called
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(func() -> void:
		pen = c
		draws.call()
		pen = self)
	add_child(c)
	return c


func _safe_margin() -> float:
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or safe.size.x <= 0:
		return 24.0
	var px := maxi(safe.position.x, win.x - safe.end.x)
	return clampf(float(px) * size.x / float(win.x), 0.0, 90.0) + 22.0


func _layout() -> void:
	var s := size
	_pad = _safe_margin()
	var right := s.x - _pad
	var bottom := s.y - 24.0
	_buttons = {
		"fire": {"pos": Vector2(right - 96, bottom - 118), "r": 96.0},
		"jump": {"pos": Vector2(right - 62, bottom - 276), "r": 52.0},
		"bayonet": {"pos": Vector2(right - 248, bottom - 92), "r": 52.0},
		"switch": {"pos": Vector2(right - 248, bottom - 92), "r": 52.0},
		"zoom": {"pos": Vector2(right - 208, bottom - 260), "r": 50.0},
		# Up with the menu buttons, away from the thumb's fighting buttons.
		"drop": {"pos": Vector2(right - (316 if Game.mode == Game.Mode.SANDBOX else 228), 46), "r": 38.0},
		"take": {"pos": Vector2(s.x * 0.5, s.y * 0.68), "r": 62.0},
		"pause": {"pos": Vector2(right - 28, 46), "r": 32.0},
		"tree": {"pos": Vector2(right - 124, 52), "r": 46.0},
		"sandbox": {"pos": Vector2(right - 228, 46), "r": 38.0},
		"horse": {"pos": Vector2(right - 372, bottom - 130), "r": 58.0},
		# Campanara: over the side of an airship, under a canopy. Up and apart from every fighting button,
		# left of the minimap (the class's abilities keep their places while you ride).
		"leap": {"pos": Vector2(right - 300, bottom - 392), "r": 58.0},
		"broadside": {"pos": Vector2(right - 300, bottom - 392), "r": 50.0}, # Astravale's Observatory
		"land": {"pos": Vector2(right - 300, bottom - 392), "r": 58.0}, # what a land has to do here (LandRule.button)
		"burst": {"pos": Vector2(right - 372, bottom - 110), "r": 60.0},
		"art": {"pos": Vector2(right - 352, bottom - 260), "r": 56.0},
		# A path's own ability beside the class's (the Bandit's Steal, Nightfall or Dagger Fan).
		"path_art": {"pos": Vector2(right - 470, bottom - 190), "r": 52.0},
		# The Puppeteer's five, in place of a class's (Puppeteer.IDS).
		"pull_zip": {"pos": Vector2(right - 196, bottom - 268), "r": 60.0},
		"pull_troupe": {"pos": Vector2(right - 262, bottom - 118), "r": 58.0},
		"pull_tangle": {"pos": Vector2(right - 390, bottom - 76), "r": 52.0},
		"pull_swap": {"pos": Vector2(right - 390, bottom - 206), "r": 52.0},
		"pull_scene": {"pos": Vector2(right - 326, bottom - 332), "r": 54.0},
	}
	# Under the menu buttons and the skill tree's label, clear of the jump and zoom buttons below it.
	const MINI_TOP := 132.0
	var side := minf(MINI_SIDE, (bottom - 328.0) - MINI_TOP - 8.0)
	minimap.position = Vector2(right + 4.0 - side, MINI_TOP)
	minimap.size = Vector2(side, side)


## Whether this phone's player can leap from the airship they ride: aboard one of the Armada's (not the
## merchant ship, which brings you in and sets you ashore itself), off its ladder.
func _can_leap() -> bool:
	if player.world and player.world.astra_war:
		return not player.dead and player.world.astra_war.may_leap(player)
	var war := player.world.campana_war if player.world else null
	return war != null and player.aboard >= 0 and not player.dead and player.deck_climb <= 0.0 \
		and (war.merchant == null or player.aboard != war.merchant.index)


## Up into a saddle, or down from one.
func _can_ride() -> bool:
	return player.horse_ready() or player.is_riding() or player.ride_behind != 0 or player.can_board()


func _button_visible(id: String) -> bool:
	if player == null:
		return false
	if id.begins_with("pull_"):
		return player.strings != null and not player.dead
	if player.strings and id not in ["fire", "jump", "pause"]:
		return false
	match id:
		"take":
			return player.nearby_weapon != null
		"zoom":
			return player.weapon_def().has("zoom_fov")
		"bayonet":
			return player.weapon_id() == "musket"
		"switch":
			return player.slots[0] != null and player.slots[1] != null
		"drop":
			return player.can_drop_weapon()
		"horse":
			return player.aboard < 0 and (player.has_mount() or _can_ride())
		"leap":
			return _can_leap()
		"broadside":
			return player.world != null and player.world.astra_war != null and player.world.astra_war.has("guns") and player.world.astra_war.phase == AstraWar.Phase.WAR
		"land":
			var works: Variant = _works()
			return not player.dead and works != null and not (works.button(player) as Array).is_empty()
		"burst":
			return player.has_burst()
		"art":
			return player.has_art()
		"path_art":
			return player.has_path_art()
		"sandbox":
			return Game.mode == Game.Mode.SANDBOX
	return true


## What the button beside the minimap belongs to: the land's own rule, or the war for it. Both answer to the same names.
func _works() -> Variant:
	if player == null or player.world == null:
		return null
	return player.world.land if player.world.land else player.world.astra_war


func _input(event: InputEvent) -> void:
	# A finger lifted always counts, whatever happened while it was down.
	if event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed:
		var touch := event as InputEventScreenTouch
		if touch.canceled:
			release_all() # the phone took the touches away, and numbers any finger still down anew
		else:
			_touch_up(touch.index, get_tree().paused or menu_open or not visible, touch.position)
		return
	if player == null or get_tree().paused or menu_open or not visible:
		return
	if event is InputEventScreenTouch:
		var again := event as InputEventScreenTouch
		if again.long_press:
			return # not a new finger: Godot 4.8 says "down" twice of one that has rested half a second (LL-153)
		if _fingers.has(again.index):
			_touch_up(again.index, true) # its release was lost: it lets go of what it held first
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_M:
		map_requested.emit()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and AstraHud.choosing(player):
		var pick := (event as InputEventKey).keycode - KEY_1
		if pick >= 0 and pick < 3:
			player.world.astra_war.vote(player.world.astra_war.land.landfall[pick])
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_B and _button_visible("broadside"):
		player.world.astra_war.call_broadside(player)
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == (KEY_N if player.world.astra_war else KEY_B) and _button_visible("land"):
		_works().press(player)
	if event is InputEventKey and (event as InputEventKey).pressed and player.world.last_light and not player.world.last_light.offer.is_empty():
		var k := (event as InputEventKey).keycode - KEY_1
		if k >= 0 and k < player.world.last_light.offer.size():
			player.world.last_light.choose(player.world.last_light.offer[k])
			return
	if player.dead:
		# Fallen: the menu buttons, or a tap anywhere else to watch the next player, when the finger lifts.
		if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
			var at: Vector2 = (event as InputEventScreenTouch).position
			var id := "watch"
			for b: String in ["pause", "tree"]:
				if _on_button(b, at, 1.12):
					id = b
			_fingers[(event as InputEventScreenTouch).index] = "tap:" + id
			_taps[(event as InputEventScreenTouch).index] = at
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		_touch_down(t.index, t.position)
	elif event is InputEventScreenDrag:
		_touch_drag(event as InputEventScreenDrag)


func _touch_down(index: int, at: Vector2) -> void:
	if minimap.visible and Rect2(minimap.position, minimap.size).has_point(at):
		_fingers[index] = "tap:map"
		_taps[index] = at
		return
	for i in _boon_cards.size():
		if _boon_cards[i].has_point(at) and (player.world.astra_war or player.world.last_light and i < player.world.last_light.offer.size()):
			_fingers[index] = "tap:boon%d" % i
			_taps[index] = at
			return
	if brief_card.has_point(at) and not _fingers.values().has("tap:brief"):
		_fingers[index] = "tap:brief"
		_taps[index] = at
		return
	var best := ""
	var best_d := INF
	for id: String in _buttons:
		if not _button_visible(id):
			continue
		var b: Dictionary = _buttons[id]
		var d := at.distance_to(b["pos"])
		if d < float(b["r"]) * 1.12 and d < best_d:
			best = id
			best_d = d
	if best != "":
		_fingers[index] = best
		if best in ON_RELEASE:
			_fingers[index] = "tap:" + best
			_taps[index] = at
			return
		if best.begins_with("pull_"):
			player.pull(best)
			_fingers[index] = "look" # (the thumb goes on looking round)
			return
		match best:
			"fire": player.input_fire = true
			"jump": player.input_jump = true
			"drop": _drop_held = 0.0
			"bayonet": player.use_bayonet()
			"burst": player.use_burst()
			"path_art": player.use_path_art()
			"art":
				if player.press_art_button():
					_fingers[index] = "aim_art"
		return
	if at.x < size.x * 0.42 and _joy_finger < 0:
		_joy_finger = index
		_joy_origin = at
		_joy_pos = at
		_fingers[index] = "joy"
		player.input_move = Vector2.ZERO
	else:
		_fingers[index] = "look"


func _touch_up(index: int, canceled := false, at := Vector2.INF) -> void:
	var role: String = _fingers.get(index, "")
	_fingers.erase(index)
	var down: Variant = _taps.get(index)
	_taps.erase(index)
	if role.begins_with("tap:"):
		var id := role.trim_prefix("tap:")
		if not canceled and down != null and _still_on(id, at if at != Vector2.INF else down):
			_tap(id)
		return
	if role == "joy":
		_joy_finger = -1
		player.input_move = Vector2.ZERO
	elif role == "fire":
		player.input_fire = false
	elif role == "aim_art":
		if canceled:
			player.cancel_art_aim()
		else:
			player.art_release()


func _touch_drag(e: InputEventScreenDrag) -> void:
	var role: String = _fingers.get(e.index, "")
	if role.begins_with("tap:") and not _still_on(role.trim_prefix("tap:"), e.position):
		# Slid off the button it landed on: it will not act, and the thumb looks around instead.
		_fingers[e.index] = "look"
		_taps.erase(e.index)
		role = "look"
	match role:
		"joy":
			var off := e.position - _joy_origin
			if off.length() > JOY_R:
				# The base follows the thumb, so running never hits an edge.
				_joy_origin = e.position - off.limit_length(JOY_R)
				off = e.position - _joy_origin
			_joy_pos = e.position
			player.input_move = (off / JOY_R).limit_length(1.0)
		"look", "fire", "art", "aim_art":
			# Aiming also works while a thumb holds ATTACK.
			player.apply_look(e.relative.x, e.relative.y)


## Whether a finger at `at` is still on what it went down on (ON_RELEASE).
func _still_on(id: String, at: Vector2) -> bool:
	if at == Vector2.INF:
		return false
	if id == "map":
		return Rect2(minimap.position, minimap.size).grow(12.0).has_point(at)
	if id.begins_with("boon"):
		var i := int(id.trim_prefix("boon"))
		return i < _boon_cards.size() and _boon_cards[i].grow(12.0).has_point(at)
	if id == "brief":
		return brief_card.grow(12.0).has_point(at)
	if id == "watch":
		return true
	return _on_button(id, at, SLIDE_OFF)


func _on_button(id: String, at: Vector2, reach: float) -> bool:
	return _buttons.has(id) and at.distance_to(_buttons[id]["pos"]) < float(_buttons[id]["r"]) * reach


## A button that acts on release, released on it.
func _tap(id: String) -> void:
	if player == null:
		return
	match id:
		"map": map_requested.emit()
		"brief": close_brief()
		"pause": pause_requested.emit()
		"tree": tree_requested.emit()
		"sandbox": sandbox_requested.emit()
		"watch":
			if Net.in_game and player.dead:
				Net.watch_next()
		"switch": player.switch_weapon()
		"zoom": player.toggle_zoom()
		"take": player.take_nearby_weapon()
		"leap":
			if _can_leap():
				(player.world.campana_war if player.world.campana_war else player.world.astra_war).leave(player, true) # over the side, the canopy opening (Campanara)
		"land":
			_works().press(player)
		"broadside":
			player.world.astra_war.call_broadside(player)
		"horse":
			if player.ride_behind != 0:
				player.leave_horse()
			elif player.is_riding():
				player.dismount()
			elif player.horse_ready():
				player.mount()
			elif player.can_board():
				player.board()
			else:
				var more := player.horses_needed() - player.horse_progress
				player.say("%d more kill" % more if more == 1 else "%d more kills" % more)
		_:
			if id.begins_with("boon"):
				var i := int(id.trim_prefix("boon"))
				if AstraHud.choosing(player):
					player.world.astra_war.vote(player.world.astra_war.land.landfall[clampi(i, 0, 2)])
				var ll := player.world.last_light
				if ll and i < ll.offer.size():
					ll.choose(ll.offer[i])


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all() # a finger lifted while the game is not in front is never reported


func release_all() -> void:
	_taps.clear()
	_fingers.clear()
	_joy_finger = -1
	if player:
		player.input_move = Vector2.ZERO
		player.input_fire = false
		player.cancel_art_aim()


func _process(delta: float) -> void:
	if player and player.dead != _was_dead:
		_was_dead = player.dead
		release_all()
	if minimap:
		minimap.world = player.world if player else null
		minimap.visible = player != null and not player.dead and minimap.size.x > 60.0
	if player and _fingers.values().has("drop") and _drop_held >= 0.0:
		_drop_held += delta
		if _drop_held >= DROP_HOLD:
			_drop_held = -1.0
			if player.can_drop_weapon():
				player.drop_current_weapon()
	queue_redraw()
	if player == null:
		return
	_panel_left -= delta
	var marks := [ceili(player.hp), player.level, player.waiting(), player.arrows, player.weapon_id(), player.nearby_weapon, player.powers.size(), player.kills, player.dead, _fingers.hash(), size]
	if _panel_left <= 0.0 or marks != _panel_marks or not _panel.visible:
		_panel_marks = marks
		_panel_left = 1.0 / (LIVELY_FPS if _lively else PANEL_FPS)
		_panel.queue_redraw()
	var words := player.toast_time > 0.0 or player.support_left > 0.0 or (director != null and (director.boss_card_time > 0.0 or director.banner_time > 0.0))
	if words or _words_shown:
		_words_shown = words
		_over.queue_redraw()


## A boss of Beyond the Mists entering: the screen's edges take its colour, a band darkens across the
## upper third, its name comes in large and closing up letter by letter in its colour and glow, the
## line under it, and every stroke of its bells flashes the glow and the band's edges.
static func draw_boss_card(ci: CanvasItem, title: Font, s: Vector2, kind: String, t: float, left: float, room := -1.0) -> void:
	var wide := (room if room > 0.0 else s.x) - 80.0 # what its words may fill, in the middle of the screen
	var card: Dictionary = Director.BOSS_CARDS[kind]
	var col: Color = card["color"]
	var glow: Color = card["glow"]
	var a := clampf(t / 0.35, 0.0, 1.0) * clampf(left / 1.0, 0.0, 1.0)
	var strike := 0.0
	for at: float in card["strikes"]:
		if t >= at:
			strike = maxf(strike, exp(-(t - at) * 4.0))
	# The edges of the screen in its colour, swelling with each bell.
	var edge := Color(glow, (0.22 + strike * 0.25) * a)
	for i in 6:
		var k := float(i) / 6.0
		var inset := 6.0 + k * 70.0
		Ink.rect(ci, Rect2(Vector2.ZERO, s).grow(-inset), Color(edge, edge.a * (1.0 - k) * 0.35), false, 14.0)
	# The band.
	var mid := s.y * 0.3
	var band_h := 170.0
	var clear := Color(0.02, 0.02, 0.05, 0.0)
	var dark := Color(0.02, 0.02, 0.05, 0.62 * a)
	var top_y := mid - band_h * 0.5
	Ink.polygon(ci, PackedVector2Array([Vector2(0, top_y), Vector2(s.x, top_y), Vector2(s.x, mid), Vector2(0, mid)]), PackedColorArray([clear, clear, dark, dark]))
	Ink.polygon(ci, PackedVector2Array([Vector2(0, mid), Vector2(s.x, mid), Vector2(s.x, mid + band_h * 0.5), Vector2(0, mid + band_h * 0.5)]), PackedColorArray([dark, dark, clear, clear]))
	var reach := s.x * 0.5 * clampf(t / 0.6, 0.0, 1.0)
	for y_line: float in [mid - band_h * 0.42, mid + band_h * 0.42]:
		ci.draw_line(Vector2(s.x * 0.5 - reach, y_line), Vector2(s.x * 0.5 + reach, y_line), Color(col, (0.55 + strike * 0.45) * a), 2.0 + strike * 2.0, true)
	# The name, its letters closing up as it arrives.
	var name_text := Lingo.say(str(card["name"])).to_upper()
	var fs := 76
	var spread := 26.0 * (1.0 - clampf(t / 0.9, 0.0, 1.0))
	var plain_w := title.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var full_w := plain_w + spread * float(name_text.length() - 1)
	if full_w > wide:
		fs = maxi(28, int(fs * wide / full_w))
		plain_w = title.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		full_w = plain_w + spread * float(name_text.length() - 1)
	var x := s.x * 0.5 - full_w * 0.5
	var base_y := mid + fs * 0.18
	for i in name_text.length():
		var ch := name_text[i]
		var at := Vector2(x, base_y)
		ci.draw_string_outline(title, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, 22, Color(glow, (0.35 + strike * 0.4) * a))
		ci.draw_string_outline(title, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, 8, Color(0, 0, 0, 0.75 * a))
		ci.draw_string(title, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, Color(col.lerp(Color.WHITE, strike * 0.35), a))
		x += title.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + spread
	var line_a := a * clampf((t - 0.5) / 0.5, 0.0, 1.0)
	var line := Lingo.say(card["line"])
	var lfs := 32
	var lw := title.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs).x
	if lw > wide:
		lfs = maxi(18, int(lfs * wide / lw))
		lw = title.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs).x
	var lat := Vector2(s.x * 0.5 - lw * 0.5, mid + band_h * 0.34)
	ci.draw_string_outline(title, lat, line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, lfs, 6, Color(0, 0, 0, 0.7 * line_a))
	ci.draw_string(title, lat, line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, lfs, Color(UiTheme.BONE, line_a))
	# What it says as it comes, under the band, after its bells have begun.
	var words := Lingo.say(ZombieDefs.ALL.get(kind, {}).get("first_words", ""))
	if words == "":
		return
	var quote := "\u201c%s\u201d" % words
	var quote_a := a * clampf((t - 1.4) / 0.6, 0.0, 1.0)
	var qfs := 34
	var qw := title.get_string_size(quote, HORIZONTAL_ALIGNMENT_LEFT, -1, qfs).x
	if qw > wide:
		qfs = maxi(18, int(qfs * wide / qw))
		qw = title.get_string_size(quote, HORIZONTAL_ALIGNMENT_LEFT, -1, qfs).x
	var qat := Vector2(s.x * 0.5 - qw * 0.5, mid + band_h * 0.5 + qfs * 1.3)
	ci.draw_rect(Rect2(qat.x - 24.0, qat.y - qfs * 1.05, qw + 48.0, qfs * 1.55), Color(0.02, 0.02, 0.05, 0.5 * quote_a))
	ci.draw_string_outline(title, qat, quote, HORIZONTAL_ALIGNMENT_LEFT, -1.0, qfs, 6, Color(0, 0, 0, 0.75 * quote_a))
	ci.draw_string(title, qat, quote, HORIZONTAL_ALIGNMENT_LEFT, -1.0, qfs, Color(col.lerp(UiTheme.BONE, 0.55), quote_a))


## What messages may not cover, on any map: the minimap, the buttons over it, and the panel of who you are and
## what you carry (top left). Everything written in the middle of the screen asks `room` how wide it may be at
## its height, and wraps to that; everything pinned to a place in the world asks `clear` where it may be drawn.
## Nothing else decides where a message goes (DEC-041).
func taken() -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(0.0, 0.0, _pad + 268.0, _status_bottom)]
	out.append(Rect2(size.x - _pad - 270.0, 0.0, _pad + 270.0, 118.0))
	if minimap and minimap.visible:
		out.append(Rect2(minimap.position, minimap.size))
	if _others.has_area():
		out.append(_others)
	return out


var _others := Rect2() # the list of who else is playing, while there is one


## How wide something centred on the screen may be between two heights.
func room(top: float, bottom: float) -> float:
	var mid := size.x * 0.5
	var half := mid - 16.0
	for r in taken():
		if r.end.y + 6.0 < top or r.position.y - 6.0 > bottom:
			continue
		half = minf(half, (r.position.x - mid if r.position.x > mid else mid - r.end.x) - 14.0)
	return maxf(220.0, half * 2.0)


## Where something `reach` wide may be drawn if it wants to be at `at`: there, or beside the minimap.
func clear(at: Vector2, reach := 20.0) -> Vector2:
	if minimap == null or not minimap.visible:
		return at
	var r := Rect2(minimap.position, minimap.size).grow(reach)
	if not r.has_point(at):
		return at
	return Vector2(r.position.x, at.y) if at.x - r.position.x < r.end.y - at.y else Vector2(at.x, r.end.y)


var _banner_bottom := 0.0


func _banner_text(t: String, centre: Vector2, a: float) -> void:
	t = Lingo.say(t)
	# (two passes: how wide it may be depends on how tall it is)
	var wide := room(centre.y - 40.0, centre.y + 40.0)
	var tall := banner_height(title, t, wide)
	centre.y = maxf(centre.y, _centre_y + 14.0 + tall * 0.5)
	wide = room(centre.y - tall * 0.5, centre.y + tall * 0.5)
	draw_banner(pen, title, t, centre, a, wide)
	_banner_bottom = centre.y + banner_height(title, t, wide) * 0.5


static func banner_height(face: Font, t: String, width: float) -> float:
	var tall := 0.0
	for line: Array in _banner_lines(face, t, width):
		tall += float(line[1]) * 1.25
	return tall


## The night's banners, across the screen in the title face, centred on `centre`: the headline, and
## under it, smaller, what follows a "\n". Each wraps by words onto more lines rather than shrinking to
## fit `width` on one; only a banner that would still need more than BANNER_LINES is set smaller.
const BANNER_SIZE := 46
const BANNER_DETAIL := 0.7 # the second part's size, of the headline's
const BANNER_LINES := 3
static var _banner_laid := {}


static func draw_banner(ci: CanvasItem, title: Font, t: String, centre: Vector2, a: float, width: float) -> void:
	var lines := _banner_lines(title, t, width)
	var height := 0.0
	for line: Array in lines:
		height += float(line[1]) * 1.25
	var y := centre.y - height * 0.5
	for line: Array in lines:
		var fs: int = line[1]
		y += fs * 0.625
		_draw_effect_line(ci, title, line[0], Vector2(centre.x, y), fs, Color(UiTheme.BONE, a * (1.0 if fs >= lines[0][1] else 0.92)), 7 if fs >= 30 else 5)
		y += fs * 0.625


static func _banner_lines(face: Font, t: String, width: float) -> Array:
	var key := "%s|%d" % [t, int(width)]
	if not _banner_laid.has(key):
		if _banner_laid.size() >= 32:
			_banner_laid.clear()
		_banner_laid[key] = lay_banner(face, t, width - 40.0)
	return _banner_laid[key]


## A banner's lines, each [text, font size], wrapped to `room`.
static func lay_banner(face: Font, t: String, room: float) -> Array:
	var fs := BANNER_SIZE
	while true:
		var lines: Array = []
		var parts := EffectText.per_word(t).split("\n")
		for k in parts.size():
			var size := fs if k == 0 else maxi(16, roundi(fs * BANNER_DETAIL))
			var line := ""
			for word: String in parts[k].split(" ", false):
				var longer := word if line == "" else line + " " + word
				if line != "" and face.get_string_size(EffectText.plain(longer), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
					lines.append([line, size])
					line = word
				else:
					line = longer
			lines.append([line, size])
		var fits := lines.size() <= BANNER_LINES and lines.all(func(l: Array) -> bool: return face.get_string_size(EffectText.plain(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x <= room)
		if fits or fs <= 18:
			return lines
		fs -= 4
	return []


static var _message_spans: Dictionary = {}


## Banners and toasts are redrawn each frame, so only split the words when the message changes.
## `bold`: the face for the words a message marks (EffectText); the banners' title face is heavy already.
static func _draw_effect_line(ci: CanvasItem, face: Font, text: String, centre: Vector2, fs: int, base: Color, outline: int, bold: Font = null) -> void:
	if not _message_spans.has(text):
		if _message_spans.size() >= 32:
			_message_spans.clear()
		_message_spans[text] = EffectText.spans(text)
	var spans: Array[Dictionary] = _message_spans[text]
	var width := 0.0
	for span: Dictionary in spans:
		var f := bold if bold and span["bold"] else face
		width += f.get_string_size(span["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := centre - Vector2(width * 0.5, -fs * 0.32)
	for span: Dictionary in spans:
		var words: String = span["text"]
		var f := bold if bold and span["bold"] else face
		var tint: Color = EffectText.COLORS.get(span["effect"], base)
		ci.draw_string_outline(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, outline + (2 if span["bold"] else 0), Color(0, 0, 0, 0.6 * base.a))
		ci.draw_string(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, Color(tint, base.a))
		at.x += f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


var _detail_text := ""
var _detail_lines := PackedStringArray()
var _detail_width := 0.0
var _toast_detail_text := ""
var _toast_detail_width := 0.0
var _toast_detail_lines := PackedStringArray()
var _toast_head_text := ""
var _toast_head_width := 0.0
var _toast_head_lines := PackedStringArray()


func _wrap_detail(text: String, width: float, fs := HUD_SMALL) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for word: String in EffectText.per_word(text).split(" ", false):
		var next := word if line.is_empty() else line + " " + word
		if not line.is_empty() and font.get_string_size(EffectText.plain(next), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
			lines.append(line)
			line = word
		else:
			line = next
	if not line.is_empty():
		lines.append(line)
	return lines


func _text(t: String, at: Vector2, fs: int, col: Color) -> void:
	t = Lingo.say(t)
	if pen == _panel:
		_write(t, at, fs, col, 4)
		return
	pen.draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, 4, Color(0, 0, 0, 0.55 * col.a))
	pen.draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, col)


func _centered(t: String, centre: Vector2, fs: int, col: Color) -> void:
	t = Lingo.say(t)
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_text(t, centre - Vector2(w * 0.5, -fs * 0.34), fs, col)


func _draw() -> void:
	if player == null:
		return
	var s := size
	var centre := s * 0.5
	if player.fog_flash > 0.0:
		pen.draw_rect(Rect2(Vector2.ZERO, s), Color(0.72, 0.95, 0.97, player.fog_flash * 0.42))
	if player.hurt_flash > 0.0:
		var burn := player.burn_time > 0.0
		var c := Color(0.95, 0.42, 0.05) if burn else Color(0.75, 0.05, 0.03)
		pen.draw_rect(Rect2(Vector2.ZERO, s), Color(c, player.hurt_flash * 0.32))
	if player.heal_flash > 0.0:
		pen.draw_rect(Rect2(Vector2.ZERO, s), Color(0.3, 0.9, 0.4, player.heal_flash * 0.1))
	if player.level_flash > 0.0:
		_draw_level_flash(s)
	# Inside an enemy's Nightfall: the edges of sight close in.
	if player.night_blind_left > 0.0:
		var dark := Color(0.02, 0.01, 0.05, 0.62)
		pen.draw_rect(Rect2(Vector2.ZERO, s), Color(dark, 0.35))
		var r := minf(s.x, s.y) * 0.32
		for i in 6:
			var band := r + i * minf(s.x, s.y) * 0.08
			Ink.arc(pen, centre, band + 60.0, 0.0, TAU, 64, Color(dark, 0.16 + i * 0.06), 120.0)
	_draw_boons(s)
	var cross := 40.0
	pen.draw_texture_rect(_crosshair, Rect2(centre - Vector2.ONE * cross * 0.5, Vector2.ONE * cross), false, Color(1, 1, 1, 0.85))
	if player.rig and player.rig.eye_held > 0.0: # the Eyelid opens on what it is staring at: two lids, drawn apart
		var open := clampf(player.rig.eye_held / player.rig.v("eyelid", "hold"), 0.0, 1.0)
		for lid: float in [-1.0, 1.0]:
			var brow := PackedVector2Array()
			for k in 13:
				var f := k / 6.0 - 1.0
				brow.append(centre + Vector2(f * 34.0, lid * (1.0 - f * f) * 22.0 * open))
			Ink.polyline(pen, brow, Color(1.0, 0.8, 0.42, 0.5 + 0.45 * open), 3.0, true)
	if player.hit_marker > 0.0:
		var col := Color(1, 0.3, 0.2, player.hit_marker) if player.hit_head else Color(1, 1, 1, player.hit_marker)
		for pair: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			pen.draw_line(centre + pair * 10.0, centre + pair * 22.0, col, 3.0)
	if player.has_power("sensor"):
		_draw_sensor(centre)
	_draw_readiness(centre)
	_draw_marks()
	_draw_bell_marks()
	_draw_vespers_mark()
	_draw_goal_marks()
	if player.world.land:
		player.world.land.draw_marks(self)
	if player.world.astra_war:
		AstraHud.draw_marks(self)
		AstraHud.draw_down(self, s)
	_draw_item_name()
	_draw_enemy_bars()
	if player.hurt_dir_time > 0.0:
		_draw_hurt_direction(centre)
	_draw_dive_warning(centre)
	if player.is_unseen():
		pen.draw_rect(Rect2(Vector2.ZERO, s), Color(0.2, 0.12, 0.5, 0.16))
	_draw_fog(s, centre)
	_draw_tide_mist(s, centre)
	if player.frozen_left > 0.0:
		if player.is_iced:
			pen.draw_rect(Rect2(Vector2.ZERO, s), Color(0.6, 0.85, 1.0, 0.24))
		_centered("Frozen" if player.is_iced else "Stunned", Vector2(centre.x, s.y * 0.62), HUD_TOAST + 6, UiTheme.MIST)
	_draw_stick()


## Who you are, what is going on, what you carry and the buttons (`_panel`).
func _draw_panel() -> void:
	if player == null:
		return
	var s := size
	var centre := s * 0.5
	_lively = false
	brief_card = Rect2()
	_signs.clear()
	_words.clear()
	_signs_on.queue_redraw()
	_words_on.queue_redraw()
	_draw_status(s)
	_draw_chips(s)
	_draw_brief(s)
	if player.class_id == "adept":
		_draw_stance(s)
	# Down the left side, each below the last, so nothing lands on anything else.
	var left_y := _status_bottom
	if Net.in_game:
		left_y = _draw_together(s, centre)
	if player.world.fort:
		_draw_fort(s, centre)
	_draw_powers(left_y)
	_draw_weapon(s)
	_draw_controls()


func _draw_signs() -> void:
	for one: Array in _signs:
		if one[0]:
			pen.draw_texture_rect(one[0], one[1], false, one[2])
		else:
			Icons.draw_badge(pen, one[1], one[2])


func _draw_words() -> void:
	for how: Vector2i in _words:
		if how.y > 0:
			for w: Array in _words[how]:
				pen.draw_string_outline(font, w[1], w[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, how.x, how.y, Color(0, 0, 0, 0.55 * (w[2] as Color).a))
	for how: Vector2i in _words:
		for w: Array in _words[how]:
			pen.draw_string(font, w[1], w[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, how.x, w[2])


## A small picture: on the panel, laid by to be drawn with the others.
func _sign(tex: Texture2D, at: Rect2, col: Color) -> void:
	if pen == _panel:
		_signs.append([tex, at, col])
	else:
		pen.draw_texture_rect(tex, at, false, col)


## An icon on its disc, with its badge if it has one (Icons.draw).
func _emblem(r: Rect2, icon: String, col: Color) -> void:
	if pen != _panel:
		Icons.draw(pen, r, icon, col)
		return
	var parts := icon.split("+")
	if parts[0].begins_with("crest_") or parts[0].begins_with("spec_"):
		_signs.append([Icons.glyph(parts[0]), r, Color.WHITE])
	else:
		Icons.draw_back(pen, r, col)
		_signs.append([Icons.glyph(parts[0]), Icons.face_of(r, parts.size() > 1), Color.WHITE])
	if parts.size() > 1:
		_signs.append([null, r, parts[1]])


## Words set by for the end, with the others of their size. An outline of 0: none.
func _write(t: String, at: Vector2, fs: int, col: Color, outline: int) -> void:
	var how := Vector2i(fs, outline)
	if not _words.has(how):
		_words[how] = []
	(_words[how] as Array).append([t, at, col])


## The words across the middle, over everything (`_over`).
func _draw_over() -> void:
	if player == null:
		return
	var s := size
	var centre := s * 0.5
	if player.toast_time > 0.0:
		var tint := UiTheme.MOSS if "DODGE" in player.toast else UiTheme.EMBER if "Backstab" in player.toast or "Riposte" in player.toast else UiTheme.BONE
		var at := Vector2(centre.x, s.y * 0.38)
		if director and director.banner_time > 0.0 and director.boss_card_time <= 0.0:
			at.y = maxf(at.y, _banner_bottom + 26.0) # under the banner, never across it
		var base := Color(tint, minf(1.0, player.toast_time * 2.0))
		var toast := Lingo.say(player.toast)
		var headline := toast.get_slice("\n", 0)
		var across := room(at.y - 20.0, at.y + 60.0)
		if headline != _toast_head_text or across != _toast_head_width:
			_toast_head_text = headline
			_toast_head_width = across
			_toast_head_lines = _wrap_detail(headline, across, HUD_TOAST)
		for k in _toast_head_lines.size():
			if k > 0:
				at.y += HUD_TOAST + 6.0
			_draw_effect_line(pen, font, _toast_head_lines[k], at, HUD_TOAST, base, 4, UiTheme.bold_font())
		var detail := toast_detail(toast)
		var width := minf(480.0, room(at.y, at.y + 80.0))
		if detail != _toast_detail_text or width != _toast_detail_width:
			_toast_detail_text = detail
			_toast_detail_width = width
			_toast_detail_lines = _wrap_detail(detail, width)
		for line: String in _toast_detail_lines:
			at.y += HUD_SMALL + 5.0
			_draw_effect_line(pen, font, line, at, HUD_SMALL, base, 4, UiTheme.bold_font())
	if player.support_left > 0.0:
		_centered(player.support_message, Vector2(centre.x, s.y * 0.52), HUD_TEXT, Color(UiTheme.MOSS.lightened(0.35), minf(1.0, player.support_left * 2.0)))
	if director and director.boss_card_time > 0.0 and Director.BOSS_CARDS.has(director.boss_card):
		draw_boss_card(pen, title, s, director.boss_card, Director.BOSS_CARD_TIME - director.boss_card_time, director.boss_card_time, room(s.y * 0.3 - 40.0, s.y * 0.3 + 130.0))
	elif director and director.banner_time > 0.0:
		_banner_text(director.banner, Vector2(centre.x, maxf(s.y * 0.32, _centre_y + 40.0)), minf(1.0, director.banner_time))


## A toast's second line, if it has one. (`get_slice` hands back the whole text when the slice is
## missing, so a one-line toast drew its headline twice: LL-037.)
static func toast_detail(toast: String) -> String:
	return toast.get_slice("\n", 1) if toast.contains("\n") else ""


func _bar(r: Rect2, f: float, col: Color) -> void:
	Ink.style_box(pen, _track, r)
	var part := clampf(f, 0.0, 1.0)
	if part > 0.0:
		_fill.bg_color = col
		Ink.style_box(pen, _fill, Rect2(r.position, Vector2(maxf(r.size.x * part, minf(r.size.y, r.size.x)), r.size.y)))


## The portal, the gates and the wood you carry, on a small panel under the clock, with the dial that
## says which way each gate lies beside them.
func _draw_fort(s: Vector2, centre: Vector2) -> void:
	var fort := player.world.fort
	const BAR_W := 170.0
	const DIAL := 34.0 # the dial's radius, ring included
	const FS := HUD_SMALL - 2
	var w := 10.0 + BAR_W + 12.0 + DIAL * 2.0 + 8.0
	var h := 78.0
	var top := _centre_y + 4.0
	var x0 := centre.x - w * 0.5
	Ink.style_box(pen, _backing, Rect2(x0, top, w, h))
	var x := x0 + 10.0
	var heart := fort.heart_hp / Fort.HEART_HP
	_text(fort.heart_name, Vector2(x, top + 17), FS, UiTheme.BONE)
	var pct := "%d%%" % ceili(heart * 100.0)
	_text(pct, Vector2(x + BAR_W - font.get_string_size(pct, HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x, top + 17), FS, UiTheme.BONE if heart > 0.35 else UiTheme.BLOOD.lightened(0.3))
	_bar(Rect2(x, top + 22, BAR_W, 8), heart, Color(0.9, 0.3, 0.24))
	var gate_count := maxi(1, fort.gates.size())
	var gate_w := (BAR_W - 5.0 * (gate_count - 1)) / gate_count
	for i in fort.gates.size():
		var g: Dictionary = fort.gates[i]
		var r := Rect2(x + i * (gate_w + 5.0), top + 36, gate_w, 6)
		_bar(r, float(g["hp"]) / Fort.GATE_HP, Color(0.72, 0.5, 0.26) if g["closed"] else Color(0.8, 0.2, 0.15))
		_centered(Lingo.initial(g["short"]), r.get_center() + Vector2(0, 13), FS, UiTheme.BONE if g["closed"] else UiTheme.BLOOD.lightened(0.3))
	const WOOD_COL := Color(0.92, 0.72, 0.42)
	_sign(Icons.glyph("log"), Rect2(x, top + 58, 15, 15), WOOD_COL)
	_text("Wood %d of %d" % [player.wood, Fort.WOOD_MAX], Vector2(x + 20, top + 71), FS, WOOD_COL)
	_draw_gate_compass(fort, Vector2(x0 + w - 8.0 - DIAL, top + h * 0.5), DIAL - 10.0)
	_centre_y = top + h


## Which way each gate lies from where you stand. The top of the dial is the way you are looking.
func _draw_gate_compass(fort: Fort, at: Vector2, radius := 34.0) -> void:
	Ink.circle(pen, at, radius + 10.0, Color(0.05, 0.06, 0.09, 0.62))
	Ink.arc(pen, at, radius + 10.0, 0.0, TAU, 32, Color(0.92, 0.72, 0.42, 0.7), 2.0, true)
	Ink.colored_polygon(pen, PackedVector2Array([at + Vector2(0, -5), at + Vector2(-4, 4), at + Vector2(4, 4)]), UiTheme.BONE)
	for g: Dictionary in fort.gates:
		var to: Vector3 = (g["at"] as Vector3) - player.global_position
		var local := Vector3(to.x, 0.0, to.z).rotated(Vector3.UP, -player.rotation.y)
		var dir := Vector2(local.x, local.z).normalized()
		var col := UiTheme.BONE
		if not g["closed"]:
			col = Color(1.0, 0.3, 0.22)
		elif fort.wood_needed(g) > 0:
			col = Color(0.95, 0.65, 0.25)
		_centered(Lingo.initial(g["short"]), at + dir * radius, HUD_SMALL, col)


## All vs All: what the fog is doing, and the way back if you are out in it.
func _draw_fog(s: Vector2, centre: Vector2) -> void:
	var fog := player.world.fog
	if fog == null:
		return
	if player.dead or fog.contains(player.global_position):
		return
	pen.draw_rect(Rect2(Vector2.ZERO, s), Color(0.45, 0.62, 0.56, 0.22))
	_banner_text("Get out of the fog!", Vector2(centre.x, s.y * 0.24), 1.0)
	_sensor_arrow(centre, (Vector3(fog.centre.x, 0.0, fog.centre.y) - player.global_position).normalized() * 5.0, UiTheme.MOSS)


## Wading in the Mist Tide at high water: sea-mist closes in from the edges of sight, half the view at
## its deepest (MistTide.blind_for).
func _draw_tide_mist(s: Vector2, centre: Vector2) -> void:
	var tide := player.world.tide
	if tide == null or player.dead:
		return
	var blind := tide.blind_for(player.global_position)
	if blind <= 0.0:
		return
	var mist := Color(0.42, 0.6, 0.58)
	pen.draw_rect(Rect2(Vector2.ZERO, s), Color(mist, blind * 0.45))
	var r := minf(s.x, s.y) * lerpf(0.6, 0.28, blind * 2.0)
	for i in 6:
		Ink.arc(pen, centre, r + i * minf(s.x, s.y) * 0.09 + 60.0, 0.0, TAU, 64, Color(mist, (0.12 + i * 0.08) * blind * 2.0), 120.0)


## Who else is out there, in a panel under your own: each player's name and level, their health and,
## when they are down, how long until they are back. In a fight, the score. If you are down, your own
## countdown in the middle.
func _draw_together(s: Vector2, centre: Vector2) -> float:
	var ids: Array = Net.roster.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return int(Net.roster[a]["score"]) > int(Net.roster[b]["score"]))
	const BAR_W := 150.0
	const W := 300.0
	# A score beside each name where players fight each other; side by side (a night together, the
	# Fort) nobody's kills are counted out loud.
	var versus := Net.pvp()
	# You are the panel above, so the list is only the others.
	var shown := ids.filter(func(peer: int) -> bool: return peer != Net.my_id())
	var top := _status_bottom + 6.0
	var y := top + 26.0
	_others = Rect2()
	if not shown.is_empty():
		var height := 12.0
		for peer: int in shown:
			height += 44.0
		_others = Rect2(_pad - 10.0, top, W, height)
		Ink.style_box(pen, _backing, _others)
	for peer: int in shown:
		var info: Dictionary = Net.roster[peer]
		var col := UiTheme.BONE
		if Net.sided():
			col = Net.team_colour(int(info["team"]))
		var state := Net.player_state(peer)
		var out: bool = state["out"]
		var down: bool = state["down"]
		var faded := 0.45 if out or down else 1.0
		var line := str(info["name"])
		_text(line, Vector2(_pad, y), HUD_TEXT, Color(col, faded))
		var x := _pad + font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_TEXT).x + 8.0
		var lv := Lingo.say("Lv %d" % int(state["level"]))
		_text(lv, Vector2(x, y), HUD_SMALL, Color(UiTheme.EMBER, faded))
		x += font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_SMALL).x + 10.0
		if versus:
			var score := "%d" % int(info["score"])
			# The score at the right edge of the panel, where scores line up under each other.
			_text(score, Vector2(_pad - 10.0 + W - 14.0 - font.get_string_size(score, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_TEXT).x, y), HUD_TEXT, Color(col, faded))
		if Net.fog_rules():
			for i in Net.lives_of(peer):
				_sign(Icons.glyph("heart"), Rect2(x + i * 19.0, y - 15.0, 17.0, 17.0), UiTheme.BLOOD.lightened(0.2))
		y += 6.0
		var bar := Rect2(_pad, y, BAR_W, 8)
		if out:
			_bar(bar, 0.0, UiTheme.ASH)
			_text("Out", Vector2(_pad + BAR_W + 8, y + 9), HUD_SMALL, UiTheme.ASH)
		elif down:
			_bar(bar, 0.0, UiTheme.ASH)
			var back: float = state["back_in"]
			_text("Back in %d s" % ceili(back) if back >= 0.0 else "Down", Vector2(_pad + BAR_W + 8, y + 9), HUD_SMALL, UiTheme.BLOOD.lightened(0.3))
		else:
			var f: float = state["hp"]
			_bar(bar, f, UiTheme.MOSS.darkened(0.15) if f > 0.35 else UiTheme.BLOOD)
		y += 38.0
	if player.dead:
		var wait := Net.respawn_seconds()
		if Net.is_out():
			_banner_text("You are out", Vector2(centre.x, s.y * 0.3), 1.0)
		elif wait >= 0.0:
			_banner_text("Back in %d" % ceili(wait), Vector2(centre.x, s.y * 0.3), 1.0)
		var who := Net.watching_name()
		if who != "":
			_chip("Watching %s. Tap to change." % who, "eye", UiTheme.BONE, Vector2(centre.x, s.y * 0.88), true)
	return (y - 26.0 + 14.0) if not shown.is_empty() else top


## You, top left, on one panel: the crest of your class, your health with its number, how far to the
## next level, and mana or Ki when your class has them. Under it, small chips: kills, and your mount.
func _draw_status(s: Vector2) -> void:
	var cls := player.class_id
	const BAR_W := 230.0
	var has_mana: bool = player.class_def().get("mana", false)
	var card := Rect2(_pad - 10.0, 8.0, 10.0 + 54.0 + 10.0 + BAR_W + 12.0, 80.0 if has_mana else 64.0)
	Ink.style_box(pen, _backing, card)
	_emblem(Rect2(_pad, 14, 52, 52), "puppeteer" if player.strings else ClassDefs.icon(cls), PuppetNight.THREAD_TONE if player.strings else ClassDefs.color(cls))
	var x := _pad + 64.0
	var f := clampf(player.hp / player.max_hp(), 0.0, 1.0)
	var hp_col := UiTheme.MOSS.darkened(0.15) if f > 0.35 else UiTheme.BLOOD
	if player.burn_time > 0.0:
		hp_col = UiTheme.EMBER.darkened(0.1)
	_bar(Rect2(x, 16, BAR_W, 22), f, hp_col)
	_text("%d" % ceil(player.hp), Vector2(x + 9, 34), HUD_SMALL, Color.WHITE)
	var xp_f := 1.0
	if not player.at_top():
		xp_f = float(player.xp) / float(player.xp_needed())
	if not player.strings:
		_bar(Rect2(x, 43, BAR_W, 7), xp_f, UiTheme.EMBER)
	if has_mana:
		var full := KI_COLOUR if player.class_def().get("ki", false) else TidecallerKit.TIDE if player.class_id == "tidecaller" else UiTheme.MIST
		if player.rig and player.rig.dry: # (his sparks are weak until some comes back)
			full = UiTheme.BLOOD.lightened(0.15 + 0.15 * sin(player.world.now * 9.0))
		_bar(Rect2(x, 56, BAR_W, 16), player.mana / maxf(player.max_mana(), 1.0), full)
		_text("%d" % int(player.mana), Vector2(x + 9, 70), HUD_SMALL - 2, Color.WHITE)
	var y := card.end.y + 6.0
	var cx := _pad - 10.0
	if Game.is_night() and director and player.world.last_light:
		var ll := player.world.last_light
		_clock(s, "The lighthouse burns" if ll.lit else "The Isle of Lamps" if ll.arrived else "Isle of Lamps: %d m" % ceili(ll.left()))
		cx += _chip("%d kills" % player.kills, "skull", UiTheme.BONE, Vector2(cx, y)) + 6.0
	elif Game.is_night() and director and player.world.astra_war:
		_clock(s, AstraHud.clock_words(player.world))
		cx += _chip("%d kills" % player.kills, "skull", UiTheme.BONE, Vector2(cx, y)) + 6.0
	elif Game.is_night() and director:
		_clock(s, player.world.land.clock_words() if player.world.land and player.world.land.keeps_time() else Game.clock(director.night_left()))
		cx += _chip("%d kills" % player.kills, "skull", UiTheme.BONE, Vector2(cx, y)) + 6.0
	elif Game.mode == Game.Mode.SANDBOX:
		_clock(s, "Sandbox")
	if player.is_riding():
		_chip("%s %d" % [player.mount_name(), ceil(player.riding_left)], player.mount_kind(), UiTheme.EMBER, Vector2(cx, y))
	elif player.has_mount():
		_chip("%s %d/%d" % [player.mount_name(), player.horse_progress, player.horses_needed()], player.mount_kind(), UiTheme.EMBER if player.horse_ready() else UiTheme.BONE, Vector2(cx, y))
	_status_bottom = y + CHIP_H


## Last Light: the three boons offered at a waystation, as cards across the middle of the screen,
## each its icon, name and what it does. A tap on one (or 1, 2, 3) chooses it.
var _boon_cards: Array[Rect2] = []
func _draw_boons(s: Vector2) -> void:
	_boon_cards.clear()
	if AstraHud.choosing(player):
		_boon_cards = AstraHud.draw_choice(self, s)
		return
	var ll := player.world.last_light
	if ll == null or ll.offer.is_empty():
		return
	var w := minf(260.0, (s.x - 80.0) / 3.0)
	var h := 128.0
	var gap := 16.0
	var x0 := s.x * 0.5 - (w * 3.0 + gap * 2.0) * 0.5
	var y := s.y * 0.5 + 48.0 # below the middle and the crosshair, under the waystation's banner
	_centered("Choose a boon", Vector2(s.x * 0.5, y - 14.0 - HUD_TOAST * 0.36), HUD_TOAST, UiTheme.EMBER)
	for i in ll.offer.size():
		var d: Dictionary = Boons.ALL[ll.offer[i]]
		var r := Rect2(x0 + i * (w + gap), y, w, h)
		_boon_cards.append(r)
		pen.draw_rect(r, Color(0.04, 0.05, 0.08, 0.86))
		Ink.rect(pen, r, Color(UiTheme.EMBER, 0.75), false, 2.0)
		Icons.draw(pen, Rect2(r.position.x + 12, r.position.y + 12, 46, 46), str(d["icon"]), UiTheme.EMBER)
		_text("%d  %s" % [i + 1, d["name"]], Vector2(r.position.x + 66, r.position.y + 40), HUD_TEXT, UiTheme.BONE)
		var lines := _wrap(str(d["desc"]), w - 24.0, HUD_SMALL)
		for k in lines.size():
			_text(lines[k], Vector2(r.position.x + 12, r.position.y + 80 + k * 20.0), HUD_SMALL, Color(UiTheme.BONE, 0.9))


## Words broken into lines no wider than `width`.
func _wrap(t: String, width: float, fs: int) -> Array[String]:
	t = Lingo.say(t)
	var out: Array[String] = []
	var line := ""
	for word in t.split(" "):
		var next := word if line == "" else line + " " + word
		if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width and line != "":
			out.append(line)
			line = word
		else:
			line = next
	if line != "":
		out.append(line)
	for part in out:
		Lingo.keep(part)
	return out


## A small rounded label sitting on the world: an icon and a few words. Drawn from its left edge (or
## its middle, if centred); returns how wide it was.
func _chip(t: String, icon: String, col: Color, at: Vector2, centred := false) -> float:
	t = Lingo.say(t)
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_TEXT - 2).x
	var w := 10.0 + (22.0 if icon != "" else 0.0) + tw + 12.0
	var x := at.x - w * 0.5 if centred else at.x
	var r := Rect2(x, at.y, w, CHIP_H)
	Ink.style_box(pen, _capsule_soft, r)
	var tx := x + 10.0
	if icon != "":
		_sign(Icons.glyph(icon), Rect2(tx, at.y + 5.0, 20.0, 20.0), col)
		tx += 26.0
	_text(t, Vector2(tx, at.y + 21.0), HUD_TEXT - 2, col)
	return w


## Selvaria: whether the undergrowth hides you, said plainly in the row under the clock rather than as
## a status icon (Mario, 14 Dec 2026): hidden in the bushes, in the clamp's smoke or by the Mantle of
## Leaves; or in the bushes but seen (lit, burning or just attacked). [] when none of these.
static func hiding_chip(p: Player) -> Array:
	var hunt := p.world.selva_hunt if p.world else null
	if hunt == null or p.dead:
		return []
	var at := p.global_position
	var smoke := p.world.smoke_cover.any(func(c: Vector3) -> bool: return Vector2(at.x - c.x, at.z - c.y).length() < c.z)
	var inside := hunt.in_thicket(at)
	if p.hidden_left > 0.0:
		return ["Hidden in the smoke" if smoke else "Hidden in the bushes" if inside else "Hidden by the Mantle of Leaves", "tree", UiTheme.MOSS.lightened(0.25)]
	if inside:
		return ["In the smoke, but seen" if smoke else "In the bushes, but seen", "eye", UiTheme.BLOOD.lightened(0.3)]
	return []


## Under the clock, in one row: whether anything is hunting you, whether you stand in the light, what
## your way of fighting is doing, and the Mist Storm you are in. Each with its own icon.
func _draw_chips(s: Vector2) -> void:
	var chips: Array[Array] = [] # [words, icon, colour]
	if Game.is_night() and director:
		var hunting := player.world.count_hunting(player)
		var hiding := hiding_chip(player)
		if player.strings:
			pass # (everybody is after the Puppeteer, and nobody of the troupe)
		elif player.invis_left > 0.0:
			chips.append(["Invisible", "invisible", UiTheme.MIST])
		elif not hiding.is_empty():
			chips.append(hiding)
			if hunting > 0 and player.hidden_left > 0.0:
				chips.append(["Hunted", "eye", UiTheme.BLOOD.lightened(0.3)])
		elif hunting > 0:
			chips.append(["Hunted", "eye", UiTheme.BLOOD.lightened(0.3)])
		else:
			chips.append(["Unseen", "eye_closed", UiTheme.MOSS])
		if player.is_lit():
			chips.append(["In the light", "sun", UiTheme.EMBER])
		var war := player.world.campana_war
		if war and director.running:
			chips.append_array(war.hud_chips(player))
		if player.world.astra_war and director.running:
			chips.append_array(AstraHud.chips(player))
		if player.world.land:
			chips.append_array(player.world.land.chips(player))
		var hunt := player.world.selva_hunt
		if hunt:
			if not hunt.kindled() and not hunt.lit_lodge().is_empty() and director.running:
				chips.append(["Kindle the fire: %d%%" % floori(hunt.kindle * 100.0), "lantern", UiTheme.EMBER])
	if player.spirit_left > 0.0:
		chips.append(["Your spirit walks: %d s" % ceili(player.spirit_left), "ghost", Color(0.7, 0.95, 1.0)])
		pen.draw_rect(Rect2(Vector2.ZERO, s), Color(0.5, 0.9, 1.0, 0.12))
	elif player.void_left > 0.0:
		chips.append(["Void stance: %d s" % ceili(player.void_left), "moon", Player.STANCE_COLOURS["void"].lightened(0.3)])
	elif player.stone_skin > 0.0:
		chips.append(["Stone Skin %d%%" % roundi(player.stone_skin * 100.0), "mountain", Player.STANCE_COLOURS["stone"]])
	var fog := player.world.fog
	if fog != null:
		chips.append(["The fog is closing" if ClosingFog.is_closing(director.elapsed if director else 0.0) else "The fog holds", "mist", UiTheme.MIST])
	for storm: MistStorm in player.world.mist_storms:
		if is_instance_valid(storm) and storm.hud_line != "":
			chips.append([storm.hud_line, "storm", EffectText.COLORS["danger"]])
	var tide := player.world.tide
	var ll := player.world.last_light
	if ll and not ll.lit:
		# Last Light: the barge's light, and whether the barge is going on.
		var out := ll.out_for(player)
		if out > Boons.grace(player):
			chips.append(["Outside the light: the tide is drowning you!", "tide", UiTheme.BLOOD.lightened(0.3)])
			pen.draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.25, 0.3, 0.22))
		elif out > 0.0:
			chips.append(["Outside the light! Back to the barge", "lantern", UiTheme.BLOOD.lightened(0.45)])
		else:
			chips.append(["In the barge's light", "lantern", UiTheme.EMBER])
		if ll.docked >= 0:
			chips.append(["The barge waits at the waystation", "anchor", UiTheme.BONE])
		elif ll.held:
			chips.append(["Something clings to the barge!", "anchor", UiTheme.BLOOD.lightened(0.3)])
		elif not ll.moving and not ll.arrived:
			chips.append(["Walk with the barge to move it", "anchor", UiTheme.BONE])
	elif tide:
		var state := tide.status()
		var when := float(state["turns_in"])
		var words: String = state["text"]
		if when >= 0.0:
			words += ", turns in %d:%02d" % [int(when) / 60, int(when) % 60]
		chips.append([words, "tide", Color(0.55, 1.0, 0.82) if state["high"] else UiTheme.BONE])
	_centre_y = 64.0
	if player.world.astra_war:
		_centre_y = AstraHud.draw_state(self, s, 66.0)
	elif player.world.land and director and director.running:
		_centre_y = player.world.land.draw_state(self, s, 66.0)
	if chips.is_empty():
		return
	# In rows centred under the clock, each kept clear of the minimap (top right) and the left edge: a row
	# that would run under the minimap goes on to the next (Mario: messages hidden under the minimap).
	var left := _pad
	var right := s.x - _pad
	for r in taken():
		if r.end.y > _centre_y + 4.0 and r.position.y < _centre_y + 4.0 + CHIP_H:
			if r.position.x > s.x * 0.5:
				right = minf(right, r.position.x - 8.0)
			else:
				left = maxf(left, r.end.x + 8.0)
	var mid := s.x * 0.5
	var rows: Array[Array] = [[]]
	var row_w: Array[float] = [0.0]
	for c: Array in chips:
		var w := 10.0 + 22.0 + font.get_string_size(Lingo.say(c[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_TEXT - 2).x + 12.0
		if not rows.back().is_empty() and row_w.back() + w > right - left:
			rows.append([])
			row_w.append(0.0)
		rows.back().append([c, w])
		row_w[row_w.size() - 1] += w + 6.0
	var y := _centre_y + 4.0
	for r in rows.size():
		var x := clampf(mid - (row_w[r] - 6.0) * 0.5, left, maxf(left, right - (row_w[r] - 6.0)))
		for item: Array in rows[r]:
			var c: Array = item[0]
			_chip(c[0], c[1], c[2], Vector2(x, y))
			x += float(item[1]) + 6.0
		y += CHIP_H + 4.0
	_centre_y = y - 4.0


## What is particular to this map, once, as the match begins (MapBrief). What is said in the middle stays clear of it.
var _brief_world: World
var _brief_until := -1.0 # when it goes, by the world's clock; -1 while it has not come
var brief_card := Rect2() # where it is, or Titella's, while there is one: a tap closes it
func close_brief() -> void:
	_brief_until = minf(_brief_until, player.world.now + MapBrief.QUICK)
	if player.world.land is PuppetNight:
		var night := player.world.land as PuppetNight
		night.brief_left = minf(night.brief_left, MapBrief.QUICK)


func _draw_brief(s: Vector2) -> void:
	var w := player.world
	if director == null or not director.running or player.dead:
		return
	if _brief_world != w:
		_brief_world = w
		_brief_until = -1.0 if director.elapsed < 90.0 else 0.0 # (whoever comes in late is told nothing)
	if _brief_until < 0.0 and MapBrief.due(w):
		_brief_until = w.now + MapBrief.TIME
	var left := _brief_until - w.now
	var lines := MapBrief.of(w) if left > 0.0 else []
	if lines.is_empty():
		return
	var wide := 580.0
	var x := s.x * 0.5 - wide * 0.5
	if w.astra_war: # (its buttons stand in the middle, on the right of this)
		x = minf(x, s.x * 0.5 + 40.0 - wide)
	brief_card = Rect2(x, _centre_y + 6.0, wide, MapBrief.high(lines))
	MapBrief.draw(self, brief_card, str(Places.ALL["lantern_road" if w.last_light else w.map_id]["name"]), lines, MapBrief.fade(left, MapBrief.TIME))
	_centre_y += brief_card.size.y + 8.0


func _clock(s: Vector2, t: String) -> void:
	t = Lingo.say(t)
	var fs := HUD_CLOCK
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	Ink.style_box(pen, _backing, Rect2(s.x * 0.5 - w * 0.5 - 18, 12, w + 36, 48))
	_write(t, Vector2(s.x * 0.5 - w * 0.5, 47), fs, UiTheme.BONE, 0)


func _draw_powers(top: float) -> void:
	var y := top
	var x := _pad
	for id: String in player.powers:
		var d: Dictionary = PowerDefs.ALL[id]
		var left: float = player.powers[id]
		_emblem(Rect2(x, y, 46, 46), Icons.power(id), d["color"])
		var fs := HUD_SMALL
		var t := "%d" % ceil(left) if left < 900.0 else "" # a relic is worn until you fall
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_text(t, Vector2(x + 23 - w * 0.5, y + 60), fs, UiTheme.BONE)
		x += 52.0
		if x > _pad + 260.0:
			x = _pad
			y += 66.0
	# Then what else is on you, from your own skills, a friend, an enemy or the place. Seconds under what
	# runs out, nothing under what stays, and what only this place gives comes last, standing on a ring
	# of light on the ground.
	var effects := player.status_effects()
	for here: bool in [false, true]:
		for e: Dictionary in effects:
			if e["here"] != here:
				continue
			var square := Rect2(x, y, 46, 46)
			if here:
				_draw_ground(square, e["color"])
			_emblem(square, e["icon"], e["color"])
			var left: float = e["left"]
			var t := "%d" % ceil(left) if left >= 0.0 else Lingo.say("Here") if here else ""
			if t != "":
				var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_SMALL).x
				_text(t, Vector2(x + 23 - w * 0.5, y + (66 if here else 60)), HUD_SMALL, (e["color"] as Color).lightened(0.45) if here else UiTheme.BONE)
			if int(e["stacks"]) > 1:
				_text("x%d" % int(e["stacks"]), Vector2(x + 30, y + 14), HUD_SMALL - 2, UiTheme.EMBER)
			x += 60.0 if here else 52.0
			if x > _pad + 260.0:
				x = _pad
				y += 72.0 if here else 66.0


## The ring an effect of this place stands on, seen lying on the ground.
func _draw_ground(square: Rect2, col: Color) -> void:
	pen.draw_set_transform(square.position + Vector2(square.size.x * 0.5, square.size.y - 3.0), 0.0, Vector2(1.0, 0.3))
	Ink.circle(pen, Vector2.ZERO, 27.0, Color(col, 0.3))
	Ink.arc(pen, Vector2.ZERO, 27.0, 0.0, TAU, 40, Color(col.lightened(0.35), 0.95), 4.0)
	pen.draw_set_transform(Vector2.ZERO)


## Arrows around the crosshair: red for enemies, gold for weapons, both within 20 m.
func _draw_sensor(centre: Vector2) -> void:
	var here := player.global_position
	var r2 := PowerDefs.SENSOR_RANGE * PowerDefs.SENSOR_RANGE
	for z in player.world.zombies:
		if z.is_alive() and z.position.distance_squared_to(here) < r2:
			_sensor_arrow(centre, z.position - here, Color(1, 0.25, 0.2))
	for p in player.world.pickups:
		if p.kind == Pickup.Kind.WEAPON and p.global_position.distance_squared_to(here) < r2:
			_sensor_arrow(centre, p.global_position - here, COL_ACCENT)


## A yellow arc points at any flyer coming down on you, even from behind.
func _draw_dive_warning(centre: Vector2) -> void:
	for z: Zombie in player.world.zombies:
		if not z.flies or not z.is_warning():
			continue
		var to := z.position - player.global_position
		if to.length_squared() > 625.0:
			continue
		var local := player.global_basis.inverse() * Vector3(to.x, 0, to.z)
		if local.length_squared() < 0.04:
			continue
		var a := atan2(local.x, -local.z) - PI * 0.5
		var pulse := 0.65 + sin(Time.get_ticks_msec() * 0.02) * 0.35
		Ink.arc(pen, centre, 128.0, a - 0.2, a + 0.2, 10, Color(1.0, 0.8, 0.2, pulse), 7.0)


## A red arc around the crosshair shows where the last hit came from.
func _draw_hurt_direction(centre: Vector2) -> void:
	var to := player.hurt_from - player.global_position
	var local := player.global_basis.inverse() * Vector3(to.x, 0, to.z)
	if local.length_squared() < 0.04:
		return
	var a := atan2(local.x, -local.z) - PI * 0.5
	var fade := clampf(player.hurt_dir_time, 0.0, 1.0)
	Ink.arc(pen, centre, 150.0, a - 0.42, a + 0.42, 18, Color(1.0, 0.16, 0.08, 0.28 * fade), 26.0)
	Ink.arc(pen, centre, 150.0, a - 0.3, a + 0.3, 14, Color(1.0, 0.24, 0.12, 0.8 * fade), 8.0)


func _draw_level_flash(s: Vector2) -> void:
	var a := player.level_flash
	pen.draw_rect(Rect2(Vector2.ZERO, s), Color(1.0, 0.75, 0.25, a * 0.1))
	var fs := 54
	var t := Lingo.say("Level %d" % player.level)
	var w := title.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := Vector2(s.x * 0.5 - w * 0.5, 186.0 + (1.0 - a) * -14.0)
	var col := Color(UiTheme.EMBER, minf(1.0, a * 1.8))
	pen.draw_string_outline(title, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, 7, Color(0, 0, 0, 0.6 * col.a))
	pen.draw_string(title, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, col)


## The nearest pickup and its effect, shown before you enter collection range.
func _draw_item_name() -> void:
	var p := player.named_item
	if p == null or not is_instance_valid(p):
		return
	var cam := player.camera
	var above := p.global_position + Vector3.UP * 1.5
	if cam.is_position_behind(above):
		return
	var at := cam.unproject_position(above) * size / Vector2(get_viewport().get_visible_rect().size)
	var text := p.display_name()
	var col := UiTheme.BONE
	var usable := true
	match p.kind:
		Pickup.Kind.WEAPON: usable = player.can_use(p.weapon_id)
		Pickup.Kind.ARROWS: usable = player.can_use_arrows()
		Pickup.Kind.POWER: usable = player.can_use_power(p.item_id)
	if not usable:
		text += " (cannot use)"
		col = Color(0.75, 0.72, 0.68, 0.85)
	text = Lingo.say(text)
	var width := minf(440.0, size.x - 24.0)
	var detail := Lingo.say(p.effect_description(player))
	if detail != _detail_text or width != _detail_width:
		_detail_text = detail
		_detail_width = width
		_detail_lines = _wrap_detail(detail, width)
	var half_width := maxf(width, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_TEXT).x) * 0.5 + 6.0
	at.x = clampf(at.x, half_width, size.x - half_width)
	var step := HUD_SMALL + 3.0
	at.y = clampf(at.y, 14.0, size.y - step * _detail_lines.size() - 15.0)
	_draw_effect_line(pen, font, text, at, HUD_TEXT, col, 4)
	for line: String in _detail_lines:
		at.y += step
		_draw_effect_line(pen, font, line, at, HUD_SMALL, col, 4)


## A small health bar over anything just hit, and over a Fallen Hero that is hunting you.
func _draw_enemy_bars() -> void:
	var cam := player.camera
	var scale := size / Vector2(get_viewport().get_visible_rect().size)
	for z: Zombie in player.world.zombies:
		if not z.is_alive() or (z.bar_time <= 0.0 and not (z.is_hunting() and z.named_bar())):
			continue
		var named := z.named_bar()
		var top: Vector3 = z.position + Vector3.UP * (z.height + 0.3)
		if cam.is_position_behind(top) or top.distance_squared_to(cam.global_position) > 1600.0:
			continue
		var at := cam.unproject_position(top) * scale
		var w := 112.0 if named else 62.0
		var r := Rect2(at - Vector2(w * 0.5, 4.0), Vector2(w, 8.0))
		pen.draw_rect(r.grow(2.0), Color(0, 0, 0, 0.7))
		pen.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(z.hp / z.max_hp, 0.0, 1.0), r.size.y)), Color(0.72, 0.13, 0.1) if not named else Color(0.72, 0.28, 0.72))
		if named:
			_centered(z.display_name(), at + Vector2(0, -16.0), HUD_TEXT, Color(1.0, 0.84, 0.95))
	# Other players and bots: their health for a moment after a hit, red for foes and green for friends.
	for t: Target in player.world.players:
		if not is_instance_valid(t) or not t is Avatar:
			continue
		var a := t as Avatar
		if a.dead or a.bar_time <= 0.0 or a.is_unseen() or player.world.land and player.world.land.shows_health_of(a):
			continue
		var top: Vector3 = a.global_position + Vector3.UP * 2.35
		if cam.is_position_behind(top) or top.distance_squared_to(cam.global_position) > 2500.0:
			continue
		var at := cam.unproject_position(top) * scale
		var r := Rect2(at - Vector2(36.0, 4.0), Vector2(72.0, 8.0))
		var fade := minf(1.0, a.bar_time * 2.0)
		pen.draw_rect(r.grow(2.0), Color(0, 0, 0, 0.7 * fade))
		var col := Color(0.8, 0.16, 0.12) if Net.is_foe(a.peer) else Color(0.32, 0.78, 0.36)
		pen.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(a.hp_fraction, 0.0, 1.0), r.size.y)), Color(col, fade))


## Red diamonds on enemies marked through walls: by a Raven, a scent or a hunter's eye.
func _draw_marks() -> void:
	var cam := player.camera
	var here := player.global_position
	var raven := player.has_power("raven")
	var lantern := player.has_power("lantern")
	var eye := player.has_power(PowerDefs.EYE)
	var scent := player.has_flag("scent")
	if not raven and not scent and not lantern and not eye:
		var any := false
		for z in player.world.zombies:
			if z.reveal_left > 0.0:
				any = true
				break
		if not any:
			return
	for z in player.world.zombies:
		if not z.is_alive():
			continue
		var d2: float = z.position.distance_squared_to(here)
		var seen: bool = (raven and d2 < PowerDefs.RAVEN_RANGE * PowerDefs.RAVEN_RANGE) or (lantern and d2 < PowerDefs.LANTERN_RANGE * PowerDefs.LANTERN_RANGE) or (scent and d2 < AbilityNumbers.SCENT_REACH * AbilityNumbers.SCENT_REACH) or (eye and d2 < PowerDefs.EYE_RANGE * PowerDefs.EYE_RANGE) or z.reveal_left > 0.0
		if not seen:
			continue
		var top: Vector3 = z.position + Vector3.UP * (z.height + 0.35)
		if cam.is_position_behind(top):
			continue
		var at := cam.unproject_position(top) * size / Vector2(get_viewport().get_visible_rect().size)
		if not Rect2(Vector2.ZERO, size).grow(20.0).has_point(at):
			continue # (just past the eye's edge it lands so far out that no shape can be cut there)
		var r := 8.0
		Ink.colored_polygon(pen, PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), Color(1, 0.25, 0.2, 0.9))


## Campanara's bells, where they are wherever you look: each silent tower a red bell with how far it
## is, each ringing one a small golden bell, the nearest silent one shown at the screen's edge when it
## is out of sight (so you always know which way to go to ring one).
func _draw_bell_marks() -> void:
	var war := player.world.campana_war
	if war == null or player.dead or player.aboard == (war.merchant.index if war.merchant else -9):
		return
	var cam := player.camera
	var here := player.global_position
	var to_hud := size / Vector2(get_viewport().get_visible_rect().size)
	var nearest := -1
	var best := INF
	for i in CampanaWar.TOWERS:
		# The one to go to: a ringing bell whose rope a warband is cutting first, else the nearest silent.
		var cutting := war.ringing[i] and war.progress[i] > 0.0
		if not war.ringing[i] or cutting:
			var d := here.distance_to(war.tower(i)["rope_at"]) - (1000.0 if cutting else 0.0)
			if d < best:
				best = d
				nearest = i
	var pulse := sin(Time.get_ticks_msec() * 0.006)
	for i in CampanaWar.TOWERS:
		var t := war.tower(i)
		var top: Vector3 = t["bell_at"] + Vector3.UP * 7.0
		var cut := war.ringing[i] and war.progress[i] > 0.0
		var silent := not war.ringing[i] or cut
		var col := Color(1.0, 0.36, 0.28) if silent else CampanaWar.BRASS
		# Close to a silent bell: where to stand, over its ring.
		var rope: Vector3 = t["rope_at"]
		if not war.ringing[i] and here.distance_to(rope) < 26.0 and war.ringing_here != i and not cam.is_position_behind(rope + Vector3.UP * 1.3):
			var here_at := cam.unproject_position(rope + Vector3.UP * 1.3) * to_hud
			Ink.colored_polygon(pen, PackedVector2Array([here_at + Vector2(-11, 8 + pulse * 3.0), here_at + Vector2(11, 8 + pulse * 3.0), here_at + Vector2(0, 22 + pulse * 3.0)]), col)
			_centered("RING HERE", here_at, HUD_TEXT, col)
		var here_go := i == nearest
		mark(top, "bell", col, "CUT IT" if cut else "", {"edge": here_go, "calls": here_go and silent, "done": war.progress[i] if silent else -1.0, "small": not silent, "far": silent, "to": rope})


## Campanara: where to board the ferries (Mario: "it's still unclear whether you can board the
## airships, or when and where"). An anchor over each stop, the cove's beach and the Boarding Stage,
## always, with its distance and when a ferry is there; at the screen's edge for the nearer while one
## waits or is about to. While a ferry hangs over the beach its mark is on the ladder's foot.
func _draw_vespers_mark() -> void:
	var war := player.world.campana_war
	if war == null or war.ferries.is_empty() or player.dead or player.aboard >= 0 or player.world.director.elapsed < CampanaWar.ARRIVAL_ASHORE:
		return
	var t := war.ship_clock()
	var near := war.nearest_stop(player.global_position)
	for stop: String in ["cove", "stage"]:
		var at: Vector3 = Vector3(CampanaWar.COVE_HOVER.x, player.world.ground_at(CampanaWar.COVE_HOVER), CampanaWar.COVE_HOVER.z) if stop == "cove" else player.world.campana_stage.origin
		if at == Vector3.ZERO:
			continue
		var next := war.next_boarding(stop, t)
		var waiting := float(next[0]) <= 0.0
		var ferry: Airship = war.ferries[int(next[2])]
		var foot := at + Vector3.UP * 3.2
		var words := ("BOARD %s: %d s left" % [ferry.title.to_upper(), ceili(float(next[1]))]) if waiting else ("AIRSHIP BOARDS HERE in %d s" % ceili(float(next[0])))
		if waiting and stop == "cove":
			foot = ferry.deck_transform() * ferry.ladder_foot() + Vector3.UP * 0.6
			words = "CLIMB THE LADDER OF %s: %d s left" % [ferry.title.to_upper(), ceili(float(next[1]))]
		mark(foot, "anchor", Color(0.62, 0.82, 1.0), words, {"edge": stop == near["name"] and (waiting or float(next[0]) < 15.0), "calls": waiting})


## The one sign for a place to go to, on every map: a medal like those of abilities and effects, rimmed in the
## colour of what it is, with its name and how far it is. In `how`: edge (when it is out of sight, an arrow at
## the screen's edge leads to it), calls (it breathes: now), done (0 to 1: an arc round it), small, far (false: no
## metres), to (what the metres are to, if not the mark itself).
func mark(at3: Vector3, glyph: String, col: Color, words := "", how := {}) -> void:
	var cam := player.camera
	var behind := cam.is_position_behind(at3)
	var at := Vector2.ZERO if behind else cam.unproject_position(at3) * size / Vector2(get_viewport().get_visible_rect().size)
	if behind or not Rect2(Vector2.ZERO, size).grow(-24.0).has_point(at):
		if how.get("edge", false):
			_edge_mark(at3, col, glyph)
		return
	at = clear(at, 26.0)
	var calls: bool = how.get("calls", false)
	var beat := sin(Time.get_ticks_msec() * 0.006)
	var r := 12.0 if how.get("small", false) else 17.0
	if calls:
		Ink.circle(pen, at, r * (1.45 + 0.15 * beat), Color(col, 0.2))
	_medal(at, r, glyph, col)
	var done := float(how.get("done", -1.0))
	if done > 0.0:
		Ink.arc(pen, at, r + 4.0, -PI * 0.5, -PI * 0.5 + TAU * done, 28, col.lightened(0.3), 3.5, true)
	var text := Lingo.say(words)
	if how.get("far", true):
		text = ("%s %d m" % [text, roundi(player.global_position.distance_to(how.get("to", at3)))]).strip_edges()
	if text != "":
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, MARK_TEXT).x
		_text(text, at + Vector2(-w * 0.5, r + 18.0), MARK_TEXT, UiTheme.BONE)


const MARK_TEXT := 16


func _medal(at: Vector2, r: float, glyph: String, col: Color) -> void:
	var square := Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0)
	Ink.circle(pen, at, r + 1.5, Color(0.04, 0.04, 0.06, 0.85))
	Icons.draw_back(pen, square, col)
	pen.draw_texture_rect(Icons.glyph(glyph), square.grow(-r * 0.24), false)


## The way to a mark out of sight: its medal at the screen's edge, and an arrow past it.
func _edge_mark(to: Vector3, col: Color, glyph: String) -> void:
	var local := player.camera.global_basis.inverse() * (to - player.camera.global_position)
	var dir := Vector2(local.x, -local.y)
	if local.z > 0.0:
		dir = Vector2(local.x, 0.0) if absf(local.x) > 0.01 else Vector2(1, 0)
	dir = dir.normalized()
	var c := size * 0.5
	var reach := Vector2(size.x * 0.5 - 40.0, size.y * 0.5 - 70.0)
	var k := minf(reach.x / maxf(absf(dir.x), 0.001), reach.y / maxf(absf(dir.y), 0.001))
	var tip := clear(c + dir * k, 26.0)
	var side := dir.orthogonal()
	Ink.colored_polygon(pen, PackedVector2Array([tip + dir * 15.0, tip + side * 10.0, tip - side * 10.0]), col)
	_medal(tip - dir * 19.0, 15.0, glyph, col)


## What calls you now, on the maps whose places have no marks of their own: an altar awake, a gate that has
## fallen, the way off an island under a storm, the lodge that is lit while the hunt is on. The minimap's list.
func _draw_goal_marks() -> void:
	if player.dead or minimap == null or minimap.world == null or player.world.campana_war or player.world.astra_war or player.world.land:
		return
	for g: Array in minimap._goals():
		if g[4] and g[1] != "skull":
			var at: Vector3 = g[0]
			if at.distance_to(player.global_position) > 5.0:
				mark(at + Vector3.UP * 2.8, "map_fort" if g[1] == "" else g[1], g[2], "", {"edge": true, "calls": true, "to": at})
	var hunt := player.world.selva_hunt
	var lit := hunt.lit_lodge() if hunt else {}
	if not lit.is_empty() and player.sanctuary_left <= 0.0:
		for s: Dictionary in player.world.sanctuary_spots:
			if int(s["lodge"]) == int(lit["lodge"]):
				mark((s["at"] as Vector3) + Vector3.UP * 5.0, "lantern", SelvaHunt.LODGE_COLOUR if hunt.kindled() else UiTheme.EMBER, "", {"edge": player.quarry_left > 0.0 or player.hunted_left > 0.0, "calls": player.quarry_left > 0.0, "to": s["at"]})


func _sensor_arrow(centre: Vector2, to: Vector3, col: Color) -> void:
	var dist := Vector2(to.x, to.z).length()
	var local := player.global_basis.inverse() * Vector3(to.x, 0, to.z)
	var ang := atan2(local.x, -local.z)
	var dir := Vector2(sin(ang), -cos(ang))
	var side := Vector2(-dir.y, dir.x)
	var radius := 120.0 + dist * 4.0
	var tip := centre + dir * (radius + 20.0)
	var base := centre + dir * radius
	var pts := PackedVector2Array([tip, base + side * 11.0, base - side * 11.0])
	Ink.colored_polygon(pen, pts, Color(col, clampf(1.3 - dist / PowerDefs.SENSOR_RANGE, 0.35, 1.0)))


## What you hold, and what it has left to throw or cast, on a chip at the bottom just left of the
## fighting buttons, under the swap button: where the thumb that uses it already is.
## Special attacks, before they happen (Player.readiness): under the crosshair, a row for each
## thing counting up to its special use (a mark per use, the last glowing when the next one is it) or
## armed and waiting (its icon lit), and a ring round the crosshair while the next attack is
## special. The Breach Round leaves a brief flash around the crosshair.
const READY_ROWS := 3

var _ready_cache: Array[Dictionary] = []
var _ready_wait := 0.0


## The player's readiness, looked up a few times a second rather than every frame.
func _readiness() -> Array[Dictionary]:
	_ready_wait -= get_process_delta_time()
	if _ready_wait <= 0.0:
		_ready_wait = 0.1
		_ready_cache = player.readiness()
	return _ready_cache


func _draw_readiness(centre: Vector2) -> void:
	if player.breach_flash > 0.0:
		var f := player.breach_flash
		Ink.arc(pen, centre, 26.0 + (1.0 - f) * 34.0, 0.0, TAU, 48, Color(UiTheme.EMBER, f * 0.9), 3.0 + f * 3.0, true)
	var pulse := 0.6 + sin(Time.get_ticks_msec() * 0.012) * 0.4
	var y := 34.0
	var rows := 0
	for r: Dictionary in _readiness():
		if r["button"] in ["art", "path_art"] or rows >= READY_ROWS:
			continue
		var col: Color = r["color"]
		var lit: bool = r["primed"] or r["active"]
		var row_at := centre + Vector2(0.0, y)
		var need: int = r["need"]
		var width := 22.0 + (float(need) * 14.0 if need > 0 else 0.0)
		var x := row_at.x - width * 0.5
		var icon_rect := Rect2(Vector2(x, row_at.y - 9.0), Vector2(18, 18))
		if lit:
			Ink.circle(pen, icon_rect.get_center(), 13.0, Color(col, 0.28 * pulse))
		pen.draw_texture_rect(Icons.glyph(str(r["icon"]).split("+")[0]), icon_rect, false, Color(col if lit else UiTheme.BONE, 1.0 if lit else 0.6))
		for i in need:
			var at := Vector2(x + 30.0 + float(i) * 14.0, row_at.y)
			var last := i == need - 1
			if last and r["primed"]:
				Ink.circle(pen, at, 6.5, Color(col, pulse))
				Ink.arc(pen, at, 9.5, 0.0, TAU, 20, Color(col, pulse * 0.7), 2.0, true)
			elif i < int(r["have"]) or (r["active"] and need > 0 and i < int(r["have"])):
				Ink.circle(pen, at, 4.5, Color(col.lerp(UiTheme.BONE, 0.5), 0.95))
			else:
				Ink.arc(pen, at, 4.5, 0.0, TAU, 16, Color(UiTheme.BONE, 0.55), 1.5, true)
		y += 24.0
		rows += 1
	var primed := _primed_on("fire")
	if not primed.is_empty():
		Ink.arc(pen, centre, 24.0, 0.0, TAU, 40, Color(primed["color"], pulse * 0.6), 2.5, true)


## The first thing primed on a button ("fire", "art" or "path_art"), or {}.
func _primed_on(button: String) -> Dictionary:
	for r: Dictionary in _readiness():
		if r["button"] == button and r["primed"]:
			return r
	return {}


## A button whose next use is special: a ring of that thing's colour round it, pulsing, and its icon
## on a badge at the corner. A counter on the art button counts its uses above it.
func _draw_button_readiness(id: String, pos: Vector2, r: float) -> void:
	var pulse := 0.6 + sin(Time.get_ticks_msec() * 0.01) * 0.4
	if id == "art" or id == "path_art":
		var counted: Array = _readiness().filter(func(e: Dictionary) -> bool: return e["button"] == id and int(e["need"]) > 0)
		if not counted.is_empty():
			var e: Dictionary = counted[0]
			var need: int = e["need"]
			for i in need:
				var at := pos + Vector2((float(i) - float(need - 1) * 0.5) * 14.0, -r - 36.0)
				if i == need - 1 and e["primed"]:
					Ink.circle(pen, at, 6.5, Color(e["color"], pulse))
				elif i < int(e["have"]):
					Ink.circle(pen, at, 4.5, Color(UiTheme.BONE, 0.95))
				else:
					Ink.arc(pen, at, 4.5, 0.0, TAU, 16, Color(UiTheme.BONE, 0.55), 1.5, true)
	var primed := _primed_on(id)
	if primed.is_empty():
		return
	_lively = true
	var col: Color = primed["color"]
	for k in 2:
		Ink.arc(pen, pos, r + 4.0 + float(k) * 5.0, 0.0, TAU, 48, Color(col, pulse * (0.85 - float(k) * 0.4)), 4.0 - float(k) * 1.5, true)
	var badge := pos + Vector2(-r * 0.74, -r * 0.62)
	Ink.circle(pen, badge, 17.0, Color(0.05, 0.04, 0.05, 0.9))
	Ink.circle(pen, badge, 15.0, col.darkened(0.25))
	_sign(Icons.glyph(str(primed["icon"]).split("+")[0]), Rect2(badge - Vector2(10, 10), Vector2(20, 20)), Color.WHITE)


func _draw_weapon(s: Vector2) -> void:
	var d := player.weapon_def()
	if d.is_empty():
		return
	var name_text := Magitech.title(player.rig.evo) if player.rig and player.rig.evo != "" else str(d["name"])
	var extra := ""
	var extra_col := UiTheme.BONE
	if d["kind"] == WeaponDefs.Kind.SPELL:
		extra = "%d mana" % int(player.mana)
		extra_col = UiTheme.MIST
	elif player.has_burst():
		extra = "%d mist" % int(player.mana)
		extra_col = UiTheme.MIST
	elif player.class_def().get("ki", false):
		extra = "%d Ki" % int(player.mana)
		extra_col = KI_COLOUR
	elif player.class_id == "tidecaller":
		extra = "%d tide" % int(player.mana)
		extra_col = TidecallerKit.TIDE
	elif WeaponDefs.own_ammo(player.weapon_id()) > 0:
		var throws := player.ammo_of(player.weapon_id())
		extra = "%d throws" % throws
		extra_col = UiTheme.BONE if throws > 0 else UiTheme.BLOOD.lightened(0.25)
	elif WeaponDefs.uses_arrows(d):
		extra = "%d arrows" % player.arrows
		extra_col = UiTheme.BONE if player.arrows > 0 else UiTheme.BLOOD.lightened(0.25)
	elif player.arrows > 0:
		extra = "%d arrows" % player.arrows
		extra_col = Color(UiTheme.BONE, 0.65)
	name_text = Lingo.say(name_text)
	extra = Lingo.say(extra)
	var name_w := font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_TEXT).x
	var extra_w := font.get_string_size(extra, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_SMALL).x if extra != "" else 0.0
	var w := 14.0 + name_w + (10.0 + extra_w if extra != "" else 0.0) + 14.0
	var fire: Dictionary = _buttons["fire"]
	var right := (fire["pos"] as Vector2).x - float(fire["r"]) - 14.0
	var r := Rect2(right - w, s.y - 20.0 - CHIP_H, w, CHIP_H)
	Ink.style_box(pen, _capsule_soft, r)
	_text(name_text, Vector2(r.position.x + 14.0, r.position.y + 21.0), HUD_TEXT, UiTheme.BONE)
	if extra != "":
		_text(extra, Vector2(r.position.x + 14.0 + name_w + 10.0, r.position.y + 21.0), HUD_SMALL, extra_col)




func _draw_stick() -> void:
	if player.dead:
		pass
	elif _joy_finger >= 0:
		Ink.circle(pen, _joy_origin, JOY_R, Color(1, 1, 1, 0.1))
		Ink.arc(pen, _joy_origin, JOY_R, 0.0, TAU, 40, Color(1, 1, 1, 0.45), 3.0)
		Ink.circle(pen, _joy_origin + (_joy_pos - _joy_origin).limit_length(JOY_R), 38.0, Color(1, 1, 1, 0.45))
	else:
		var hint := Vector2(_pad + JOY_R + 22, size.y - JOY_R - 48)
		Ink.arc(pen, hint, JOY_R, 0.0, TAU, 40, Color(1, 1, 1, 0.2), 3.0)
		Ink.circle(pen, hint, 36.0, Color(1, 1, 1, 0.12))


## A button that cannot be used now: its glass goes dark, its picture grey, and over it stands what is
## missing or, on it, how long is left. The same for every ability of every class.
const OFF_GLASS := Color(0.34, 0.35, 0.4, 0.9)
const OFF_RIM := Color(1, 1, 1, 0.18)
const OFF_SIGN := Color(0.62, 0.64, 0.7, 0.42)
const LOOK_EVERY := 0.12 # how often what an ability needs is looked for (targets, room to land)
const WAKE := 0.4 # the ring that says it is back

var _needs := {} # button: [when it was looked at, what was missing]
var _waited := {} # button: it was waiting when last drawn
var _woke := {} # button: when it came back


## What this ability lacks, looked at a few times a second.
func _need(id: String) -> String:
	var now := Time.get_ticks_msec() * 0.001
	var known: Array = _needs.get(id, [])
	if known.is_empty() or now - float(known[0]) > LOOK_EVERY or now < float(known[0]):
		known = [now, AbilityGate.need(player, id)]
		_needs[id] = known
	return known[1]


func _draw_controls() -> void:
	var art := player.art_def()
	var path_art := player.path_art_def()
	var unlinked := player.class_id == "cartographer" and CartographerKit.would_stand_alone(player)
	var held_fast := AbilityGate.held(player)
	var land := player.world.land if player.world else null
	var astra := player.world.astra_war if player.world else null
	if astra: # beside the land's own, where there are both
		_buttons["broadside"]["pos"] = (_buttons["land"]["pos"] as Vector2) - Vector2(190 if _button_visible("land") else 0, 0)
	var faces: Array[Array] = [] # [button, middle, radius, pressed, square, tint, off, wait, what is missing]
	for id: String in _buttons:
		var shown := _button_visible(id) if player.strings else not art.is_empty() if id == "art" else not path_art.is_empty() if id == "path_art" else _button_visible(id)
		if not shown or (player.dead and id != "pause" and id != "tree"):
			continue
		var b: Dictionary = _buttons[id]
		var pos: Vector2 = b["pos"]
		var r: float = b["r"]
		var held := _fingers.values().has(id) or _fingers.values().has("tap:" + id) or (id == "art" and player.aiming_art)
		var rect := Rect2(pos - Vector2.ONE * r, Vector2.ONE * r * 2.0)
		var tint := Color(1, 1, 1, 1)
		var off := false
		var wait := Vector2.ZERO
		var need := ""
		match id:
			"fire": tint = Color(1.0, 0.72, 0.62)
			"take": tint = UiTheme.EMBER
			"horse":
				tint = UiTheme.EMBER
				off = not _can_ride()
				if off:
					need = "%d/%d" % [player.horse_progress, player.horses_needed()]
			"leap": tint = Color(0.62, 0.82, 1.0)
			"land":
				tint = Color(1.0, 0.82, 0.45)
				off = not _works().button_ready(player)
				wait = _works().button_wait(player) if off else Vector2.ZERO
			"broadside":
				tint = Color(1.0, 0.78, 0.45)
				off = not astra.can_broadside()
				wait = astra.broadside_wait() if off else Vector2.ZERO
			"pull_zip", "pull_troupe", "pull_tangle", "pull_swap", "pull_scene":
				tint = Color(1.0, 0.5, 0.42)
				wait = player.strings.wait(id)
				need = player.strings.missing(id)
				off = not player.strings.may(id)
			"burst", "art", "path_art":
				tint = UiTheme.MIST
				wait = AbilityGate.wait(player, id)
				need = _need(id)
				off = held_fast or wait.x > 0.0 or not need.is_empty()
				if id == "art" and unlinked and not off:
					tint = UNLINKED # planted here, the beacon would link to none of the others
			"zoom":
				if player.zoomed:
					tint = UiTheme.EMBER
			"tree":
				tint = Color(1.0, 0.82, 0.45)
				if player.waiting() > 0:
					tint = Color(1.0, 0.62 + sin(Time.get_ticks_msec() * 0.008) * 0.2, 0.25)
		if wait.x > 0.0:
			_waited[id] = true
		elif _waited.get(id, false):
			_waited[id] = false
			_woke[id] = Time.get_ticks_msec() * 0.001
		if held:
			rect = rect.grow(-3.0)
		faces.append([id, pos, r, held, rect, OFF_GLASS if off else tint, off, wait, need])
	# All the glasses, then all the rims (one texture each), then what is each one's own.
	for f: Array in faces:
		if f[0] == "tree" and player.waiting() > 0:
			_lively = true
			_draw_points_call(f[1], f[2])
	for f: Array in faces:
		pen.draw_texture_rect(_glass, f[4], false, f[5])
	for f: Array in faces:
		pen.draw_texture_rect(_ring, f[4], false, UiTheme.EMBER if f[3] else OFF_RIM if f[6] else Color(1, 1, 1, 0.6))
	for f: Array in faces:
		var id: String = f[0]
		var pos: Vector2 = f[1]
		var r: float = f[2]
		var held: bool = f[3]
		var rect: Rect2 = f[4]
		var off: bool = f[6]
		var glyph := player.art_glyph(art) if id == "art" else str(path_art.get("icon", "mist")) if id == "path_art" else _button_glyph(id)
		var inset := r * (0.3 if id == "land" or id == "broadside" else 0.42)
		_sign(Icons.glyph(glyph), rect.grow(-inset), OFF_SIGN if off else Color.WHITE)
		_draw_wait(id, pos, r, f[7])
		if id == "fire" or id == "art" or id == "path_art":
			_draw_button_readiness(id, pos, r)
		match id:
			"drop":
				if held and _drop_held >= 0.0:
					_lively = true
					Ink.arc(pen, pos, r - 4.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(_drop_held / DROP_HOLD, 0.0, 1.0), 32, UiTheme.EMBER, 7.0)
				_centered("Hold to drop", pos + Vector2(0, r + 14), HUD_SMALL, UiTheme.BONE)
			"take":
				if player.nearby_weapon:
					_chip(player.nearby_weapon.display_name(), "grab", UiTheme.BONE, pos + Vector2(0, r + 12), true)
			"horse":
				if off:
					_centered(f[8], pos, HUD_TEXT, UiTheme.BONE)
			"land", "broadside":
				# What it does here, in words over it (below is the ability's name; a banner's line passes between the two).
				_chip(str(_works().button(player)[1]) if id == "land" else str(astra.guns_button()[1]), "", UiTheme.ASH if off else UiTheme.BONE, pos + Vector2(0, -r - 34 - CHIP_H), true)
				if not off:
					_draw_call(pos, r)
			"pull_zip", "pull_troupe", "pull_tangle", "pull_swap", "pull_scene":
				_centered(str(f[8]) if str(f[8]) != "" and (f[7] as Vector2).x <= 0.0 else player.strings.words(id), pos + Vector2(0, r + 13), HUD_SMALL, UiTheme.ASH if off else UiTheme.BONE)
				if id == "pull_zip":
					for k in Puppeteer.ZIP_CHARGES:
						Ink.circle(pen, pos + Vector2(-9 + 18 * k, -r - 9), 5.0, PuppetNight.THREAD_TONE if k < player.strings.charges else Color(0.2, 0.17, 0.18, 0.9))
			"burst", "art", "path_art":
				_draw_ability_words(id, pos, r, art if id == "art" else path_art, off, f[7], f[8], unlinked)
			"tree":
				# Always marked out from the other buttons, with the level under it.
				Ink.arc(pen, pos, r + 2.0, 0.0, TAU, 40, Color(UiTheme.EMBER, 0.9), 3.0)
				_centered(("Build  Lv %d" if player.rig else "Skills  Lv %d") % player.level, pos + Vector2(0, r + 16), HUD_SMALL, UiTheme.EMBER if player.waiting() > 0 else UiTheme.BONE)
				if player.waiting() > 0:
					_draw_points_badge(pos + Vector2(r * 0.74, -r * 0.62), player.waiting())


## The seconds left on a button, with a shade over it that shrinks like a clock's hand; and a ring that
## runs out from it when they are over.
func _draw_wait(id: String, pos: Vector2, r: float, wait: Vector2) -> void:
	if wait.x > 0.0:
		var part := clampf(wait.x / maxf(wait.y, 0.1), 0.0, 1.0)
		var broad := r - 7.0
		Ink.arc(pen, pos, broad * 0.5, -PI * 0.5, -PI * 0.5 + TAU * part, 32, Color(0, 0, 0, 0.42), broad)
		Ink.arc(pen, pos, r - 4.0, -PI * 0.5, -PI * 0.5 + TAU * part, 32, Color(UiTheme.BONE, 0.55), 3.0)
		_centered("%d" % ceili(wait.x), pos, HUD_CLOCK, Color.WHITE)
		return
	var since := Time.get_ticks_msec() * 0.001 - float(_woke.get(id, -10.0))
	if since >= 0.0 and since < WAKE:
		_lively = true
		var on := since / WAKE
		Ink.arc(pen, pos, r + 2.0 + on * 16.0, 0.0, TAU, 40, Color(UiTheme.MIST.lightened(0.4), (1.0 - on) * 0.9), 5.0 * (1.0 - on) + 1.0, true)


## A ring of light round a button that is worth pressing now.
func _draw_call(pos: Vector2, r: float) -> void:
	_lively = true
	Ink.arc(pen, pos, r + 5.0, 0.0, TAU, 40, Color(UiTheme.EMBER, 0.55 + sin(Time.get_ticks_msec() * 0.009) * 0.35), 4.0, true)


## Over an ability, its name or what it lacks; under it, what it costs.
func _draw_ability_words(id: String, pos: Vector2, r: float, art: Dictionary, off: bool, wait: Vector2, need: String, unlinked: bool) -> void:
	var over := pos + Vector2(0, -r - 14)
	var dear := AbilityGate.too_dear(player, id)
	var word := ""
	var col := UiTheme.ASH if off else UiTheme.BONE
	if id == "art":
		word = player.art_label(art, ProfessionCapstone.follow_up(player))
	elif id == "path_art":
		var follow := ProfessionCapstone.follow_up(player, true)
		word = follow if not follow.is_empty() else str(art.get("name", ""))
	if not need.is_empty() and wait.x <= 0.0 and not dear:
		word = need
	elif id == "art" and unlinked and not off:
		word = "Too far to link"
		col = UNLINKED.lightened(0.3)
	elif id == "art" and player.class_id == "ferryman" and player.spec_id in ["tollkeeper", "psychopomp"]:
		# What the Tollkeeper holds and what the Psychopomp has gathered.
		var toll := player.spec_id == "tollkeeper"
		word = "%d/%d %ss" % [player.obols if toll else player.souls, FerrymanKit.obols_max(player) if toll else FerrymanKit.souls_max(player), "obol" if toll else "soul"]
	_centered(word, over, HUD_SMALL, col)
	if not off and (player.class_id == "harpooner" and id == "art" or player.spec_id == "thief" and id == "path_art"):
		_draw_call(pos, r) # someone is in reach
	var cost := AbilityGate.cost(player, id)
	if cost > 0.0:
		_centered("%d" % int(cost), pos + Vector2(0, r + 12), HUD_SMALL, UiTheme.BLOOD.lightened(0.35) if dear else UiTheme.MIST)


## Rings that keep spreading out from the tree while there is a point to spend.
func _draw_points_call(pos: Vector2, r: float) -> void:
	var t := fmod(Time.get_ticks_msec() * 0.001, 1.4) / 1.4
	for k in 2:
		var f := fmod(t + k * 0.5, 1.0)
		Ink.arc(pen, pos, r + 4.0 + f * 26.0, 0.0, TAU, 48, Color(1.0, 0.7, 0.2, (1.0 - f) * 0.75), 4.0 - f * 2.5)


## How many points are waiting, on a red badge at the corner of the button.
func _draw_points_badge(at: Vector2, points: int) -> void:
	Ink.circle(pen, at, 17.0, Color(0.05, 0.04, 0.05, 0.9))
	Ink.circle(pen, at, 15.0, UiTheme.BLOOD.lightened(0.15))
	_centered("%d" % points, at + Vector2(0, 1), HUD_TEXT, Color.WHITE)


func _button_glyph(id: String) -> String:
	match id:
		"fire":
			if player.strings:
				return "needle"
			return Icons.weapon(player.weapon_id()).split("+")[0]
		"jump": return "jump"
		"bayonet": return "spear"
		"switch": return "swap"
		"drop": return "let_go"
		"zoom": return "eye"
		"take": return "grab"
		"pause": return "pause"
		"tree": return "orb" if player.rig else "tree"
		"sandbox": return "gear"
		"leap": return "parachute"
		"land": return str(_works().button(player)[0])
		"pull_zip", "pull_troupe", "pull_tangle", "pull_swap", "pull_scene": return player.strings.icon(id)
		"broadside": return str(player.world.astra_war.guns_button()[0])
		"horse":
			var chariot := player.ride_kind() == "chariot"
			if player.is_riding() or player.ride_behind != 0:
				return "chariot_off" if chariot else "horseshoe"
			return "chariot" if chariot else "horse"
		"burst": return "burst"
		"art": return player.art_glyph()
		"path_art": return str(player.path_art_def().get("icon", "mist"))
	return "plus"


func _draw_stance(s: Vector2) -> void:
	var at := Vector2(s.x * 0.5, _centre_y + 32.0)
	var tint: Color = Player.STANCE_COLOURS[player.stance]
	Ink.style_box(pen, _backing, Rect2(at - Vector2(158, 26), Vector2(316, 74)))
	_emblem(Rect2(at - Vector2(146, 19), Vector2(38, 38)), str(Player.STANCE_ICONS[player.stance]), tint)
	_centered("%s stance" % str(Player.STANCE_NAMES[player.stance]), at + Vector2(14, 0), HUD_TEXT + 2, tint)
	var detail: String = {"wind": "Speed / echo strikes", "stone": "Protection / knockback", "flame": "Burning strikes / more damage taken", "void": "Invisible / double damage"}[player.stance]
	if player.stance_hits >= 3:
		detail = "+%d%% melee damage / transition ready" % roundi(AbilityNumbers.STANCE_MASTERY * 100.0)
	_draw_effect_line(pen, font, Lingo.say(detail), at + Vector2(0, 27), HUD_SMALL, UiTheme.BONE, 4)
	for i in 3:
		Ink.circle(pen, at + Vector2(130 + i * 9, -17), 3.0, tint if player.stance_hits > i else UiTheme.ASH.darkened(0.5))
	_centre_y = at.y + 52.0
