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
const SKY_SPOTS := {"astravale": Vector2(0.55, 0.4), "gelmar": Vector2(0.85, 0.2), "alhora": Vector2(0.82, 0.7)}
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
		_road.position = Vector2(size.x - _road.size.x - 6.0, size.y - _road.size.y - 2.0) if view == WORLD else Vector2(30.0, 4.0)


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


func _known_world(w: float, h: float) -> void:
	# The night over the known world; to the north-east, the twilight beyond the Mists.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.11))
	_glow(Vector2(w * 0.82, h * 0.36), h * 0.55, Color(0.96, 0.56, 0.34), 0.16)
	_glow(Vector2(w * 0.5, h * 0.42), h * 0.34, Color(0.42, 0.28, 0.8), 0.22)
	var r := RandomNumberGenerator.new()
	r.seed = 2022
	for i in 70:
		var at := Vector2(r.randf() * w, r.randf() * h)
		Ink.circle(self, at, 1.0 + r.randf(), Color(1, 1, 1, 0.12 + 0.12 * sin(_t * 1.2 + i)))
	_lowland(w, h)
	_coast(w, h)
	_mists(w, h)
	_beyond(w, h)


func _glow(at: Vector2, radius: float, col: Color, strength: float) -> void:
	const STEPS := 14
	for i in STEPS:
		Ink.circle(self, at, radius * (1.0 - float(i) / STEPS), Color(col, strength / STEPS * 1.6))


## The Village's lowland: a rolling edge of land, a river winding through, fields and roofs.
func _lowland(w: float, h: float) -> void:
	var land := PackedVector2Array([Vector2(0, h)])
	for i in 13:
		var f := i / 12.0
		var x := lerpf(0.0, w * 0.5, f)
		var y := lerpf(h * 0.52, h * 0.96, f * f) + sin(f * 11.0) * h * 0.025
		land.append(Vector2(x, y))
	land.append(Vector2(w * 0.5, h))
	Ink.colored_polygon(self, land, Color(0.12, 0.17, 0.15))
	var river := PackedVector2Array()
	for i in 21:
		var f := i / 20.0
		river.append(Vector2(lerpf(w * 0.02, w * 0.3, f), h * (0.56 + 0.44 * f) + sin(f * 9.0) * h * 0.03))
	Ink.polyline(self, river, Color(0.24, 0.42, 0.58), 5.0, true)
	for i in 5:
		draw_rect(Rect2(Vector2(w * (0.12 + 0.025 * i), h * (0.6 + 0.02 * (i % 2))), Vector2(8, 7)), Color(0.85, 0.72, 0.45, 0.5))


## The grey-green coast below the Valleys, with a lighthouse on the breakwater.
func _coast(w: float, h: float) -> void:
	var sea := PackedVector2Array([Vector2(w * 0.46, h), Vector2(w, h)])
	for i in 8:
		var f := i / 8.0
		sea.append(Vector2(lerpf(w, w * 0.46, f), lerpf(h * 0.67, h, f) + sin(f * 7.0) * h * 0.02))
	Ink.colored_polygon(self, sea, Color(0.07, 0.16, 0.18))
	for i in 7:
		var y := h * (0.73 + i * 0.035)
		var x0 := w * (0.95 - i * 0.062)
		var x1 := w * 0.99
		if x1 <= x0:
			continue
		var pts := PackedVector2Array()
		for k in 13:
			var f := k / 12.0
			pts.append(Vector2(lerpf(x0, x1, f), y + sin(f * 12.0 + _t * 1.2 + i) * 2.0))
		Ink.polyline(self, pts, Color(0.5, 0.84, 0.76, 0.18), 1.5, true)
	# The lighthouse on its mole.
	var at := Vector2(w * 0.74, h * 0.91)
	draw_line(at + Vector2(-w * 0.06, 0), at + Vector2(w * 0.02, 0), Color(0.42, 0.42, 0.4), 3.0)
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-5, 0), at + Vector2(-3.5, -22), at + Vector2(3.5, -22), at + Vector2(5, 0)]), Color(0.78, 0.76, 0.7))
	draw_rect(Rect2(at + Vector2(-4, -14), Vector2(8, 3)), Color(0.66, 0.2, 0.16))
	draw_rect(Rect2(at + Vector2(-3, -27), Vector2(6, 5)), Color(0.2, 0.26, 0.28))


## The Mists: islands floating over a soft dark void, round a bright heart.
func _mists(w: float, h: float) -> void:
	var c := Vector2(w * 0.5, h * 0.42)
	_glow(c, h * 0.26, Color(0.02, 0.01, 0.06), 1.4)
	for i in 7:
		var a := TAU * i / 7.0 + 0.4
		var p := c + Vector2(cos(a), sin(a) * 0.75) * h * 0.15 + Vector2(0, sin(_t * 0.8 + i) * 2.0)
		var s := h * (0.025 + 0.008 * (i % 3))
		Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-s, 0), p + Vector2(s, 0), p + Vector2(0, s * 1.3)]), Color(0.2, 0.18, 0.3))
		Ink.circle(self, p + Vector2(0, s * 1.3), 2.0, Color(0.45, 0.95, 0.92, 0.7))


## Beyond the Mists: a range of peaks under a twilight sky, snow on their tops, a valley among them.
func _beyond(w: float, h: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for layer in 2:
		var line := PackedVector2Array([Vector2(w * (0.58 + 0.04 * layer), h)])
		var tops: Array[Vector2] = []
		var x := w * (0.6 + 0.04 * layer)
		var k := 0
		while x < w * 1.02:
			# The range rises in foothills from the plain on its west side, rather than standing up like a wall.
			var base := h * (0.86 if k == 0 else 0.5 + 0.12 * layer + r.randf_range(-0.04, 0.04))
			line.append(Vector2(x, base))
			var high := h * (0.16 + 0.14 * layer + r.randf_range(0.0, 0.14))
			high = lerpf(h * 0.7, high, clampf(k / 2.0, 0.0, 1.0))
			var top := Vector2(x + w * r.randf_range(0.04, 0.06), high)
			k += 1
			line.append(top)
			tops.append(top)
			x = top.x + w * r.randf_range(0.03, 0.05)
		line.append(Vector2(w, h))
		Ink.colored_polygon(self, line, Color(0.3, 0.21, 0.36) if layer == 0 else Color(0.19, 0.14, 0.25))
		for top in tops:
			Ink.colored_polygon(self, PackedVector2Array([top, top + Vector2(-w * 0.014, h * 0.05), top + Vector2(w * 0.002, h * 0.035), top + Vector2(w * 0.014, h * 0.05)]), Color(0.96, 0.78, 0.68, 0.5 - 0.15 * layer))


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
		draw_line(p, q, Color(0.66, 0.5, 1.0, 0.85) if portal else Color(0.85, 0.72, 0.45, 0.7), 3.0 if portal else 2.0, true)
		d += step
	if portal:
		for at: Vector2 in [a + dir * start, a + dir * end]:
			Ink.arc(self, at, 6.0, 0.0, TAU, 16, Color(0.66, 0.5, 1.0), 2.0, true)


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
			draw_line(pts[i], pts[i + 1], Color(0.62, 0.86, 0.84, 0.75), 2.0, true)
	var dir := (pts[pts.size() - 1] - pts[pts.size() - 3]).normalized()
	var tip := to
	var side := Vector2(-dir.y, dir.x)
	Ink.colored_polygon(self, PackedVector2Array([tip + dir * 9.0, tip - dir * 6.0 + side * 7.0, tip - dir * 6.0 - side * 7.0]), Color(0.62, 0.86, 0.84, 0.9))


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
			draw_line(pts[i], pts[i + 1], Color(0.85, 0.72, 0.45, 0.75), 2.0, true)
	# A sail on the way.
	var k := 0.55 + 0.03 * sin(_t * 0.7)
	var boat := a.lerp(bend, k).lerp(bend.lerp(land, k), k)
	Ink.colored_polygon(self, PackedVector2Array([boat + Vector2(-9, 0), boat + Vector2(9, 0), boat + Vector2(6, 4), boat + Vector2(-6, 4)]), Color(0.36, 0.24, 0.16))
	Ink.colored_polygon(self, PackedVector2Array([boat + Vector2(0, -1), boat + Vector2(0, -16), boat + Vector2(8, -2)]), Color(0.92, 0.86, 0.74))


## The Navy's own chart: dark blue vellum ruled in gold, as its navigators engrave them. What it has sailed
## over is drawn and coloured; what it has only sighted (peaks in the north, a burning isle, the dunes of the
## south) is a dashed coast under mist, waiting for its turn. Its fleet is on the way to the land chosen.
const GILT := Color(0.93, 0.76, 0.42)
## Lands sighted: middle, reach (shares of the chart), what is on them.
const SIGHTED := [[Vector2(0.23, 0.2), Vector2(0.19, 0.17), "peaks", 3], [Vector2(0.43, 0.97), Vector2(0.17, 0.15), "fire", 8]]


func _conquests(w: float, h: float) -> void:
	for i in 24:
		var f := i / 23.0
		draw_rect(Rect2(0, h * f - 1.0, w, h / 23.0 + 2.0), Color(0.05, 0.1, 0.2).lerp(Color(0.08, 0.19, 0.3), sin(f * PI)))
	# Ruled lines, curved as on a globe, and the winds from the rose.
	for k in 9:
		var pts := PackedVector2Array()
		for i in 25:
			var f := i / 24.0
			pts.append(Vector2(w * f, h * (0.04 + k * 0.115) + sin(f * PI) * h * 0.05))
		Ink.polyline(self, pts, Color(GILT, 0.09), 1.0, true)
	for k in 13:
		var x := w * (k / 12.0)
		draw_line(Vector2(x, 0), Vector2(lerpf(x, w * 0.5, 0.12), h), Color(GILT, 0.07), 1.0, true)
	var rose := Vector2(w * 0.1, h * 0.84)
	for k in 16:
		var a := TAU * k / 16.0
		draw_line(rose, rose + Vector2(cos(a), sin(a)) * w * 1.2, Color(GILT, 0.045), 1.0, true)
	# The swell, in short engraved strokes.
	for k in 70:
		var at := Vector2(fposmod(k * 0.6180339, 1.0) * w, fposmod(k * 0.7548776, 1.0) * h)
		var s := 7.0 + (k % 3) * 3.0
		var rise := sin(_t * 0.8 + k) * 1.2
		Ink.arc(self, at + Vector2(0, rise), s, PI * 1.15, PI * 1.85, 6, Color(0.6, 0.8, 0.92, 0.14), 1.2, true)
	for land: Array in SIGHTED:
		_sighted((land[0] as Vector2) * size, (land[1] as Vector2) * size, land[2], land[3])
	_home_port(Vector2(w * 0.09, h * 0.56))
	_gelmar(spot("gelmar"), minf(h * 0.2, w * 0.13))
	_alhora(spot("alhora"), minf(h * 0.2, w * 0.14))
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
		bend = Vector2(w * 0.42, h * 0.95)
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
	# The frame: two gold rules and a corner at each end.
	Ink.rect(self, Rect2(Vector2.ONE * 8.0, size - Vector2.ONE * 16.0), Color(GILT, 0.7), false, 1.5)
	Ink.rect(self, Rect2(Vector2.ONE * 13.0, size - Vector2.ONE * 26.0), Color(GILT, 0.35), false, 1.0)
	for k in 4:
		var c := Vector2(13.0 if k % 2 == 0 else w - 13.0, 13.0 if k < 2 else h - 13.0)
		var d := Vector2(1.0 if k % 2 == 0 else -1.0, 1.0 if k < 2 else -1.0)
		Ink.colored_polygon(self, PackedVector2Array([c, c + Vector2(d.x * 18.0, 0), c + Vector2(0, d.y * 18.0)]), Color(GILT, 0.8))


## A coast sighted from the air and not yet landed on.
func _sighted(at: Vector2, reach: Vector2, what: String, seed: int) -> void:
	var coast := PackedVector2Array()
	const SIDES := 44
	for i in SIDES:
		var a := TAU * i / SIDES
		coast.append(at + Vector2(cos(a), sin(a)) * reach * (1.0 + 0.16 * sin(a * 3.0 + seed) + 0.1 * cos(a * 5.0 + seed * 2.0) + 0.05 * sin(a * 9.0 + seed)))
	Ink.colored_polygon(self, coast, Color(0.16, 0.25, 0.34))
	for i in SIDES:
		if i % 2 == 0:
			draw_line(coast[i], coast[(i + 1) % SIDES], Color(GILT, 0.55), 1.8, true)
	var ink := Color(GILT, 0.42)
	for k in 9:
		var a := k * 2.39996 + seed
		var p := at + Vector2(cos(a), sin(a)) * reach * 0.62 * sqrt((k + 0.5) / 9.0)
		match what:
			"peaks":
				var s := 10.0 + (k * 7) % 9
				Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-s, s * 0.6), p + Vector2(0, -s), p + Vector2(s, s * 0.6)]), Color(0.22, 0.34, 0.44))
				Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-s * 0.35, -s * 0.44), p + Vector2(0, -s), p + Vector2(s * 0.35, -s * 0.44), p + Vector2(0, -s * 0.25)]), Color(0.86, 0.93, 0.97, 0.75))
				Ink.polyline(self, PackedVector2Array([p + Vector2(-s, s * 0.6), p + Vector2(0, -s), p + Vector2(s, s * 0.6)]), ink, 1.4, true)
			"dunes":
				var s := 12.0 + (k * 5) % 8
				Ink.arc(self, p, s, PI * 1.1, PI * 1.75, 10, ink, 1.6, true)
				Ink.arc(self, p + Vector2(s * 0.8, 3), s * 0.7, PI * 1.1, PI * 1.8, 8, ink, 1.4, true)
			"fire":
				if k > 0:
					draw_line(p + Vector2(-5, 3), p + Vector2(5, -2), ink, 1.4, true)
	if what == "fire":
		var s := reach.y * 0.5
		Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-s, s * 0.6), at + Vector2(-s * 0.22, -s * 0.7), at + Vector2(s * 0.22, -s * 0.7), at + Vector2(s, s * 0.6)]), Color(0.24, 0.2, 0.26))
		Ink.polyline(self, PackedVector2Array([at + Vector2(-s, s * 0.6), at + Vector2(-s * 0.22, -s * 0.7), at + Vector2(s * 0.22, -s * 0.7), at + Vector2(s, s * 0.6)]), Color(GILT, 0.6), 1.6, true)
		_glow(at + Vector2(0, -s * 0.75), s * 0.8, Color(1.0, 0.45, 0.2), 0.3 + 0.1 * sin(_t * 2.2))
	# The mist it was seen through.
	for k in 7:
		var p := at + Vector2((fposmod(k * 0.37 + _t * 0.008, 1.0) - 0.5) * reach.x * 2.3, (fposmod(k * 0.61, 1.0) - 0.5) * reach.y * 1.7)
		_glow(p, reach.y * 0.62, Color(0.62, 0.76, 0.88), 0.13)


## Where the fleet sails from: Campanara's bell tower on its rock, and its masts.
func _home_port(at: Vector2) -> void:
	_glow(at, 70.0, GILT, 0.16)
	var rock := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22.0
		rock.append(at + Vector2(cos(a) * 46.0, sin(a) * 24.0) * (1.0 + 0.12 * sin(a * 4.0 + 1.0)))
	Ink.colored_polygon(self, rock, Color("b79c68"))
	Ink.polyline(self, rock + PackedVector2Array([rock[0]]), Color(GILT, 0.9), 1.6, true)
	for k in 5:
		draw_rect(Rect2(at + Vector2(-30 + k * 12, -2 - (k % 2) * 5), Vector2(9, 9)), Color("e9dcc0"))
		Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-32 + k * 12, -2 - (k % 2) * 5), at + Vector2(-25.5 + k * 12, -8 - (k % 2) * 5), at + Vector2(-19 + k * 12, -2 - (k % 2) * 5)]), Color("a8553a"))
	draw_rect(Rect2(at + Vector2(-5, -34), Vector2(10, 34)), Color("efe4cb"))
	Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-7, -34), at + Vector2(0, -48), at + Vector2(7, -34)]), Color("5f9a86"))
	Ink.circle(self, at + Vector2(0, -26), 3.2, GILT)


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


## The Archipelago of the Forgotten Gods, charted at night: the open sea, Port Vael's coast in its
## corner, Fontanova out on the water, and the other gods' islands, uncharted, on the horizon.
func _archipelago(w: float, h: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.1, 0.13))
	_glow(Vector2(w * 0.85, h * 0.4), h * 0.7, Color(0.5, 0.36, 0.7), 0.12) # the gods' twilight to the east
	_glow(Vector2(w * 0.44, h * 0.56), h * 0.32, Color(0.95, 0.75, 0.42), 0.08)
	# The swell.
	for row in 14:
		var y := h * (0.06 + row * 0.07)
		var pts := PackedVector2Array()
		for k in 25:
			var f := k / 24.0
			pts.append(Vector2(w * f, y + sin(f * 14.0 + _t * 0.9 + row * 1.7) * 2.5))
		Ink.polyline(self, pts, Color(0.5, 0.8, 0.82, 0.07), 1.5, true)
	# Port Vael's coast, in the north-west corner, its lighthouse on the mole.
	var coast := PackedVector2Array([Vector2(0, 0), Vector2(w * 0.34, 0)])
	for i in 9:
		var f := i / 8.0
		coast.append(Vector2(lerpf(w * 0.34, 0.0, f), h * (0.04 + 0.34 * f * f) + sin(f * 9.0) * h * 0.02 + h * 0.05 * sin(f * PI)))
	Ink.colored_polygon(self, coast, Color(0.17, 0.22, 0.2))
	Ink.polyline(self, coast.slice(1), Color(0.6, 0.8, 0.72, 0.3), 2.0, true)
	var light := Vector2(w * 0.25, h * 0.2)
	draw_line(light + Vector2(-w * 0.05, 0), light + Vector2(w * 0.01, 0), Color(0.42, 0.42, 0.4), 3.0)
	Ink.colored_polygon(self, PackedVector2Array([light + Vector2(-4, 0), light + Vector2(-3, -18), light + Vector2(3, -18), light + Vector2(4, 0)]), Color(0.78, 0.76, 0.7))
	_glow(light + Vector2(0, -20), 18.0, Color(1.0, 0.85, 0.5), 0.5 + 0.2 * sin(_t * 2.0))
	# Fontanova: its terraced shore, the Acropolis to the north with the temple on it, a beach to the
	# south where the crossing lands.
	var c := spot("fontanova")
	var r := MEDAL * 1.05
	var isle := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		var wob := 1.0 + 0.12 * sin(a * 3.0 + 1.0) + 0.07 * sin(a * 7.0)
		isle.append(c + Vector2(cos(a) * r * 1.35, sin(a) * r * 0.95) * wob)
	Ink.colored_polygon(self, isle, Color(0.82, 0.74, 0.55)) # sand at the waterline
	var inner := PackedVector2Array()
	for p in isle:
		inner.append(c + (p - c) * 0.9)
	Ink.colored_polygon(self, inner, Color(0.3, 0.38, 0.24))
	Ink.polyline(self, isle + PackedVector2Array([isle[0]]), Color(0.7, 0.9, 0.86, 0.35), 2.0, true)
	var crag := c + Vector2(r * 0.1, -r * 0.62)
	Ink.colored_polygon(self, PackedVector2Array([crag + Vector2(-r * 0.42, r * 0.12), crag + Vector2(-r * 0.28, -r * 0.14), crag + Vector2(r * 0.3, -r * 0.16), crag + Vector2(r * 0.44, r * 0.12)]), Color(0.42, 0.38, 0.33))
	var top := crag + Vector2(0, -r * 0.15)
	draw_rect(Rect2(top + Vector2(-13, -3), Vector2(26, 3)), Color(0.9, 0.86, 0.76))
	for k in 5:
		draw_rect(Rect2(top + Vector2(-11 + k * 5, -13), Vector2(2, 10)), Color(0.9, 0.86, 0.76))
	Ink.colored_polygon(self, PackedVector2Array([top + Vector2(-14, -13), top + Vector2(0, -20), top + Vector2(14, -13)]), Color(0.9, 0.86, 0.76))
	_glow(top + Vector2(0, -9), 16.0, Color(0.7, 0.45, 1.0), 0.35 + 0.15 * sin(_t * 1.6))
	# Thalys, with the three harvest roads visible through the orchards.
	var harvest := spot("thalys")
	var shore := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		shore.append(harvest + Vector2(cos(a) * r * 1.20, sin(a) * r * 0.80) * (1.0 + 0.13 * cos(a * 3.0) + 0.11 * sin(a * 5.0)))
	Ink.colored_polygon(self, shore, Color("d2a872"))
	var farmland := PackedVector2Array()
	for p in shore:
		farmland.append(harvest.lerp(p, 0.88))
	Ink.colored_polygon(self, farmland, Color("647444"))
	for k in 6:
		var stripe := Vector2(-72.0 + k * 28.0, -26.0 + 5.0 * (k % 2))
		draw_line(harvest + stripe, harvest + stripe + Vector2(13, 37), Color("a87353"), 3.0, true)
	Ink.polyline(self, shore + PackedVector2Array([shore[0]]), Color(0.8, 0.91, 0.83, 0.4), 2.0, true)
	_glow(harvest, r * 0.72, Color("f9a555"), 0.23 + 0.12 * sin(_t * 1.5))
	# Selvaria, Venadora's forest: a dark wooded island, pines all over it, the Heart Oak's green light
	# in its middle and one lodge's fire lit.
	var wood := spot("selvaria")
	var sr := MEDAL * 0.66
	var shoreline := PackedVector2Array()
	for i in 30:
		var a := TAU * i / 30.0
		shoreline.append(wood + Vector2(cos(a) * sr * 1.05, sin(a) * sr * 0.82) * (1.0 + 0.1 * sin(a * 4.0 + 0.5) + 0.06 * cos(a * 7.0)))
	Ink.colored_polygon(self, shoreline, Color("8c7a56"))
	var forest := PackedVector2Array()
	for p in shoreline:
		forest.append(wood.lerp(p, 0.9))
	Ink.colored_polygon(self, forest, Color("23402a"))
	for k in 26:
		var a := k * 2.39996
		var d := sqrt((k + 0.5) / 26.0) * 0.8
		var at := wood + Vector2(cos(a) * sr * 1.0, sin(a) * sr * 0.78) * d
		Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-5, 4), at + Vector2(0, -8), at + Vector2(5, 4)]), Color("355c35"))
	Ink.polyline(self, shoreline + PackedVector2Array([shoreline[0]]), Color(0.7, 0.9, 0.86, 0.35), 2.0, true)
	_glow(wood, sr * 0.6, Color(0.6, 0.95, 0.45), 0.2 + 0.1 * sin(_t * 1.2))
	_glow(wood + Vector2(sr * 0.55, -sr * 0.3), 10.0, Color(1.0, 0.7, 0.35), 0.5 + 0.2 * sin(_t * 2.4))
	# Campanara, the island of bells: a large island of whitewash and terracotta round a tall tower on
	# its hill, the tribes' ships burning off its east, and the airships' lights over it.
	var bells := spot("campanara")
	var br := MEDAL * 0.82
	var bell_coast := PackedVector2Array()
	for i in 34:
		var a := TAU * i / 34.0
		bell_coast.append(bells + Vector2(cos(a) * br * 1.15, sin(a) * br * 0.78) * (1.0 + 0.08 * sin(a * 3.0 + 1.1) + 0.05 * cos(a * 6.0)))
	Ink.colored_polygon(self, bell_coast, Color("c9b48a"))
	var inland := PackedVector2Array()
	for p in bell_coast:
		inland.append(bells.lerp(p, 0.88))
	Ink.colored_polygon(self, inland, Color("7c8a52"))
	for k in 14:
		var a := k * 2.39996
		var d := sqrt((k + 0.5) / 14.0) * 0.55
		var at := bells + Vector2(cos(a) * br * 0.9, sin(a) * br * 0.6) * d + Vector2(-br * 0.2, 0)
		draw_rect(Rect2(at + Vector2(-4, -3), Vector2(8, 6)), Color(0.92, 0.9, 0.84))
		Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-5, -3), at + Vector2(0, -7), at + Vector2(5, -3)]), Color(0.7, 0.36, 0.22))
	var spire := bells + Vector2(0, -br * 0.05)
	draw_rect(Rect2(spire + Vector2(-5, -26), Vector2(10, 26)), Color(0.93, 0.9, 0.82))
	Ink.colored_polygon(self, PackedVector2Array([spire + Vector2(-6, -26), spire + Vector2(0, -40), spire + Vector2(6, -26)]), Color(0.38, 0.6, 0.5))
	Ink.circle(self, spire + Vector2(0, -18), 3.0, Color(1.0, 0.9, 0.6))
	for k in 3:
		var fire := bells + Vector2(br * (0.95 + 0.08 * k), -br * 0.25 + k * br * 0.28)
		_glow(fire, 9.0, Color(1.0, 0.5, 0.2), 0.45 + 0.2 * sin(_t * 3.0 + k))
	for k in 3:
		var a := _t * 0.35 + k * TAU / 3.0
		var ship := bells + Vector2(cos(a) * br * 0.7, sin(a) * br * 0.35 - br * 0.3)
		Ink.colored_polygon(self, PackedVector2Array([ship + Vector2(-9, 0), ship + Vector2(9, 0), ship + Vector2(6, 3), ship + Vector2(-6, 3)]), Color(0.4, 0.27, 0.16))
		Ink.colored_polygon(self, PackedVector2Array([ship + Vector2(-8, -3), ship + Vector2(-4, -7), ship + Vector2(4, -7), ship + Vector2(8, -3), ship + Vector2(4, -1), ship + Vector2(-4, -1)]), Color(0.75, 0.72, 0.62))
		_glow(ship + Vector2(0, 4), 6.0, Color(1.0, 0.8, 0.45), 0.4)
	Ink.polyline(self, bell_coast + PackedVector2Array([bell_coast[0]]), Color(0.9, 0.85, 0.7, 0.4), 2.0, true)
	_glow(spire + Vector2(0, -20), br * 0.4, Color(1.0, 0.72, 0.35), 0.18 + 0.08 * sin(_t * 2.0))
	# A mist bank on the horizon, where the chart runs out.
	for i in 10:
		var f := i / 10.0
		draw_rect(Rect2(Vector2(w * (0.9 + f * 0.1), 0), Vector2(w * 0.011, h)), Color(0.55, 0.5, 0.7, 0.025 * (i + 1)))
	# North, for the chart.
	var rose := Vector2(w * 0.08, h * 0.88)
	Ink.colored_polygon(self, PackedVector2Array([rose + Vector2(0, -18), rose + Vector2(5, 0), rose + Vector2(0, 18), rose + Vector2(-5, 0)]), Color(UiTheme.BONE, 0.5))
	Ink.colored_polygon(self, PackedVector2Array([rose + Vector2(0, -18), rose + Vector2(5, 0), rose + Vector2(-5, 0)]), Color(UiTheme.EMBER, 0.8))
	draw_string(UiTheme.bold_font(), rose + Vector2(-6, -22), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.FS_SMALL - 4, Color(UiTheme.BONE, 0.7))
