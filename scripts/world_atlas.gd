class_name WorldAtlas
extends Control
## The known world, drawn as a map to choose where to play: the Village in its lowland by the river,
## the road to the Fort, the Fort's portal to the Mists, the portal from the heart of the Mists to Mist
## Bastion on its peak in the twilight lands beyond, the road down from the Bastion to the Valleys
## of Mesenlla, the road from the Valleys of Mesenlla down to the coast of Port Vael, and the sea
## crossing from Port Vael to Fontanova, the first island of the archipelago.
## Three views: the Known World, and a sea chart of the Archipelago of the Forgotten Gods off Port Vael's
## coast (Port Vael in its corner, Fontanova the nearest island, the gods' other islands uncharted
## beyond). A sea road off the edge of each leads to the other. The third is the Navy's:
## what it goes out to take (Conquest), and no road leads there.
## Each place is a medal you can tap. Places that cannot be played in the mode being chosen for are
## drawn dimmed and cannot be picked.

signal picked(id: String)
signal viewed(view: String)

## Where each place lies on the atlas, as a share of its width and height.
const SPOTS := {"village": Vector2(0.16, 0.7), "fort": Vector2(0.37, 0.82), "mists": Vector2(0.5, 0.42), "mesenlla": Vector2(0.85, 0.78), "bastion": Vector2(0.8, 0.36), "vael": Vector2(0.66, 0.81), "lantern_road": Vector2(0.51, 0.76)}
## And on the sea chart of the Archipelago: Port Vael on the coast in the north-west corner, Fontanova
## the first island out, its beach (where the crossing lands) on its south side.
const SEA_SPOTS := {"vael": Vector2(0.14, 0.2), "fontanova": Vector2(0.42, 0.55), "thalys": Vector2(0.72, 0.64), "selvaria": Vector2(0.9, 0.79), "campanara": Vector2(0.78, 0.3)}
## And the Navy's chart of the sky, which shows only what it means to take.
const SKY_SPOTS := {"astravale": Vector2(0.55, 0.4), "gelmar": Vector2(0.85, 0.2), "alhora": Vector2(0.82, 0.7), "rodamon": Vector2(0.47, 0.83), "endins": Vector2(0.27, 0.2), "tornada": Vector2(0.135, 0.53)}
const WORLD := "world"
const ARCHIPELAGO := "archipelago"
const CONQUESTS := "conquests"
const VIEWS := [WORLD, ARCHIPELAGO, CONQUESTS]
## The gods' other islands, not yet charted: where they lie, and how big.
## Roads walk; portals open. Each link is [from, to, through a portal].
const LINKS := [["village", "fort", false], ["fort", "mists", true], ["mists", "bastion", true], ["bastion", "mesenlla", false], ["mesenlla", "vael", false], ["vael", "fontanova", false], ["fontanova", "thalys", false], ["thalys", "selvaria", false], ["selvaria", "campanara", false]]
const MEDAL := 92.0

var allowed: Array = []
var selected := ""
var _t := 0.0
var _medals := {}
var view := WORLD


func _init(can_pick: Array, start := "") -> void:
	allowed = can_pick
	selected = start if start in can_pick else (can_pick[0] if not can_pick.is_empty() else "")
	view = view_of(selected)
	clip_contents = true


func _ready() -> void:
	for id: String in Places.ORDER:
		if not (SPOTS.has(id) or SEA_SPOTS.has(id) or SKY_SPOTS.has(id)):
			continue # (Titella is on no chart: it is played from a room)
		var place: Dictionary = Places.ALL[id]
		var b := Button.new()
		b.name = "Place_" + id
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(MEDAL + 70.0, MEDAL + 44.0)
		b.size = b.custom_minimum_size
		b.disabled = id not in allowed
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var clear := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(state, clear)
		add_child(b)
		var medal := IconView.new(place["icon"], (place["color"] as Color).darkened(0.55), MEDAL)
		medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		medal.position = Vector2(35.0, 0.0)
		medal.modulate = Color(1, 1, 1, 1.0 if id in allowed else 0.45)
		b.add_child(medal)
		var label := Label.new()
		label.text = place["name"]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", UiTheme.bold_font())
		label.add_theme_font_size_override("font_size", UiTheme.FS_SMALL)
		label.add_theme_color_override("font_color", UiTheme.BONE if id in allowed else UiTheme.ASH.darkened(0.25))
		label.add_theme_color_override("font_outline_color", Color(UiTheme.NIGHT, 0.9))
		label.add_theme_constant_override("outline_size", 6)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.position = Vector2(-20.0, MEDAL + 4.0)
		label.size = Vector2(MEDAL + 110.0, 30.0)
		b.add_child(label)
		var chosen := id
		b.pressed.connect(func() -> void:
			Sfx.play("ui_click", -3.0)
			selected = chosen
			picked.emit(chosen))
		_medals[id] = b
	# The sea road off the edge of each view, to the other.
	var road := Button.new()
	road.name = "SeaRoad"
	road.flat = true
	road.focus_mode = Control.FOCUS_ALL
	road.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	road.add_theme_font_override("font", UiTheme.bold_font())
	road.add_theme_font_size_override("font_size", UiTheme.FS_SMALL)
	road.add_theme_color_override("font_color", UiTheme.BONE)
	road.add_theme_color_override("font_hover_color", UiTheme.EMBER)
	road.add_theme_color_override("font_outline_color", Color(UiTheme.NIGHT, 0.9))
	road.add_theme_constant_override("outline_size", 6)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		road.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	road.pressed.connect(func() -> void:
		Sfx.play("ui_click", -3.0)
		show_view(ARCHIPELAGO if view == WORLD else WORLD))
	add_child(road)
	_road = road
	_place_medals()
	resized.connect(_place_medals)


var _road: Button


## Which view a place is drawn in: Fontanova only on the sea chart, the rest in the Known World.
static func view_of(id: String) -> String:
	return CONQUESTS if SKY_SPOTS.has(id) else ARCHIPELAGO if id != "" and not SPOTS.has(id) and SEA_SPOTS.has(id) else WORLD


static func spots_of(which: String) -> Dictionary:
	return SEA_SPOTS if which == ARCHIPELAGO else SKY_SPOTS if which == CONQUESTS else SPOTS


func show_view(which: String) -> void:
	if which == view:
		return
	view = which
	_place_medals()
	viewed.emit(view)


func _place_medals() -> void:
	var here := spots_of(view)
	for id: String in _medals:
		var b: Button = _medals[id]
		b.visible = here.has(id)
		if b.visible:
			b.position = spot(id) - Vector2(b.size.x * 0.5, MEDAL * 0.5)
	if _road:
		_road.visible = view != CONQUESTS # (nobody sails there)
		# In a corner nothing else is in: the Known World's south-east sea, the chart's north-west coast.
		_road.text = "To the Archipelago" if view == WORLD else "To the Known World"
		_road.size = _road.get_combined_minimum_size()
		_road.position = Vector2(size.x - _road.size.x - 22.0, size.y - _road.size.y - 14.0) if view == WORLD else Vector2(44.0, 14.0)


## Where the sea road's arrow points: at the side of its label.
func _road_tip() -> Vector2:
	if _road == null:
		return Vector2.ZERO
	var mid := _road.position.y + _road.size.y * 0.5
	return Vector2(_road.position.x - 6.0, mid) if view == WORLD else Vector2(_road.position.x - 4.0, mid)


func spot(id: String) -> Vector2:
	return (spots_of(view)[id] as Vector2) * size


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 4.0 or h < 4.0:
		return
	if view == CONQUESTS:
		_conquests(w, h)
	elif view == ARCHIPELAGO:
		_archipelago(w, h)
	else:
		_known_world(w, h)
	var here := spots_of(view)
	for link: Array in LINKS:
		if here.has(link[0]) and here.has(link[1]):
			if view == ARCHIPELAGO:
				_crossing(spot(link[0]), spot(link[1]))
			else:
				_link(spot(link[0]), spot(link[1]), link[2])
	if view != CONQUESTS:
		_sea_road(w, h)
	for id: String in Places.ORDER:
		if not here.has(id):
			continue
		var c := spot(id)
		if id == selected:
			var pulse := 0.6 + 0.4 * sin(_t * 3.0)
			Ink.arc(self, c, MEDAL * 0.62, 0.0, TAU, 40, Color(UiTheme.EMBER, pulse), 4.0, true)
		elif id in allowed:
			Ink.arc(self, c, MEDAL * 0.56, 0.0, TAU, 40, Color(UiTheme.BONE, 0.25), 2.0, true)
	Ink.rect(self, Rect2(Vector2.ZERO, size), UiTheme.STEEL, false, 2.0)


## The Known World: the green land the night fell on, the hole the Mists make in the middle of it, and the
## mountains beyond, down to Port Vael's grey coast.
func _known_world(w: float, h: float) -> void:
	_sheet(w, h, Vector2(w * 0.5, h * 0.93), Color(0.05, 0.1, 0.2), Color(0.08, 0.19, 0.3))
	_beyond(w, h)
	_lowland(w, h)
	_mists(w, h)
	_wind_rose(Vector2(w * 0.09, h * 0.17), h * 0.07)
	_frame(w, h)


func _glow(at: Vector2, radius: float, col: Color, strength: float) -> void:
	const STEPS := 14
	for i in STEPS:
		Ink.circle(self, at, radius * (1.0 - float(i) / STEPS), Color(col, strength / STEPS * 1.6))


## The Village's lowland: a green land with a river through it, fields, woods, and the hill the Fort is on.
func _lowland(w: float, h: float) -> void:
	var coast := PackedVector2Array([Vector2(-60, h * 0.36), Vector2(w * 0.05, h * 0.345), Vector2(w * 0.12, h * 0.4), Vector2(w * 0.19, h * 0.385), Vector2(w * 0.25, h * 0.45),
		Vector2(w * 0.32, h * 0.47), Vector2(w * 0.36, h * 0.55), Vector2(w * 0.43, h * 0.59), Vector2(w * 0.475, h * 0.67), Vector2(w * 0.465, h * 0.76), Vector2(w * 0.5, h * 0.84),
		Vector2(w * 0.485, h * 0.93), Vector2(w * 0.44, h * 0.975), Vector2(w * 0.43, h + 60.0), Vector2(-60, h + 60.0)])
	_land(_worn(coast), Color("d3bd8b"), Color("6f9450"), 7.0)
	for k in 9: # fields, each with its own crop
		var at := Vector2(w * (0.045 + 0.075 * (k % 4)), h * (0.86 + 0.05 * (k / 4)) - (k % 2) * 6.0)
		var crop: Color = [Color("c9b25a"), Color("8aa653"), Color("a98d4a")][k % 3]
		Ink.colored_polygon(self, PackedVector2Array([at, at + Vector2(w * 0.05, -h * 0.012), at + Vector2(w * 0.056, h * 0.03), at + Vector2(w * 0.006, h * 0.042)]), crop)
		for r in 3:
			draw_line(at + Vector2(3, h * 0.008 + r * h * 0.011), at + Vector2(w * 0.052, -h * 0.004 + r * h * 0.011), crop.darkened(0.22), 1.2, true)
	var river := PackedVector2Array()
	for i in 25:
		var f := i / 24.0
		river.append(Vector2(lerpf(w * 0.06, w * 0.325, f), h * (0.375 + 0.63 * f) + sin(f * 9.0) * h * 0.028 + sin(f * PI) * h * 0.08))
	Ink.polyline(self, river, Color("2d6f96"), 9.0, true)
	Ink.polyline(self, river, Color("7fc0dc"), 4.0, true)
	for k in 26: # woods along the north and by the river
		var f := fposmod(k * 0.618, 1.0)
		var at := Vector2(w * (0.02 + 0.34 * f), h * (0.45 + 0.1 * fposmod(k * 0.37, 1.0) + 0.12 * f))
		_tree(at, 8.0 + (k % 3) * 2.0, Color("3f6d3a") if k % 2 else Color("4f7f42"))
	for k in 7: # the village's roofs round its sign
		var a := TAU * k / 7.0 + 0.3
		_house(spot("village") + Vector2(cos(a) * MEDAL * 0.86, sin(a) * MEDAL * 0.66 + 6.0), 13.0)
	# The Fort's hill, its walls and its towers.
	var fort := spot("fort")
	Ink.colored_polygon(self, _coast_round(fort + Vector2(0, 12), Vector2(MEDAL * 0.92, MEDAL * 0.6), 0.05, 0.03, 1.0), Color("8d9a62"))
	Ink.arc(self, fort + Vector2(0, 12), MEDAL * 0.7, PI * 0.06, PI * 0.94, 20, Color("6d7550"), 3.0, true)
	for side in [-1.0, 1.0]:
		var foot: Vector2 = fort + Vector2(side * MEDAL * 0.72, 16)
		draw_rect(Rect2(foot + Vector2(-8, -30), Vector2(16, 30)), Color("a7adb8"))
		draw_rect(Rect2(foot + Vector2(0, -30), Vector2(8, 30)), Color("7e8593"))
		for m in 3:
			draw_rect(Rect2(foot + Vector2(-8 + m * 6, -35), Vector2(4, 6)), Color("a7adb8"))


## The Mists: a hole in the chart, islands hung in it, and the cloud that boils round its rim.
func _mists(w: float, h: float) -> void:
	var c := spot("mists")
	var r := h * 0.27
	for layer in 3:
		var tone: Color = [Color(0.2, 0.22, 0.42), Color(0.36, 0.37, 0.62), Color(0.6, 0.62, 0.84)][layer]
		for k in 22:
			var a := TAU * k / 22.0 + layer * 0.14
			var out := r * (1.0 - layer * 0.1)
			Ink.circle(self, c + Vector2(cos(a) * out * 1.12, sin(a) * out * 0.86) + Vector2(sin(_t * 0.3 + k), cos(_t * 0.25 + k * 2.0)) * 2.5, r * (0.21 + 0.05 * sin(k * 2.3 + layer)), tone)
	Ink.colored_polygon(self, _coast_round(c, Vector2(r * 0.93, r * 0.7), 0.03, 0.03, 0.6), Color(0.07, 0.05, 0.16))
	_glow(c, r * 0.72, Color(0.45, 0.9, 0.95), 0.3 + 0.05 * sin(_t))
	for k in 9:
		var a := TAU * k / 9.0 + 0.2
		var far := r * (0.62 + 0.1 * (k % 2))
		_plate(c + Vector2(cos(a) * far * 1.05, sin(a) * far * 0.78 + sin(_t * 0.7 + k) * 2.0), r * (0.085 + 0.025 * (k % 3)), Color("7d77a8") if k % 2 else Color("5e8f8c"), k)
	for k in 12:
		var a := _t * 0.1 + k * 2.39996
		Ink.circle(self, c + Vector2(cos(a), sin(a) * 0.76) * r * (0.3 + 0.5 * fposmod(k * 0.37, 1.0)), 1.8, Color(0.62, 0.98, 0.95, 0.5 + 0.4 * sin(_t * 1.4 + k)))


## Beyond the Mists: high country, peaks all along it, the Bastion's crag, and Port Vael's flats at its foot.
func _beyond(w: float, h: float) -> void:
	var coast := PackedVector2Array([Vector2(w * 0.7, h * 0.1), Vector2(w * 0.77, h * 0.07), Vector2(w * 0.85, h * 0.09), Vector2(w * 0.93, h * 0.06), Vector2(w + 60.0, h * 0.09), Vector2(w + 60.0, h * 0.9),
		Vector2(w * 0.95, h * 0.93), Vector2(w * 0.88, h * 0.91), Vector2(w * 0.8, h * 0.95), Vector2(w * 0.73, h * 0.925), Vector2(w * 0.655, h * 0.955), Vector2(w * 0.585, h * 0.9), Vector2(w * 0.56, h * 0.81),
		Vector2(w * 0.59, h * 0.72), Vector2(w * 0.64, h * 0.66), Vector2(w * 0.65, h * 0.55), Vector2(w * 0.69, h * 0.47), Vector2(w * 0.665, h * 0.36), Vector2(w * 0.69, h * 0.26), Vector2(w * 0.672, h * 0.17)])
	_land(_worn(coast), Color("b9ab98"), Color("7d8462"), 7.0)
	# Vael's flats, grey-green, wet at low tide.
	var flats := _coast_round(spot("vael") + Vector2(0, 14), Vector2(w * 0.095, h * 0.105), 0.06, 0.04, 2.0)
	Ink.colored_polygon(self, flats, Color("8b9a8c"))
	for k in 6:
		var at := spot("vael") + Vector2((k - 2.5) * w * 0.027, h * (0.092 + 0.012 * (k % 2)))
		Ink.arc(self, at, 9.0, PI * 1.12, PI * 1.88, 8, Color(0.75, 0.92, 0.9, 0.7), 1.6, true)
	# The peaks, those behind first.
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var peaks: Array[Vector3] = []
	for row in 7:
		for k in 5:
			var at := Vector2(w * (0.72 + 0.064 * k + 0.032 * (row % 2) + r.randf_range(-0.02, 0.02)), h * (0.19 + row * 0.1 + r.randf_range(-0.035, 0.035)))
			if at.x < w * 1.02 and at.distance_to(spot("vael")) > h * 0.2:
				peaks.append(Vector3(at.x, at.y, r.randf_range(0.036, 0.085) if k % 2 else r.randf_range(0.06, 0.095)))
	peaks.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	for one in peaks:
		_peak(Vector2(one.x, one.y), h * one.z, Color("756488").lerp(Color("6d6a78"), clampf(one.y / h, 0.0, 1.0)), 0.42 if one.z > 0.06 else 0.3)
	# The valley, green among them, with its river; and the crag the Bastion stands on.
	var valley := spot("mesenlla")
	Ink.colored_polygon(self, _coast_round(valley + Vector2(0, 8), Vector2(MEDAL * 0.95, MEDAL * 0.66), 0.07, 0.04, 0.4), Color("6f9a58"))
	for k in 8:
		var a := TAU * k / 8.0
		_tree(valley + Vector2(cos(a) * MEDAL * 0.78, sin(a) * MEDAL * 0.52 + 14.0), 8.5, Color("3f6d4a"))
	var crag := spot("bastion")
	Ink.colored_polygon(self, _coast_round(crag + Vector2(0, 10), Vector2(MEDAL * 0.86, MEDAL * 0.66), 0.08, 0.05, 1.7), Color("4d4a6e"))
	Ink.arc(self, crag + Vector2(0, 10), MEDAL * 0.7, 0.0, TAU, 40, Color(0.5, 0.85, 0.9, 0.55 + 0.2 * sin(_t * 1.3)), 2.0, true)
	# The lighthouse on its mole, lit.
	var at := Vector2(w * 0.575, h * 0.935)
	draw_line(at + Vector2(0, 0), at + Vector2(w * 0.035, -h * 0.02), Color("8d8a82"), 5.0, true)
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-6, 2), at + Vector2(-4, -28), at + Vector2(4, -28), at + Vector2(6, 2)]), Color("efe6d4"))
	draw_rect(Rect2(at + Vector2(-5, -18), Vector2(10, 5)), Color("b8412f"))
	draw_rect(Rect2(at + Vector2(-4, -34), Vector2(8, 6)), Color("ffd98a"))
	_glow(at + Vector2(0, -31), 26.0, Color(1.0, 0.85, 0.5), 0.45 + 0.2 * sin(_t * 2.0))


## A road (a dotted line) or a portal's path (a glowing, moving dash with a ring at each end).
func _link(a: Vector2, b: Vector2, portal: bool) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.01)
	var start := MEDAL * 0.6
	var end := length - MEDAL * 0.6
	if end <= start:
		return
	var step := 14.0 if portal else 10.0
	var offset := fmod(_t * 18.0, step) if portal else 0.0
	var d := start + offset
	while d < end:
		var p := a + dir * d
		var q := a + dir * minf(d + step * 0.5, end)
		draw_line(p, q, Color(0.78, 0.64, 1.0, 0.95) if portal else Color(GILT, 0.95), 3.4 if portal else 2.4, true)
		d += step
	if portal:
		for at: Vector2 in [a + dir * start, a + dir * end]:
			Ink.arc(self, at, 6.0, 0.0, TAU, 16, Color(0.78, 0.64, 1.0), 2.4, true)


## The sea road off the edge, toward the other view: a dotted line out to sea and an arrow.
func _sea_road(w: float, h: float) -> void:
	var to := _road_tip()
	var from := spot("vael")
	var bend := Vector2(lerpf(from.x, to.x, 0.3), to.y) if view == WORLD else Vector2(to.x, lerpf(from.y, to.y, 0.5))
	var pts := PackedVector2Array()
	for i in 25:
		var f := i / 24.0
		pts.append(from.lerp(bend, f).lerp(bend.lerp(to, f), f))
	var gone := MEDAL * 0.62
	var dash := 0
	for i in pts.size() - 1:
		if pts[i].distance_to(from) < gone:
			continue
		dash += 1
		if dash % 2 == 0:
			draw_line(pts[i], pts[i + 1], Color(GILT, 0.95), 2.2, true)
	var dir := (pts[pts.size() - 1] - pts[pts.size() - 3]).normalized()
	var tip := to
	var side := Vector2(-dir.y, dir.x)
	Ink.colored_polygon(self, PackedVector2Array([tip + dir * 9.0, tip - dir * 6.0 + side * 7.0, tip - dir * 6.0 - side * 7.0]), GILT)


## The crossing on the sea chart: a ship's dotted course from the harbour, round to the island's beach.
func _crossing(a: Vector2, b: Vector2) -> void:
	var land := b + Vector2(0, MEDAL * 0.95) # the beach, on the island's south side
	var bend := Vector2(a.x + (land.x - a.x) * 0.2, land.y + MEDAL * 0.5)
	var pts := PackedVector2Array()
	for i in 41:
		var f := i / 40.0
		pts.append(a.lerp(bend, f).lerp(bend.lerp(land, f), f))
	var shift := fmod(_t * 0.6, 1.0)
	for i in pts.size() - 1:
		if pts[i].distance_to(a) < MEDAL * 0.62:
			continue
		if int(i + shift * 2.0) % 2 == 0:
			draw_line(pts[i], pts[i + 1], Color(GILT, 0.95), 2.2, true)
	# A sail on the way.
	var k := 0.55 + 0.03 * sin(_t * 0.7)
	var boat := a.lerp(bend, k).lerp(bend.lerp(land, k), k)
	_ship(boat, 0.9)


## The Navy's own chart: dark blue vellum ruled in gold, as its navigators engrave them. What it has sailed
## over is drawn and coloured. Its fleet is on the way to the land chosen.
const GILT := Color(0.93, 0.76, 0.42)


func _conquests(w: float, h: float) -> void:
	var rose := Vector2(w * 0.1, h * 0.84)
	_sheet(w, h, rose, Color(0.05, 0.1, 0.2), Color(0.08, 0.19, 0.3))
	_tornada(spot("tornada"), minf(h * 0.135, w * 0.074))
	_gelmar(spot("gelmar"), minf(h * 0.2, w * 0.13))
	_alhora(spot("alhora"), minf(h * 0.2, w * 0.14))
	_rodamon(spot("rodamon"), minf(h * 0.17, w * 0.13))
	_endins(spot("endins"), minf(h * 0.19, w * 0.12))
	_astravale(spot("astravale"), minf(h * 0.215, w * 0.135))
	# The course laid for it, and the fleet along it.
	var from := Vector2(w * 0.13, h * 0.55)
	var land := spot("astravale") + Vector2(-minf(h * 0.215, w * 0.135) * 1.5, h * 0.06)
	var bend := Vector2(w * 0.27, h * 0.68)
	if selected == "gelmar":
		land = spot("gelmar") + Vector2(-w * 0.15, h * 0.0)
		bend = Vector2(w * 0.3, h * 0.02)
	elif selected == "alhora":
		land = spot("alhora") + Vector2(-w * 0.16, h * 0.06)
		bend = Vector2(w * 0.42, h * 0.56)
	elif selected == "rodamon":
		land = spot("rodamon") + Vector2(-w * 0.17, h * 0.02)
		bend = Vector2(w * 0.2, h * 0.78)
	elif selected == "endins":
		land = spot("endins") + Vector2(-w * 0.02, h * 0.2)
		bend = Vector2(w * 0.24, h * 0.62)
	elif selected == "tornada": # and the way back
		from = spot("astravale") + Vector2(-minf(h * 0.215, w * 0.135) * 1.5, h * 0.06)
		land = spot("tornada") + Vector2(minf(h * 0.15, w * 0.085) * 1.7, h * 0.02)
		bend = Vector2(w * 0.33, h * 0.66)
	var course := PackedVector2Array()
	for i in 41:
		var f := i / 40.0
		course.append(from.lerp(bend, f).lerp(bend.lerp(land, f), f))
	for i in course.size() - 1:
		if (i + int(_t * 2.0)) % 2 == 0:
			draw_line(course[i], course[i + 1], Color(GILT, 0.95), 2.2, true)
	for ship in 3:
		var f := 0.38 + ship * 0.18 + 0.015 * sin(_t * 0.5 + ship)
		var at := from.lerp(bend, f).lerp(bend.lerp(land, f), f) + Vector2(0, (ship % 2) * 20.0 - 14.0)
		_airship(at, 1.7 if ship == 1 else 1.2)
	_wind_rose(rose, h * 0.075)
	_frame(w, h)


## What every chart is drawn on, whoever drew it: dark blue vellum, lines curved as on a globe, the winds from
## the rose, and the swell in short engraved strokes.
func _sheet(w: float, h: float, rose: Vector2, deep: Color, shoal: Color) -> void:
	for i in 24:
		var f := i / 23.0
		draw_rect(Rect2(0, h * f - 1.0, w, h / 23.0 + 2.0), deep.lerp(shoal, sin(f * PI)))
	for k in 9:
		var pts := PackedVector2Array()
		for i in 25:
			var f := i / 24.0
			pts.append(Vector2(w * f, h * (0.04 + k * 0.115) + sin(f * PI) * h * 0.05))
		Ink.polyline(self, pts, Color(GILT, 0.09), 1.0, true)
	for k in 13:
		var x := w * (k / 12.0)
		draw_line(Vector2(x, 0), Vector2(lerpf(x, w * 0.5, 0.12), h), Color(GILT, 0.07), 1.0, true)
	for k in 16:
		var a := TAU * k / 16.0
		draw_line(rose, rose + Vector2(cos(a), sin(a)) * w * 1.2, Color(GILT, 0.045), 1.0, true)
	for k in 70:
		var at := Vector2(fposmod(k * 0.6180339, 1.0) * w, fposmod(k * 0.7548776, 1.0) * h)
		var s := 7.0 + (k % 3) * 3.0
		var rise := sin(_t * 0.8 + k) * 1.2
		Ink.arc(self, at + Vector2(0, rise), s, PI * 1.15, PI * 1.85, 6, Color(0.6, 0.8, 0.92, 0.14), 1.2, true)


## Two gold rules and a corner at each end.
func _frame(w: float, h: float) -> void:
	Ink.rect(self, Rect2(Vector2.ONE * 8.0, size - Vector2.ONE * 16.0), Color(GILT, 0.7), false, 1.5)
	Ink.rect(self, Rect2(Vector2.ONE * 13.0, size - Vector2.ONE * 26.0), Color(GILT, 0.35), false, 1.0)
	for k in 4:
		var c := Vector2(13.0 if k % 2 == 0 else w - 13.0, 13.0 if k < 2 else h - 13.0)
		var d := Vector2(1.0 if k % 2 == 0 else -1.0, 1.0 if k < 2 else -1.0)
		Ink.colored_polygon(self, PackedVector2Array([c, c + Vector2(d.x * 18.0, 0), c + Vector2(0, d.y * 18.0)]), Color(GILT, 0.8))


## Land on a chart: its shade on the water, the sand round it, the turf, and the coast in pale ink.
func _land(coast: PackedVector2Array, sand: Color, turf: Color, beach := 6.0) -> void:
	var under := PackedVector2Array()
	for p in coast:
		under.append(p + Vector2(0, 7.0))
	Ink.colored_polygon(self, under, Color(0.03, 0.07, 0.14, 0.75))
	Ink.colored_polygon(self, coast, sand)
	for inner: PackedVector2Array in Geometry2D.offset_polygon(coast, -beach, Geometry2D.JOIN_ROUND):
		Ink.colored_polygon(self, inner, turf)
	Ink.polyline(self, coast + PackedVector2Array([coast[0]]), Color(1.0, 0.97, 0.88, 0.8), 1.8, true)


## A coast given by its corners, worn round by the sea.
func _worn(corners: PackedVector2Array) -> PackedVector2Array:
	var now := corners
	for pass_ in 3:
		var out := PackedVector2Array()
		for i in now.size():
			var a := now[i]
			var b := now[(i + 1) % now.size()]
			var bite := (sin(i * 5.3 + pass_) * 0.05 if pass_ == 0 else 0.0) * (b - a).orthogonal()
			out.append(a.lerp(b, 0.25) + bite)
			out.append(a.lerp(b, 0.75) - bite * 0.6)
		now = out
	return now


func _coast_round(c: Vector2, reach: Vector2, a3: float, b5: float, turn: float, sides := 40) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		var a := TAU * i / sides
		out.append(c + Vector2(cos(a) * reach.x, sin(a) * reach.y) * (1.0 + a3 * sin(a * 3.0 + turn) + b5 * cos(a * 5.0 + turn * 2.0) + 0.02 * sin(a * 11.0 + turn)))
	return out


## A mountain: a lit side, a shaded one, and snow on it.
func _peak(at: Vector2, s: float, rock: Color, snow := 0.38) -> void:
	var top := at + Vector2(s * 0.08, -s * 1.25)
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-s, 0), top, at + Vector2(s * 0.12, 0)]), rock.lightened(0.16))
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(s * 0.12, 0), top, at + Vector2(s * 0.95, 0)]), rock.darkened(0.24))
	if snow > 0.0:
		var l := top.lerp(at + Vector2(-s, 0), snow)
		var m := top.lerp(at + Vector2(s * 0.12, 0), snow * 0.72)
		var r := top.lerp(at + Vector2(s * 0.95, 0), snow)
		Ink.colored_polygon(self, PackedVector2Array([l, top, m]), Color(0.98, 0.98, 1.0))
		Ink.colored_polygon(self, PackedVector2Array([m, top, r]), Color(0.72, 0.8, 0.93))
	Ink.polyline(self, PackedVector2Array([at + Vector2(-s, 0), top, at + Vector2(s * 0.95, 0)]), Color(0.1, 0.1, 0.17, 0.75), 1.4, true)


func _tree(at: Vector2, s: float, leaf: Color) -> void:
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-s * 0.6, 0), at + Vector2(0, -s * 1.5), at + Vector2(s * 0.6, 0)]), leaf)
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(0, 0), at + Vector2(0, -s * 1.5), at + Vector2(s * 0.6, 0)]), leaf.darkened(0.25))


func _house(at: Vector2, s: float, roof := Color("a8553a"), wall := Color("efe2c6")) -> void:
	draw_rect(Rect2(at + Vector2(-s * 0.5, -s * 0.6), Vector2(s, s * 0.6)), wall)
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-s * 0.68, -s * 0.6), at + Vector2(0, -s * 1.15), at + Vector2(s * 0.68, -s * 0.6)]), roof)


## A ship under two sails, on its course.
func _ship(at: Vector2, s: float) -> void:
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-13, -1) * s, at + Vector2(14, -2) * s, at + Vector2(8, 5) * s, at + Vector2(-8, 5) * s]), Color(0.42, 0.27, 0.16))
	draw_line(at + Vector2(-13, -1) * s, at + Vector2(14, -2) * s, Color(0.93, 0.72, 0.32), 1.5 * s)
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-9, -4) * s, at + Vector2(-2, -19) * s, at + Vector2(0, -4) * s]), Color(0.94, 0.89, 0.78))
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(1, -4) * s, at + Vector2(2, -22) * s, at + Vector2(12, -5) * s]), Color(0.99, 0.96, 0.88))


## Astravale: seven plates of a broken continent round their star, over a hole in the chart's sea.
func _astravale(c: Vector2, ar: float) -> void:
	# The bank of cloud it hangs over: two layers of the same round heads, the far one in shade.
	for layer in 3:
		var tone: Color = [Color(0.36, 0.5, 0.64), Color(0.64, 0.77, 0.87), Color(0.9, 0.95, 0.98)][layer]
		var drop := ar * (0.62 - layer * 0.1)
		for k in 17:
			var f := k / 16.0
			var x := (f * 2.0 - 1.0) * ar * (2.0 - layer * 0.16)
			var tall := sqrt(maxf(0.0, 1.0 - pow(absf(f * 2.0 - 1.0), 2.2)))
			var r := ar * (0.2 + 0.26 * tall + 0.06 * sin(k * 2.7 + layer * 1.3))
			Ink.circle(self, c + Vector2(x + sin(_t * 0.25 + k + layer) * 2.0, drop + ar * 0.62 * tall * (0.55 + 0.45 * sin(k * 1.9 + layer))), r, tone)
	_glow(c, ar * 1.5, Color(1.0, 0.86, 0.55), 0.3 + 0.05 * sin(_t * 0.9))
	var tops: Array[Vector2] = []
	for k in 6:
		var a := TAU * k / 6.0 + PI / 6.0
		tops.append(c + Vector2(cos(a) * ar * 1.22, sin(a) * ar * 0.86 + sin(_t * 0.6 + k * 1.4) * 2.0))
	for k in 6:
		draw_line(tops[k], tops[(k + 1) % 6], Color(0.96, 0.92, 0.82, 0.9), 3.5, true)
		draw_line(tops[k], c, Color(0.96, 0.92, 0.82, 0.7), 3.5, true)
	const GROUND: Array[Color] = [Color("e59db6"), Color("d9c08c"), Color("c98a3e"), Color("5f9a49"), Color("9caa52"), Color("6bb6b0")] # the Orchard, the Quay, the Foundry, the Court, the Observatory, the Lake
	for k: int in [4, 3, 5, 0, 2, 1]:
		_plate(tops[k], ar * 0.43, GROUND[k], k)
	_plate(c, ar * 0.52, Color("d9cdb2"), 6)
	for k in 7: # what the star broke into, hung round the middle
		var a := _t * 0.12 + TAU * k / 7.0
		var at := c + Vector2(cos(a) * ar * 0.72, sin(a) * ar * 0.44 - ar * 0.1)
		Ink.colored_polygon(self, PackedVector2Array([at + Vector2(0, -7), at + Vector2(3.5, 0), at + Vector2(0, 7), at + Vector2(-3.5, 0)]), Color(1.0, 0.9, 0.62))


## Gelmar: a white sea, cracked, with the star of the fort in it, and what lies frozen round it.
func _gelmar(c: Vector2, ar: float) -> void:
	var shelf := PackedVector2Array()
	const SIDES := 34
	for i in SIDES:
		var a := TAU * i / SIDES
		shelf.append(c + Vector2(cos(a) * ar * 1.7, sin(a) * ar * 1.02) * (1.0 + 0.08 * sin(a * 5.0 + 1.0) + 0.07 * (float(i * 7 % 5) / 5.0 - 0.5)))
	var under := PackedVector2Array()
	for p in shelf:
		under.append(p + Vector2(0, ar * 0.09))
	Ink.colored_polygon(self, under, Color(0.24, 0.46, 0.6))
	Ink.colored_polygon(self, shelf, Color(0.76, 0.88, 0.95))
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		var from := c + Vector2(cos(a) * ar * 0.75, sin(a) * ar * 0.46)
		var mid := c + Vector2(cos(a + 0.1) * ar * 1.15, sin(a + 0.1) * ar * 0.7)
		var to := c + Vector2(cos(a - 0.04) * ar * 1.55, sin(a - 0.04) * ar * 0.92)
		Ink.polyline(self, PackedVector2Array([from, mid, to]), Color(0.34, 0.58, 0.72, 0.85), 1.6, true)
	for k in 5: # bergs at its rim, and a ship held in it
		var a := TAU * k / 5.0 + 0.75
		var p := c + Vector2(cos(a) * ar * 1.42, sin(a) * ar * 0.82)
		var s := ar * (0.13 + 0.04 * (k % 2))
		Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-s, s * 0.5), p + Vector2(-s * 0.2, -s), p + Vector2(s * 0.3, -s * 0.5), p + Vector2(s, s * 0.5)]), Color(0.5, 0.74, 0.86))
		Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-s, s * 0.5), p + Vector2(-s * 0.2, -s), p + Vector2(0, s * 0.5)]), Color(0.9, 0.97, 1.0))
	var star := PackedVector2Array()
	for k in 12:
		var a := -PI * 0.5 + TAU * k / 12.0
		star.append(c + Vector2(cos(a), sin(a) * 0.62) * ar * (0.92 if k % 2 == 0 else 0.62))
	Ink.colored_polygon(self, star, Color(0.36, 0.38, 0.48))
	Ink.polyline(self, star + PackedVector2Array([star[0]]), Color(0.95, 0.9, 0.8), 2.2, true)
	_glow(c, ar * 0.8, Color(1.0, 0.8, 0.45), 0.3 + 0.06 * sin(_t * 1.3))


## Alhora: the sand, and the city in it, half of it standing.
func _alhora(c: Vector2, ar: float) -> void:
	var coast := PackedVector2Array()
	const SIDES := 40
	for i in SIDES:
		var a := TAU * i / SIDES
		coast.append(c + Vector2(cos(a) * ar * 1.6, sin(a) * ar * 1.04) * (1.0 + 0.08 * sin(a * 3.0 + 2.0) + 0.05 * cos(a * 7.0)))
	Ink.colored_polygon(self, coast, Color("c79a5c"))
	Ink.polyline(self, coast + PackedVector2Array([coast[0]]), Color("f3dcae"), 1.8, true)
	for k in 16:
		var a := k * 2.39996
		var p := c + Vector2(cos(a) * ar * 1.45, sin(a) * ar * 0.9) * sqrt((k + 3.0) / 19.0)
		Ink.arc(self, p, ar * 0.16, PI * 1.08, PI * 1.8, 10, Color("8f6636"), 1.7, true)
		Ink.arc(self, p + Vector2(ar * 0.12, 3), ar * 0.12, PI * 1.08, PI * 1.8, 8, Color("eccb91"), 1.4, true)
	for k in 9: # white houses on one side, stumps on the other
		var x := (k - 4) * ar * 0.24
		var foot := c + Vector2(x, ar * -0.22 + ar * 0.1 * cos(k * 1.4))
		if k < 5:
			var tall := ar * (0.34 + 0.1 * (k * 3 % 4))
			draw_rect(Rect2(foot - Vector2(ar * 0.1, tall), Vector2(ar * 0.2, tall)), Color("f6ecd8"))
			draw_rect(Rect2(foot - Vector2(ar * 0.1, tall), Vector2(ar * 0.2, ar * 0.05)), Color("2a7ea8"))
			Ink.circle(self, foot - Vector2(0, tall * 0.5), 2.4, Color(1.0, 0.72, 0.3))
		else:
			var tall := ar * (0.12 + 0.07 * (k % 3))
			Ink.colored_polygon(self, PackedVector2Array([foot + Vector2(-ar * 0.1, 0), foot + Vector2(-ar * 0.1, -tall), foot + Vector2(0, -tall * 0.55), foot + Vector2(ar * 0.05, -tall * 1.3), foot + Vector2(ar * 0.1, 0)]), Color("a97a45"))


## Rodamón: the land its road crosses, wood and salt and steppe, and the beast on it with the town on its back, walking.
func _rodamon(c: Vector2, ar: float) -> void:
	var coast := PackedVector2Array()
	const SIDES := 44
	for i in SIDES:
		var a := TAU * i / SIDES
		coast.append(c + Vector2(cos(a) * ar * 2.0, sin(a) * ar * 0.92) * (1.0 + 0.09 * sin(a * 3.0 + 0.6) + 0.06 * cos(a * 6.0 + 1.0)))
	Ink.colored_polygon(self, coast, Color("7f8f55"))
	Ink.polyline(self, coast + PackedVector2Array([coast[0]]), Color("e6dfae"), 1.8, true)
	for k in 22: # pines in the west
		var p := c + Vector2(-ar * (1.75 - 0.72 * fposmod(k * 0.618, 1.0)), ar * (fposmod(k * 0.7548, 1.0) - 0.45) * 0.95)
		var s := ar * 0.09
		Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-s * 0.7, 0), p + Vector2(0, -s * 2.1), p + Vector2(s * 0.7, 0)]), Color("2f5a3c").lightened(0.06 * (k % 3)))
	for k in 7: # and hills on the way
		var p := c + Vector2(-ar * 0.75 + k * ar * 0.4, ar * (0.58 if k % 2 else -0.42))
		var s := ar * (0.13 + 0.03 * (k % 3))
		Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-s * 1.3, 0), p + Vector2(-s * 0.2, -s), p + Vector2(s * 0.4, -s * 0.7), p + Vector2(s * 1.4, 0)]), Color("b59a63"))
	var road := PackedVector2Array()
	for i in 25:
		var u := i / 24.0
		road.append(c + Vector2(lerpf(-ar * 1.7, ar * 1.75, u), ar * (0.32 + 0.16 * sin(u * 9.0))))
	for i in 24:
		if i % 2 == 0:
			draw_line(road[i], road[i + 1], Color("f3e6bd"), 2.2, true)
	var step := _t * 1.43
	var at := c + Vector2(ar * 1.02, ar * 0.1 + sin(step * 2.0) * 0.8)
	for k in 4: # its legs, two and two
		var swing := sin(step + (0.0 if k % 2 else PI)) * ar * 0.07
		var hip := at + Vector2((-0.38 + k * 0.25) * ar, 0)
		draw_line(hip, hip + Vector2(swing, ar * 0.32), Color("4c5648"), ar * 0.12, true)
	var neck := at + Vector2(ar * 0.58, -ar * 0.02)
	draw_line(at + Vector2(ar * 0.4, 0), neck + Vector2(ar * 0.16, -ar * 0.08), Color("5c6857"), ar * 0.15, true)
	Ink.circle(self, neck + Vector2(ar * 0.2, -ar * 0.1), ar * 0.1, Color("67745f"))
	Ink.arc(self, neck + Vector2(ar * 0.18, -ar * 0.2), ar * 0.12, PI * 1.05, PI * 1.9, 8, Color("e0d5b4"), 2.6, true)
	var shell := PackedVector2Array()
	for i in 15:
		var a := PI + PI * i / 14.0
		shell.append(at + Vector2(cos(a) * ar * 0.56, sin(a) * ar * 0.24 + ar * 0.06))
	Ink.colored_polygon(self, shell, Color("6b5636"))
	Ink.polyline(self, shell, Color("c9b37c"), 1.6, true)
	draw_rect(Rect2(at + Vector2(-ar * 0.36, -ar * 0.3), Vector2(ar * 0.72, ar * 0.14)), Color("7a5230"))
	for k in 5: # the town over its wall
		var foot := at + Vector2((-0.27 + k * 0.135) * ar, -ar * 0.29)
		var tall := ar * (0.1 + 0.05 * (k * 3 % 4) / 2.0)
		draw_rect(Rect2(foot - Vector2(ar * 0.05, tall), Vector2(ar * 0.1, tall)), Color("efe6d0"))
		Ink.colored_polygon(self, PackedVector2Array([foot + Vector2(-ar * 0.07, -tall), foot + Vector2(0, -tall - ar * 0.09), foot + Vector2(ar * 0.07, -tall)]), Color("b8482e") if k % 2 else Color("c39a4e"))
	_glow(at + Vector2(0, -ar * 0.34), ar * 0.5, Color(1.0, 0.86, 0.55), 0.3 + 0.05 * sin(_t * 1.1))


## Endins: a ring of peaks in the north, and the hollow under them drawn as the Navy's surveyors do, cut open: its six
## regions round the tower, and the night going round them.
func _endins(c: Vector2, ar: float) -> void:
	var coast := PackedVector2Array()
	const SIDES := 44
	for i in SIDES:
		var a := TAU * i / SIDES
		coast.append(c + Vector2(cos(a) * ar * 1.75, sin(a) * ar * 1.02) * (1.0 + 0.08 * sin(a * 3.0 + 2.0) + 0.06 * cos(a * 5.0 + 0.4)))
	Ink.colored_polygon(self, coast, Color("76807c"))
	Ink.polyline(self, coast + PackedVector2Array([coast[0]]), Color("e4e6da"), 1.8, true)
	for k in 26: # the peaks, the far ones first
		var a := -PI * 0.5 + (PI * (k / 25.0)) * (1.0 if k % 2 else -1.0)
		var p := c + Vector2(cos(a) * ar * 1.32, sin(a) * ar * 0.74)
		var s := ar * (0.17 + 0.06 * ((k * 7) % 5) / 4.0)
		Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-s, s * 0.55), p + Vector2(0, -s), p + Vector2(s, s * 0.55)]), Color("55605f"))
		Ink.colored_polygon(self, PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, s * 0.55), p + Vector2(s * 0.1, s * 0.55)]), Color("414b4d"))
		Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-s * 0.36, -s * 0.42), p + Vector2(0, -s), p + Vector2(s * 0.36, -s * 0.42), p + Vector2(0, -s * 0.22)]), Color(0.92, 0.95, 0.97))
	var r := ar * 0.66
	Ink.circle(self, c, r + 5.0, Color("2b2622"))
	Ink.circle(self, c, r + 2.5, Color(GILT, 0.9))
	const REGIONS: Array[Color] = [Color("e3ad3a"), Color("e9e2d2"), Color("74b38e"), Color("8f9a52"), Color("a68fd6"), Color("b98a52")]
	for k in 6:
		var fan := PackedVector2Array([c])
		for i in 9:
			fan.append(c + Vector2.from_angle(TAU * (k + i / 8.0) / 6.0) * r)
		Ink.colored_polygon(self, fan, REGIONS[k])
	for k in 3:
		Ink.arc(self, c, r * (0.52 + 0.17 * k), 0.0, TAU, 48, Color(0.25, 0.18, 0.1, 0.35), 1.2, true)
	var lid := _t * 0.12
	var dark := PackedVector2Array()
	for i in 25:
		dark.append(c + Vector2.from_angle(lid + PI * i / 24.0) * r)
	Ink.colored_polygon(self, dark, Color(0.04, 0.07, 0.24, 0.74))
	for k in 16: # and its windows
		var a := lid + PI * (0.06 + 0.88 * fposmod(k * 0.618, 1.0))
		Ink.circle(self, c + Vector2.from_angle(a) * r * (0.4 + 0.52 * fposmod(k * 0.7548, 1.0)), 1.2, Color(1.0, 0.82, 0.45))
	draw_line(dark[0], dark[24], GILT, 2.0, true)
	_glow(c, r * 0.9, Color(1.0, 0.86, 0.5), 0.4)
	Ink.circle(self, c, r * 0.17, Color(1.0, 0.94, 0.76))
	Ink.arc(self, c, r * 0.24, lid, lid + PI, 18, Color("2c3350"), 5.0, true)


## Tornada, where every course on this chart begins: a round city on its rock, three levels of it one on another, its
## harbour in the air; and over it, since the last voyage, a hole in the sky.
func _tornada(c: Vector2, ar: float) -> void:
	_glow(c, ar * 2.0, GILT, 0.16)
	const SIDES := 40
	const TIERS := [[1.5, 0.84, 0.0, Color("8f7c58"), Color("c9b184")], [1.02, 0.56, 0.2, Color("9a8662"), Color("dcc79c")], [0.52, 0.28, 0.42, Color("a8926c"), Color("eadcb8")]]
	for tier in 3:
		var t: Array = TIERS[tier]
		var up := Vector2(0, -ar * float(t[2]))
		var top := PackedVector2Array()
		var side := PackedVector2Array()
		for i in SIDES:
			var d := Vector2(cos(TAU * i / SIDES) * ar * float(t[0]), sin(TAU * i / SIDES) * ar * float(t[1])) * (1.0 + (0.05 * sin(TAU * i / SIDES * 5.0 + 1.0) if tier == 0 else 0.0))
			top.append(c + up + d)
			side.append(c + up + d + Vector2(0, ar * (0.2 if tier else 0.34)))
		Ink.colored_polygon(self, side, t[3])
		Ink.colored_polygon(self, top, t[4])
		Ink.polyline(self, top + PackedVector2Array([top[0]]), Color("efe4cb"), 1.4, true)
		var many: int = [22, 14, 0][tier]
		for k in many: # its streets, blue and red, half of them alight
			var a := TAU * (k + 0.5) / many
			var r := (float(t[0]) + float(TIERS[tier + 1][0])) * 0.5
			var ry := (float(t[1]) + float(TIERS[tier + 1][1])) * 0.5
			var at := c + up + Vector2(cos(a) * ar * r, sin(a) * ar * ry)
			var s := ar * 0.085
			var hurt := k % 5 == 2
			draw_rect(Rect2(at + Vector2(-s, -s * 1.4), Vector2(s * 2.0, s * 1.7)), Color("5b4a44") if hurt else Color("f0e6cf"))
			Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-s * 1.25, -s * 1.4), at + Vector2(0, -s * 2.7), at + Vector2(s * 1.25, -s * 1.4)]), Color("3a2c2c") if hurt else Color("2f5f9f") if tier else Color("a8553a"))
			if hurt:
				_glow(at + Vector2(0, -s), s * 3.0, Color(1.0, 0.5, 0.2), 0.3 + 0.08 * sin(_t * 3.0 + k))
	var hall := c + Vector2(0, -ar * 0.42)
	draw_rect(Rect2(hall + Vector2(-ar * 0.24, -ar * 0.3), Vector2(ar * 0.48, ar * 0.34)), Color("f4ead2"))
	for k in 4:
		draw_rect(Rect2(hall + Vector2(-ar * 0.2 + k * ar * 0.115, -ar * 0.24), Vector2(ar * 0.05, ar * 0.22)), Color("b9a37c"))
	Ink.colored_polygon(self, _dome(hall + Vector2(0, -ar * 0.3), ar * 0.2), Color("2f62a6"))
	Ink.colored_polygon(self, PackedVector2Array([hall + Vector2(-ar * 0.03, -ar * 0.48), hall + Vector2(0, -ar * 0.78), hall + Vector2(ar * 0.03, -ar * 0.48)]), GILT)
	var hole := c + Vector2(ar * 1.0, -ar * 1.06) # the hole
	_glow(hole, ar * 0.95, Color(1.0, 0.5, 0.2), 0.5 + 0.06 * sin(_t * 1.3))
	var torn := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22.0
		torn.append(hole + Vector2(cos(a) * ar * 0.42, sin(a) * ar * 0.34) * (1.0 + (0.2 if i % 2 else -0.08) + 0.05 * sin(_t * 1.7 + i)))
	Ink.colored_polygon(self, torn, Color("ff9a3c"))
	Ink.circle(self, hole, ar * 0.27, Color("5a1c16"))
	Ink.colored_polygon(self, PackedVector2Array([hole + Vector2(-ar * 0.2, ar * 0.12), hole + Vector2(-ar * 0.2, -ar * 0.02), hole + Vector2(-ar * 0.1, -ar * 0.02), hole + Vector2(-ar * 0.1, -ar * 0.16), hole + Vector2(-ar * 0.04, -ar * 0.16), hole + Vector2(-ar * 0.04, ar * 0.02), hole + Vector2(ar * 0.1, -ar * 0.08), hole + Vector2(ar * 0.1, ar * 0.02), hole + Vector2(ar * 0.2, -ar * 0.04), hole + Vector2(ar * 0.2, ar * 0.12)]), Color("1c0a0c"))


static func _dome(at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 13:
		out.append(at + Vector2(-cos(PI * i / 12.0) * r, -sin(PI * i / 12.0) * r * 1.05))
	return out


## A compass rose, eight points.
func _wind_rose(at: Vector2, r: float) -> void:
	Ink.circle(self, at, r * 1.25, Color(0.05, 0.1, 0.2, 0.85))
	Ink.arc(self, at, r * 1.25, 0.0, TAU, 48, Color(GILT, 0.8), 1.5, true)
	Ink.arc(self, at, r * 1.05, 0.0, TAU, 48, Color(GILT, 0.35), 1.0, true)
	for k in 8:
		var a := -PI * 0.5 + TAU * k / 8.0
		var far := r * (1.2 if k % 2 == 0 else 0.72)
		var tip := at + Vector2(cos(a), sin(a)) * far
		var side := Vector2(-sin(a), cos(a)) * r * (0.17 if k % 2 == 0 else 0.11)
		Ink.colored_polygon(self, PackedVector2Array([tip, at + side, at]), GILT)
		Ink.colored_polygon(self, PackedVector2Array([tip, at, at - side]), GILT.darkened(0.45))
	draw_string(UiTheme.bold_font(), at + Vector2(-6, -r * 1.36), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GILT)


## One plate of the broken land: its turf, its pale cliff, and the torn root under it.
func _plate(at: Vector2, wide: float, turf: Color, seed: int) -> void:
	var top := PackedVector2Array()
	const SIDES := 24
	for i in SIDES:
		var a := TAU * i / SIDES
		var r := wide * (1.0 + 0.09 * sin(a * 3.0 + seed * 1.7) + 0.05 * cos(a * 5.0 + seed))
		top.append(at + Vector2(cos(a) * r, sin(a) * r * 0.56))
	# Under the near half of its rim: a bed of pale stone, and the root, a facet to each side of the rim.
	for i in SIDES / 2:
		var p := top[i]
		var q := top[i + 1]
		var x0 := (p.x - at.x) / wide
		var x1 := (q.x - at.x) / wide
		var low0 := Vector2(at.x + (p.x - at.x) * 0.92, p.y + wide * (0.14 + 0.72 * maxf(0.0, 1.0 - absf(x0)) * (0.8 + 0.25 * sin(i * 2.4 + seed))))
		var low1 := Vector2(at.x + (q.x - at.x) * 0.92, q.y + wide * (0.14 + 0.72 * maxf(0.0, 1.0 - absf(x1)) * (0.8 + 0.25 * sin((i + 1) * 2.4 + seed))))
		var tone := Color("b98f66").darkened(0.1 * (i % 2) + 0.1 * maxf(0.0, x0))
		draw_primitive(PackedVector2Array([p, q, low1, low0]), PackedColorArray([tone, tone, tone, tone]), PackedVector2Array())
		var bed := Vector2(0, wide * 0.14)
		var pale := Color("e6cfa4").darkened(0.06 * (i % 2))
		draw_primitive(PackedVector2Array([p, q, q + bed, p + bed]), PackedColorArray([pale, pale, pale, pale]), PackedVector2Array())
	Ink.colored_polygon(self, top, turf)
	Ink.polyline(self, top + PackedVector2Array([top[0]]), Color(1.0, 0.97, 0.88, 0.8), 1.8, true)


func _airship(at: Vector2, s: float) -> void:
	var skin := PackedVector2Array()
	for i in 18:
		var turn := TAU * i / 18.0
		skin.append(at + Vector2(cos(turn) * 17.0, sin(turn) * 6.5 - 10.0) * s)
	Ink.colored_polygon(self, skin, Color(0.94, 0.89, 0.78))
	draw_line(at + Vector2(-14, -10) * s, at + Vector2(14, -10) * s, Color(0.16, 0.3, 0.62), 2.6 * s)
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-9, -1) * s, at + Vector2(10, -1) * s, at + Vector2(6, 4) * s, at + Vector2(-6, 4) * s]), Color(0.4, 0.25, 0.15))
	draw_line(at + Vector2(-9, -1) * s, at + Vector2(10, -1) * s, Color(0.93, 0.72, 0.32), 1.4 * s)


## The Archipelago of the Forgotten Gods: Port Vael's coast in its corner, and each god's island as it is, on
## the same vellum as the other charts.
func _archipelago(w: float, h: float) -> void:
	_sheet(w, h, Vector2(w * 0.09, h * 0.84), Color(0.04, 0.12, 0.2), Color(0.07, 0.24, 0.31))
	_glow(Vector2(w * 0.85, h * 0.4), h * 0.7, Color(0.6, 0.45, 0.85), 0.1) # the gods' twilight to the east
	# Port Vael's coast, its lighthouse on the mole.
	_land(_worn(PackedVector2Array([Vector2(-60, -60), Vector2(w * 0.36, -60), Vector2(w * 0.325, h * 0.04), Vector2(w * 0.28, h * 0.06), Vector2(w * 0.265, h * 0.13), Vector2(w * 0.225, h * 0.2), Vector2(w * 0.225, h * 0.29),
		Vector2(w * 0.17, h * 0.365), Vector2(w * 0.11, h * 0.37), Vector2(w * 0.07, h * 0.43), Vector2(-60, h * 0.44)])), Color("b9ab98"), Color("7f8b6c"), 7.0)
	for k in 6:
		_house(spot("vael") + Vector2(cos(TAU * k / 6.0) * MEDAL * 0.8, sin(TAU * k / 6.0) * MEDAL * 0.62 + 6.0), 11.0, Color("5c6f82"))
	var light := Vector2(w * 0.268, h * 0.235)
	draw_line(light + Vector2(-w * 0.045, -h * 0.01), light + Vector2(4, 0), Color("8d8a82"), 5.0, true)
	Ink.colored_polygon(self, PackedVector2Array([light + Vector2(-5, 2), light + Vector2(-3.5, -24), light + Vector2(3.5, -24), light + Vector2(5, 2)]), Color("efe6d4"))
	draw_rect(Rect2(light + Vector2(-4, -15), Vector2(8, 4)), Color("b8412f"))
	_glow(light + Vector2(0, -27), 24.0, Color(1.0, 0.85, 0.5), 0.5 + 0.2 * sin(_t * 2.0))
	var r := MEDAL * 1.05
	_isle_of_fontanova(spot("fontanova"), r)
	_isle_of_thalys(spot("thalys"), r)
	_isle_of_selvaria(spot("selvaria"), MEDAL * 0.74)
	_isle_of_campanara(spot("campanara"), MEDAL * 0.88)
	_wind_rose(Vector2(w * 0.09, h * 0.84), h * 0.075)
	_frame(w, h)


## White rock and olive groves, terraces down to the water, and the Acropolis over the north of it.
func _isle_of_fontanova(c: Vector2, r: float) -> void:
	_land(_coast_round(c, Vector2(r * 1.36, r * 0.98), 0.11, 0.05, 1.0), Color("ecd9a8"), Color("8fa45a"), 8.0)
	for k in 3:
		Ink.arc(self, c + Vector2(-r * 0.1, -r * 0.12), r * (0.66 + 0.11 * k), PI * 0.22, PI * 0.78, 26, Color("cfc392"), 2.2, true)
	for k in 14:
		var a := k * 2.39996
		_tree(c + Vector2(cos(a) * r * 1.02, sin(a) * r * 0.66) * sqrt((k + 5.0) / 19.0), 7.0, Color("5d7a44"))
	var crag := c + Vector2(r * 0.1, -r * 0.6)
	Ink.colored_polygon(self, PackedVector2Array([crag + Vector2(-r * 0.46, r * 0.14), crag + Vector2(-r * 0.3, -r * 0.14), crag + Vector2(r * 0.32, -r * 0.16), crag + Vector2(r * 0.48, r * 0.14)]), Color("b09a78"))
	Ink.colored_polygon(self, PackedVector2Array([crag + Vector2(r * 0.05, r * 0.14), crag + Vector2(r * 0.02, -r * 0.15), crag + Vector2(r * 0.32, -r * 0.16), crag + Vector2(r * 0.48, r * 0.14)]), Color("8a7659"))
	var top := crag + Vector2(0, -r * 0.15)
	draw_rect(Rect2(top + Vector2(-19, -4), Vector2(38, 4)), Color("f6eedb"))
	for k in 6:
		draw_rect(Rect2(top + Vector2(-17 + k * 6, -19), Vector2(3, 15)), Color("f6eedb"))
	Ink.colored_polygon(self, PackedVector2Array([top + Vector2(-20, -19), top + Vector2(0, -30), top + Vector2(20, -19)]), Color("d8674a"))
	_glow(top + Vector2(0, -12), 22.0, Color(0.8, 0.55, 1.0), 0.35 + 0.15 * sin(_t * 1.6))


## The farmland of the harvest god, in strips of every crop.
func _isle_of_thalys(c: Vector2, r: float) -> void:
	_land(_coast_round(c, Vector2(r * 1.22, r * 0.84), 0.1, 0.07, 2.2), Color("e0b878"), Color("93994a"), 7.0)
	for k in 10:
		var f := (k % 5) - 2.0
		var at := c + Vector2(f * r * 0.4 - 10.0, (r * 0.3 if k < 5 else -r * 0.62) + absf(f) * (-7.0 if k < 5 else 9.0))
		var crop: Color = [Color("d9b24a"), Color("b9743f"), Color("a7b04e")][k % 3]
		Ink.colored_polygon(self, PackedVector2Array([at, at + Vector2(r * 0.31, -4), at + Vector2(r * 0.34, r * 0.2), at + Vector2(r * 0.03, r * 0.24)]), crop)
		for q in 4:
			draw_line(at + Vector2(r * 0.08 * q + 3, 1), at + Vector2(r * 0.08 * q + 6, r * 0.21), crop.darkened(0.25), 1.3, true)
	for k in 5:
		_house(c + Vector2(cos(TAU * k / 5.0 + 0.6) * r * 0.86, sin(TAU * k / 5.0 + 0.6) * r * 0.5 + 6.0), 11.0, Color("c9823f"))
	_glow(c, r * 0.72, Color("f9a555"), 0.23 + 0.12 * sin(_t * 1.5))


## Venadora's forest: pines to the water's edge, the Heart Oak's green light, one lodge's fire.
func _isle_of_selvaria(c: Vector2, r: float) -> void:
	_land(_coast_round(c, Vector2(r * 1.08, r * 0.86), 0.05, 0.06, 0.5), Color("b9a06c"), Color("33593a"), 6.0)
	for k in 34:
		var a := k * 2.39996
		var at := c + Vector2(cos(a) * r, sin(a) * r * 0.78) * sqrt((k + 0.5) / 34.0) * 0.86
		_tree(at + Vector2(0, 5), 8.5, Color("5b8f4e") if k % 3 else Color("7aa85c"))
	_glow(c, r * 0.66, Color(0.6, 0.95, 0.45), 0.22 + 0.1 * sin(_t * 1.2))
	_glow(c + Vector2(r * 0.62, r * 0.42), 14.0, Color(1.0, 0.7, 0.35), 0.6 + 0.2 * sin(_t * 2.4))


## The island of bells: whitewash and terracotta under a tall tower, fires off its east, lights of the fleet.
func _isle_of_campanara(c: Vector2, r: float) -> void:
	_land(_coast_round(c, Vector2(r * 1.2, r * 0.82), 0.07, 0.05, 1.1), Color("e2cc97"), Color("93a45c"), 7.0)
	for k in 18:
		var a := k * 2.39996
		_house(c + Vector2(cos(a) * r * 0.92, sin(a) * r * 0.6) * sqrt((k + 4.0) / 22.0) + Vector2(0, 7), 11.0, Color("c0603c"), Color("f6eedd"))
	var spire := c + Vector2(r * 0.72, -r * 0.18)
	draw_rect(Rect2(spire + Vector2(-7, -36), Vector2(14, 36)), Color("f4ead2"))
	draw_rect(Rect2(spire + Vector2(1, -36), Vector2(6, 36)), Color("d2c3a0"))
	Ink.colored_polygon(self, PackedVector2Array([spire + Vector2(-9, -36), spire + Vector2(0, -53), spire + Vector2(9, -36)]), Color("5f9a86"))
	Ink.circle(self, spire + Vector2(0, -27), 4.0, GILT)
	_glow(spire + Vector2(0, -26), r * 0.4, Color(1.0, 0.72, 0.35), 0.3 + 0.1 * sin(_t * 2.0))
	for k in 3:
		_glow(c + Vector2(r * (1.22 + 0.08 * k), r * (0.1 + k * 0.24)), 12.0, Color(1.0, 0.5, 0.2), 0.5 + 0.2 * sin(_t * 3.0 + k))
	for k in 2:
		var a := _t * 0.25 + k * PI
		_airship(c + Vector2(cos(a) * r * 1.05, sin(a) * r * 0.3 - r * 0.72), 0.95)
