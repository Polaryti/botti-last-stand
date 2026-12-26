class_name PlaceVista
extends Control
## A painted view of where a match is about to be played, for the loading screen: the place's sky,
## ridges fading into the distance, and what it is known for (the Village's church and lit windows,
## the Fort's walls, the Mists' islands over nothing, Mesenlla's forested valley with its waterfall,
## arch and outpost, Mist Bastion's citadel and its turning Great Portal, Port Vael's drowned harbour
## with its dark lighthouse and the Mist Tide moving on the flats, Selvaria's forest round the Heart Oak,
## a lodge lit far off and the White Hart in the glade). Drawn from shapes, the same
## every time for the same place; mist drifts, water falls and portals glow while the world loads.

var place := "village"
var _t := 0.0
var _ridges: Array[PackedVector2Array] = []
var _stars := PackedVector2Array()
var _built_for := Vector2.ZERO

const LOOKS := {
	"village": {"top": Color(0.04, 0.06, 0.13), "low": Color(0.17, 0.2, 0.33), "far": Color(0.16, 0.19, 0.27), "near": Color(0.06, 0.09, 0.1), "glow": Color(0.95, 0.93, 0.8), "accent": Color(1.0, 0.72, 0.35)},
	"fort": {"top": Color(0.05, 0.05, 0.1), "low": Color(0.32, 0.18, 0.16), "far": Color(0.2, 0.16, 0.2), "near": Color(0.07, 0.07, 0.09), "glow": Color(1.0, 0.6, 0.3), "accent": Color(0.4, 0.9, 0.9)},
	"mists": {"top": Color(0.01, 0.02, 0.06), "low": Color(0.12, 0.08, 0.26), "far": Color(0.12, 0.12, 0.24), "near": Color(0.05, 0.05, 0.1), "glow": Color(0.66, 0.42, 1.0), "accent": Color(0.45, 0.95, 0.92)},
	"mesenlla": {"top": Color(0.11, 0.07, 0.22), "low": Color(0.96, 0.56, 0.34), "far": Color(0.33, 0.22, 0.37), "near": Color(0.12, 0.09, 0.17), "glow": Color(1.0, 0.75, 0.5), "accent": Color(0.45, 0.75, 1.0)},
	"bastion": {"top": Color(0.07, 0.07, 0.19), "low": Color(0.78, 0.52, 0.58), "far": Color(0.27, 0.24, 0.38), "near": Color(0.1, 0.1, 0.17), "glow": Color(0.9, 0.78, 0.86), "accent": Color(0.45, 0.95, 0.92)},
	"lantern_road": {"top": Color(0.02, 0.05, 0.09), "low": Color(0.2, 0.32, 0.36), "far": Color(0.1, 0.16, 0.2), "near": Color(0.04, 0.07, 0.09), "glow": Color(1.0, 0.82, 0.45), "accent": Color(0.5, 0.84, 0.76)},
	"fontanova": {"top": Color(0.02, 0.03, 0.1), "low": Color(0.42, 0.26, 0.32), "far": Color(0.1, 0.08, 0.18), "near": Color(0.05, 0.04, 0.1), "glow": Color(0.98, 0.84, 0.55), "accent": Color(0.72, 0.45, 1.0)},
	"selvaria": {"top": Color(0.02, 0.05, 0.06), "low": Color(0.16, 0.28, 0.24), "far": Color(0.07, 0.14, 0.12), "near": Color(0.02, 0.05, 0.04), "glow": Color(0.9, 0.95, 0.82), "accent": Color(0.6, 0.9, 0.45)},
	"campanara": {"top": Color(0.04, 0.04, 0.09), "low": Color(0.5, 0.26, 0.16), "far": Color(0.16, 0.12, 0.14), "near": Color(0.05, 0.04, 0.05), "glow": Color(1.0, 0.78, 0.5), "accent": Color(1.0, 0.62, 0.3)},
	"astravale": {"top": Color(0.05, 0.24, 0.54), "low": Color(0.8, 0.88, 0.93), "far": Color(0.68, 0.68, 0.66), "near": Color(0.52, 0.36, 0.24), "glow": Color(1.0, 0.86, 0.58), "accent": Color(0.98, 0.93, 0.8)},
	"gelmar": {"top": Color(0.02, 0.05, 0.14), "low": Color(0.18, 0.34, 0.46), "far": Color(0.34, 0.52, 0.66), "near": Color(0.12, 0.2, 0.3), "glow": Color(1.0, 0.8, 0.46), "accent": Color(0.75, 0.92, 1.0)},
	"rodamon": {"top": Color(0.05, 0.07, 0.2), "low": Color(0.78, 0.48, 0.36), "far": Color(0.34, 0.36, 0.42), "near": Color(0.1, 0.13, 0.1), "glow": Color(1.0, 0.82, 0.5), "accent": Color(1.0, 0.72, 0.46)},
	"endins": {"top": Color(0.03, 0.05, 0.16), "low": Color(0.5, 0.56, 0.42), "far": Color(0.62, 0.6, 0.4), "near": Color(0.3, 0.24, 0.16), "glow": Color(1.0, 0.86, 0.52), "accent": Color(1.0, 0.86, 0.6)},
	"titella": {"top": Color(0.03, 0.02, 0.08), "low": Color(0.2, 0.08, 0.16), "far": Color(0.26, 0.13, 0.16), "near": Color(0.09, 0.05, 0.07), "glow": Color(1.0, 0.8, 0.46), "accent": Color(0.8, 0.5, 0.5)},
	"alhora": {"top": Color(0.05, 0.05, 0.16), "low": Color(0.66, 0.4, 0.28), "far": Color(0.52, 0.34, 0.26), "near": Color(0.2, 0.12, 0.1), "glow": Color(1.0, 0.84, 0.56), "accent": Color(1.0, 0.8, 0.5)},
	"vael": {"top": Color(0.03, 0.07, 0.11), "low": Color(0.3, 0.42, 0.44), "far": Color(0.14, 0.2, 0.24), "near": Color(0.05, 0.08, 0.1), "glow": Color(0.96, 0.87, 0.65), "accent": Color(0.5, 0.84, 0.76)},
}


func _init(where := "village") -> void:
	place = where if LOOKS.has(where) else "village"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _look(key: String) -> Color:
	return LOOKS[place][key]


## Ridges and stars, made again only when the size changes.
func _plan() -> void:
	_built_for = size
	_ridges.clear()
	var r := RandomNumberGenerator.new()
	r.seed = hash(place)
	_stars = PackedVector2Array()
	for i in 90:
		_stars.append(Vector2(r.randf() * size.x, r.randf() * size.y * 0.55))
	var layers := 0 if place in ["mists", "lantern_road", "astravale", "gelmar", "alhora", "rodamon", "endins", "titella"] else 1 if place in ["vael", "fontanova"] else 3
	for k in layers:
		var line := PackedVector2Array()
		var base := size.y * (0.56 + 0.1 * k)
		var tall := size.y * (0.16 - 0.035 * k)
		var f1 := r.randf_range(1.2, 2.2)
		var f2 := r.randf_range(3.0, 5.5)
		var p1 := r.randf() * TAU
		var p2 := r.randf() * TAU
		for i in 97:
			var x := size.x * i / 96.0
			var u := x / size.x
			var h := sin(u * TAU * f1 * 0.5 + p1) * 0.6 + sin(u * TAU * f2 * 0.5 + p2) * 0.25 + r.randf_range(-0.04, 0.04)
			if place in ["mesenlla", "bastion"]:
				h = absf(h) * 1.4 - 0.2 # sharper peaks in the mountains
			elif place == "selvaria":
				# A treeline: a gentle swell, every pine's point standing up from it.
				var pines := 26.0 + k * 10.0
				var tooth := absf(fmod(u * pines + p1, 1.0) * 2.0 - 1.0)
				h = h * 0.35 + (1.0 - tooth) * (0.75 + 0.25 * sin(u * 37.0 + p2)) - 0.2
			line.append(Vector2(x, base - h * tall))
		line.append(Vector2(size.x, size.y))
		line.append(Vector2(0, size.y))
		_ridges.append(line)


func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	if _built_for != size:
		_plan()
	var w := size.x
	var h := size.y
	# The sky, from high to the horizon.
	Ink.polygon(self, PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.7), Vector2(0, h * 0.7)]),
		PackedColorArray([_look("top"), _look("top"), _look("low"), _look("low")]))
	var deep := _look("top") if place == "mists" else _look("low").lerp(_look("near"), 0.6)
	Ink.polygon(self, PackedVector2Array([Vector2(0, h * 0.7), Vector2(w, h * 0.7), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([_look("low"), _look("low"), deep, deep]))
	for i in _stars.size():
		var twinkle := 0.5 + 0.5 * sin(_t * 1.3 + i * 1.7)
		Ink.circle(self, _stars[i], 1.2 + (i % 3) * 0.4, Color(1, 1, 1, (0.25 if place in ["mesenlla", "bastion"] else 0.5) * twinkle))
	match place:
		"village":
			_glow(Vector2(w * 0.78, h * 0.2), h * 0.16, _look("glow"), 0.35)
			Ink.circle(self, Vector2(w * 0.78, h * 0.2), h * 0.045, _look("glow"))
			Ink.circle(self, Vector2(w * 0.79, h * 0.19), h * 0.012, _look("glow").darkened(0.08))
		"fort":
			_glow(Vector2(w * 0.5, h * 0.62), h * 0.35, _look("glow"), 0.22)
		"mesenlla", "bastion":
			_glow(Vector2(w * 0.3, h * 0.66), h * 0.5, _look("glow"), 0.18)
		"fontanova":
			# A great golden moon low over the sea.
			_glow(Vector2(w * 0.62, h * 0.34), h * 0.34, _look("glow"), 0.34)
			Ink.circle(self, Vector2(w * 0.62, h * 0.34), h * 0.11, _look("glow"))
		"selvaria":
			_glow(Vector2(w * 0.8, h * 0.16), h * 0.2, _look("glow"), 0.3)
			Ink.circle(self, Vector2(w * 0.8, h * 0.16), h * 0.042, _look("glow"))
		"vael":
			_glow(Vector2(w * 0.24, h * 0.18), h * 0.2, _look("glow"), 0.3)
			Ink.circle(self, Vector2(w * 0.24, h * 0.18), h * 0.04, _look("glow"))
			Ink.circle(self, Vector2(w * 0.25, h * 0.17), h * 0.033, _look("top").lerp(_look("glow"), 0.15))
	# Far ridges first, each one darker and nearer.
	for k in _ridges.size():
		var col := _look("far").lerp(_look("near"), float(k) / maxf(1.0, _ridges.size() - 1.0))
		Ink.colored_polygon(self, _ridges[k], col)
		if k == 0:
			_haze(h * 0.58)
	match place:
		"village": _village(w, h)
		"fort": _fort(w, h)
		"mists": _mists(w, h)
		"mesenlla": _mesenlla(w, h)
		"bastion": _bastion(w, h)
		"vael": _vael(w, h)
		"fontanova": _fontanova(w, h)
		"selvaria": _selvaria(w, h)
		"campanara": _campanara(w, h)
		"astravale": _astravale(w, h)
		"gelmar": _gelmar(w, h)
		"alhora": _alhora(w, h)
		"rodamon": _rodamon(w, h)
		"endins": _endins(w, h)
		"titella": _titella(w, h)
		"lantern_road": _lantern_road(w, h)
	# Mist drifting across the bottom of the view (Fontanova's sea is clear).
	if place == "fontanova":
		return
	var mist := _look("accent") if place in ["mists", "mesenlla", "bastion", "vael", "lantern_road", "fontanova", "selvaria", "campanara", "astravale", "gelmar", "alhora", "rodamon", "endins", "titella"] else Color(0.7, 0.75, 0.85)
	if place == "selvaria":
		mist = Color(mist, 0.5) # a faint green breath over the grass
	for i in 6:
		var x := fmod(i * w / 5.0 + _t * (12.0 + i * 3.0), w * 1.3) - w * 0.15
		var y := h * (0.8 + 0.03 * sin(_t * 0.4 + i))
		_glow(Vector2(x, y), h * 0.16, mist, 0.12)


## A soft light: many faint discs, each smaller one adding a little, so no ring shows.
func _glow(at: Vector2, radius: float, col: Color, strength: float) -> void:
	const STEPS := 16
	for i in STEPS:
		var f := 1.0 - float(i) / STEPS
		Ink.circle(self, at, radius * f, Color(col, strength / STEPS * 1.6))


## Haze lying along the far ridge, fading out above and below.
func _haze(y: float) -> void:
	var c := _look("low")
	var top := y - size.y * 0.06
	var bottom := y + size.y * 0.06
	Ink.polygon(self, PackedVector2Array([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, y), Vector2(0, y)]), PackedColorArray([Color(c, 0.0), Color(c, 0.0), Color(c, 0.14), Color(c, 0.14)]))
	Ink.polygon(self, PackedVector2Array([Vector2(0, y), Vector2(size.x, y), Vector2(size.x, bottom), Vector2(0, bottom)]), PackedColorArray([Color(c, 0.14), Color(c, 0.14), Color(c, 0.0), Color(c, 0.0)]))


## The ground line of the nearest ridge at x.
func _ground(x: float) -> float:
	if _ridges.is_empty():
		return size.y
	var line := _ridges.back() as PackedVector2Array
	var i := clampi(int(x / size.x * 96.0), 0, 95)
	var a := line[i]
	var b := line[i + 1]
	return lerpf(a.y, b.y, clampf((x - a.x) / maxf(0.01, b.x - a.x), 0.0, 1.0))


func _village(w: float, h: float) -> void:
	var dark := _look("near").darkened(0.3)
	var windows := _look("accent")
	for i in 7:
		var x := w * (0.56 + i * 0.065)
		var g := _ground(x)
		var hw := h * (0.045 + 0.01 * (i % 3))
		var tall := h * 0.06
		Ink.colored_polygon(self, PackedVector2Array([Vector2(x - hw, g + 4), Vector2(x - hw, g - tall), Vector2(x, g - tall - hw * 0.9), Vector2(x + hw, g - tall), Vector2(x + hw, g + 4)]), dark)
		var lit := 0.6 + 0.4 * sin(_t * 2.0 + i * 2.1)
		draw_rect(Rect2(x - hw * 0.35, g - tall * 0.7, hw * 0.3, tall * 0.35), Color(windows, lit))
	# The church, its spire and its bell.
	var cx := w * 0.5
	var cg := _ground(cx)
	draw_rect(Rect2(cx - h * 0.045, cg - h * 0.18, h * 0.09, h * 0.2), dark)
	draw_rect(Rect2(cx - h * 0.045, cg - h * 0.08, h * 0.2, h * 0.1), dark)
	Ink.colored_polygon(self, PackedVector2Array([Vector2(cx - h * 0.055, cg - h * 0.18), Vector2(cx, cg - h * 0.34), Vector2(cx + h * 0.055, cg - h * 0.18)]), dark)
	Ink.circle(self, Vector2(cx, cg - h * 0.13), h * 0.016, Color(windows, 0.8))


func _fort(w: float, h: float) -> void:
	var dark := _look("near").darkened(0.35)
	var g := _ground(w * 0.5)
	var left := w * 0.32
	var right := w * 0.68
	var top := g - h * 0.12
	draw_rect(Rect2(left, top, right - left, h * 0.14), dark)
	var x := left
	while x < right:
		draw_rect(Rect2(x, top - h * 0.018, h * 0.02, h * 0.02), dark)
		x += h * 0.04
	for tx: float in [left, right]:
		draw_rect(Rect2(tx - h * 0.035, top - h * 0.06, h * 0.07, h * 0.2), dark)
	# The portal glowing over the walls from inside.
	var pulse := 0.7 + 0.3 * sin(_t * 2.0)
	_glow(Vector2(w * 0.5, top - h * 0.02), h * 0.08, _look("accent"), 0.5 * pulse)
	Ink.arc(self, Vector2(w * 0.5, top - h * 0.02), h * 0.035, 0.0, TAU, 32, Color(_look("accent"), 0.9), 3.0, true)
	# Torches along the wall.
	for i in 5:
		var fx := lerpf(left + h * 0.05, right - h * 0.05, i / 4.0)
		Ink.circle(self, Vector2(fx, top + h * 0.03), h * (0.006 + 0.002 * sin(_t * 9.0 + i)), _look("glow"))


func _island(at: Vector2, width: float, col: Color, glint: Color) -> void:
	var bob := sin(_t * 0.8 + at.x * 0.01) * width * 0.03
	var p := at + Vector2(0, bob)
	Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-width * 0.5, 0), p + Vector2(width * 0.5, 0), p + Vector2(width * 0.2, width * 0.35), p + Vector2(0, width * 0.7), p + Vector2(-width * 0.25, width * 0.3)]), col)
	Ink.colored_polygon(self, PackedVector2Array([p + Vector2(-width * 0.5, 0), p + Vector2(-width * 0.3, -width * 0.06), p + Vector2(width * 0.35, -width * 0.05), p + Vector2(width * 0.5, 0)]), col.lightened(0.15))
	for k in 3:
		var tx := p.x - width * 0.25 + k * width * 0.22
		Ink.colored_polygon(self, PackedVector2Array([Vector2(tx - width * 0.05, p.y - width * 0.04), Vector2(tx, p.y - width * 0.2), Vector2(tx + width * 0.05, p.y - width * 0.04)]), col.lightened(0.05))
	_glow(p + Vector2(0, width * 0.7), width * 0.18, glint, 0.6)


func _mists(w: float, h: float) -> void:
	var rock := Color(0.14, 0.13, 0.22)
	for spec: Vector3 in [Vector3(0.18, 0.5, 0.16), Vector3(0.5, 0.42, 0.24), Vector3(0.8, 0.55, 0.15), Vector3(0.36, 0.72, 0.1), Vector3(0.66, 0.74, 0.11)]:
		_island(Vector2(w * spec.x, h * spec.y), w * spec.z, rock, _look("accent"))
	# A portal on the middle island.
	var c := Vector2(w * 0.5, h * 0.42 - w * 0.06)
	Ink.arc(self, c, w * 0.022, 0.0, TAU, 32, Color(_look("glow"), 0.6 + 0.4 * sin(_t * 2.0)), 3.0, true)


func _mesenlla(w: float, h: float) -> void:
	var rock := _look("far").darkened(0.25)
	_island(Vector2(w * 0.68, h * 0.2), w * 0.11, rock, _look("accent"))
	_island(Vector2(w * 0.88, h * 0.32), w * 0.07, rock, _look("accent"))
	_island(Vector2(w * 0.46, h * 0.12), w * 0.05, rock, _look("accent"))
	# A waterfall pouring down a cliff on the left, white water shimmering, spray at its foot.
	var cliff := _look("near").darkened(0.15)
	var fx := w * 0.2
	var lip := h * 0.36
	Ink.colored_polygon(self, PackedVector2Array([Vector2(fx - w * 0.14, h), Vector2(fx - w * 0.06, lip - h * 0.02), Vector2(fx + w * 0.05, lip), Vector2(fx + w * 0.1, h)]), cliff)
	var fall := 0.6 + 0.2 * sin(_t * 3.0)
	for k in 4:
		var x := fx - w * 0.012 + k * w * 0.009
		var flick := 0.5 + 0.5 * sin(_t * 6.0 + k * 1.7)
		draw_line(Vector2(x, lip + h * 0.005), Vector2(x + w * 0.004, _ground(x)), Color(0.85, 0.95, 1.0, 0.45 + 0.35 * flick), w * 0.006)
	_glow(Vector2(fx, _ground(fx) - h * 0.01), h * 0.06, Color(0.85, 0.95, 1.0), 0.45 * fall)
	# An arch of mossy rock over the valley floor.
	var ax := w * 0.42
	var ag := _ground(ax)
	var stone := _look("far").darkened(0.1)
	var arch := PackedVector2Array()
	var inner := PackedVector2Array()
	for k in 17:
		var a := PI * k / 16.0
		arch.append(Vector2(ax - cos(a) * w * 0.07, ag - sin(a) * h * 0.2))
		inner.append(Vector2(ax - cos(a) * w * 0.05, ag - sin(a) * h * 0.16))
	for k in 16:
		Ink.colored_polygon(self, PackedVector2Array([arch[k], arch[k + 1], inner[k + 1], inner[k]]), stone)
		draw_line(arch[k], arch[k + 1], Color(0.36, 0.55, 0.3, 0.9), 3.0, true)
	# The outpost in the forest: a timber hall under a green roof, red banners on its front, a
	# watchtower and tents, lit from within.
	var dark := _look("near").darkened(0.35)
	var cx := w * 0.72
	var g := _ground(cx)
	draw_rect(Rect2(cx - w * 0.06, g - h * 0.07, w * 0.12, h * 0.07), Color(0.32, 0.22, 0.16))
	Ink.colored_polygon(self, PackedVector2Array([Vector2(cx - w * 0.075, g - h * 0.07), Vector2(cx - w * 0.045, g - h * 0.115), Vector2(cx + w * 0.045, g - h * 0.115), Vector2(cx + w * 0.075, g - h * 0.07)]), Color(0.18, 0.4, 0.34))
	for bx: float in [-0.035, 0.0, 0.035]:
		draw_rect(Rect2(cx + w * bx - w * 0.006, g - h * 0.062, w * 0.012, h * 0.045), Color(0.7, 0.12, 0.14))
	draw_rect(Rect2(cx - w * 0.008, g - h * 0.03, w * 0.016, h * 0.03), Color(_look("glow"), 0.9))
	var tx := cx + w * 0.11
	draw_rect(Rect2(tx - w * 0.008, g - h * 0.12, w * 0.016, h * 0.12), dark)
	Ink.colored_polygon(self, PackedVector2Array([Vector2(tx - w * 0.013, g - h * 0.12), Vector2(tx, g - h * 0.15), Vector2(tx + w * 0.013, g - h * 0.12)]), dark)
	Ink.circle(self, Vector2(tx, g - h * 0.105), h * 0.005, Color(_look("glow"), 0.9))
	for t: float in [-0.12, -0.095]:
		var x := cx + w * t
		Ink.colored_polygon(self, PackedVector2Array([Vector2(x - w * 0.012, g), Vector2(x, g - h * 0.03), Vector2(x + w * 0.012, g)]), Color(0.7, 0.64, 0.52))
	# Bunting from the hall to the tower.
	var pts := PackedVector2Array()
	for k in 9:
		var f := k / 8.0
		pts.append(Vector2(lerpf(cx + w * 0.06, tx, f), g - h * 0.1 + sin(f * PI) * h * 0.015))
	Ink.polyline(self, pts, Color(0.75, 0.7, 0.55, 0.8), 1.0, true)
	for k in range(1, 8):
		Ink.colored_polygon(self, PackedVector2Array([pts[k] - Vector2(w * 0.003, 0), pts[k] + Vector2(w * 0.003, 0), pts[k] + Vector2(0, h * 0.012)]), Color(0.72, 0.1, 0.12))
	# Tall firs crowding the valley.
	for k in 14:
		var x := w * (0.05 + k * 0.07) + sin(k * 3.1) * w * 0.02
		var base := _ground(x) + h * 0.02
		var tall := h * (0.16 + 0.08 * sin(k * 1.7) ** 2)
		Ink.colored_polygon(self, PackedVector2Array([Vector2(x - w * 0.022, base), Vector2(x, base - tall), Vector2(x + w * 0.022, base)]), _look("near").darkened(0.5))


func _bastion(w: float, h: float) -> void:
	var rock := _look("far").darkened(0.25)
	_island(Vector2(w * 0.2, h * 0.2), w * 0.08, rock, _look("accent"))
	_island(Vector2(w * 0.86, h * 0.26), w * 0.1, rock, _look("accent"))
	# The peak, and the citadel on it.
	var dark := _look("near").darkened(0.2)
	var px := w * 0.6
	var peak := h * 0.36
	Ink.colored_polygon(self, PackedVector2Array([Vector2(px - w * 0.3, h), Vector2(px - w * 0.08, peak + h * 0.06), Vector2(px + w * 0.08, peak + h * 0.06), Vector2(px + w * 0.3, h)]), dark)
	# Three lanes climbing to it.
	var lane := Color(_look("glow"), 0.22)
	for k: float in [-1.0, 0.0, 1.0]:
		var pts := PackedVector2Array()
		for i in 13:
			var f := i / 12.0
			var y := lerpf(h, peak + h * 0.07, f)
			var x := px + k * lerpf(w * 0.22, w * 0.05, f) + sin(f * 9.0 + k) * w * 0.012 * (1.0 - f)
			pts.append(Vector2(x, y))
		Ink.polyline(self, pts, lane, 3.0, true)
	var walls := _look("near").darkened(0.45)
	var top := peak + h * 0.02
	draw_rect(Rect2(px - w * 0.07, top, w * 0.14, h * 0.05), walls)
	for tx: float in [px - w * 0.07, px + w * 0.07]:
		draw_rect(Rect2(tx - w * 0.009, top - h * 0.03, w * 0.018, h * 0.08), walls)
		draw_line(Vector2(tx - w * 0.009, top - h * 0.018), Vector2(tx + w * 0.009, top - h * 0.018), Color(_look("accent"), 0.9), 2.0)
	draw_line(Vector2(px - w * 0.07, top + h * 0.012), Vector2(px + w * 0.07, top + h * 0.012), Color(_look("accent"), 0.7), 2.0)
	# The Great Portal: a ring turning above the walls.
	var c := Vector2(px, top - h * 0.05)
	var r := h * 0.045
	var pulse := 0.75 + 0.25 * sin(_t * 1.6)
	_glow(c, r * 2.2, _look("accent"), 0.5 * pulse)
	Ink.circle(self, c, r * 0.85, Color(0.35, 0.7, 1.0, 0.55 * pulse))
	for i in 12:
		var a := _t * 0.4 + TAU * i / 12.0
		Ink.circle(self, c + Vector2(cos(a), sin(a)) * r, r * 0.16, walls.lightened(0.25))
		Ink.circle(self, c + Vector2(cos(a), sin(a)) * r, r * 0.05, _look("accent"))
	# A pillar of mist rising from it.
	draw_rect(Rect2(c.x - r * 0.15, 0, r * 0.3, c.y - r), Color(_look("accent"), 0.06 + 0.03 * pulse))


## Port Vael at night: the sea to the horizon under the moon, its waves catching the light; the town
## up on the left with a few windows lit; the harbour wall and a breakwater running out to the dark
## lighthouse; a wreck and the drowned bell tower out on the flats, the Mist Tide moving round them.
## Fontanova from the sea: the island's hill under the moon, the temple's broken colonnade on top
## with the god's violet light in it, olives on the slope, the moon's road gold on the water, and the
## other islands of the archipelago dark along the horizon.
## Selvaria by night: in the glade, the Heart Oak's vast crown over the treeline, a green light round its
## foot; far off a lodge's window lit; the White Hart standing pale in the grass; fireflies drifting.
## Campanara: the Carillon's tower against a sky lit by the battle, the Old Town's roofs and towers at
## its foot, airships with their searchlights crossing above, fires on the horizon.
func _campanara(w: float, h: float) -> void:
	var near := _look("near")
	var ground := h * 0.8
	# Fires along the far shore, and the glow of them in the smoke.
	for k in 5:
		var x := w * (0.58 + k * 0.08)
		_glow(Vector2(x, ground - h * 0.03), h * (0.12 + 0.03 * sin(_t * 2.0 + k)), _look("accent"), 0.28)
	# Searchlight beams from the airships, sweeping.
	for k in 2:
		var ship := Vector2(w * (0.22 + 0.5 * k) + sin(_t * 0.15 + k) * w * 0.04, h * (0.22 + 0.06 * k))
		var sweep := sin(_t * 0.5 + k * 2.0) * w * 0.16
		Ink.colored_polygon(self, PackedVector2Array([ship + Vector2(-3, 4), ship + Vector2(3, 4), Vector2(ship.x + sweep + w * 0.05, ground), Vector2(ship.x + sweep - w * 0.05, ground)]), Color(1.0, 0.9, 0.7, 0.07))
		# The airship: a long envelope over a hull, a propeller each side.
		var env := PackedVector2Array()
		for i in 20:
			var a := TAU * i / 20.0
			env.append(ship + Vector2(cos(a) * w * 0.07, sin(a) * h * 0.035 - h * 0.04))
		Ink.colored_polygon(self, env, Color(0.12, 0.1, 0.12))
		Ink.colored_polygon(self, PackedVector2Array([ship + Vector2(-w * 0.045, -h * 0.005), ship + Vector2(w * 0.05, -h * 0.005), ship + Vector2(w * 0.035, h * 0.02), ship + Vector2(-w * 0.035, h * 0.02)]), Color(0.1, 0.07, 0.06))
		for i in 4:
			Ink.circle(self, ship + Vector2(-w * 0.03 + i * w * 0.02, h * 0.008), 1.6, Color(1.0, 0.75, 0.4))
	# The Bell-Mountain: four walled tiers stepping up, each crowded with houses and lit windows, the
	# Carillon on the Crown at the top.
	var c := Vector2(w * 0.5, ground)
	var tiers := 4
	var top := ground
	for i in tiers:
		var half_w := w * (0.44 - i * 0.095)
		var foot := ground - h * (0.02 + i * 0.105)
		var crest := foot - h * 0.085
		var wall := Color(near.r + 0.02 * i, near.g + 0.015 * i, near.b + 0.01 * i)
		draw_rect(Rect2(c.x - half_w, crest, half_w * 2.0, ground - crest), wall)
		# Merlons along its rim, and windows lit in its wall.
		var merlons := int(half_w * 2.0 / 7.0)
		for k in merlons:
			if k % 2 == 0:
				draw_rect(Rect2(c.x - half_w + k * 7.0, crest - 3.0, 4.0, 3.0), wall)
		for k in int(half_w / 11.0):
			var wx := c.x - half_w + 6.0 + k * 22.0 + (i * 7) % 9
			draw_rect(Rect2(wx, crest + h * 0.03 + (k % 2) * h * 0.02, 2.0, 3.0), Color(1.0, 0.78, 0.42, 0.85))
		# Houses along its top, their roofs pitched, domed or flat.
		var houses := int(half_w * 2.0 / (w * 0.05))
		for k in houses:
			var x := c.x - half_w + (k + 0.5) * half_w * 2.0 / houses
			if i == tiers - 1 and absf(x - c.x) < w * 0.07:
				continue
			var tall := h * (0.03 + 0.015 * ((k * 7 + i) % 3))
			draw_rect(Rect2(x - w * 0.018, crest - tall, w * 0.036, tall + 1.0), wall)
			if (k + i) % 3 == 0:
				Ink.circle(self, Vector2(x, crest - tall), w * 0.016, wall)
			elif (k + i) % 3 == 1:
				Ink.colored_polygon(self, PackedVector2Array([Vector2(x - w * 0.022, crest - tall), Vector2(x, crest - tall - h * 0.025), Vector2(x + w * 0.022, crest - tall)]), wall)
			draw_rect(Rect2(x - 1.0, crest - tall * 0.6, 2.0, 2.5), Color(1.0, 0.78, 0.42, 0.8))
		top = crest
	# The Carillon's tower on the Crown: the shaft, the clock's face glowing, the belfry, the spire.
	var tw := w * 0.03
	var base_y := top
	_glow(Vector2(c.x, base_y - h * 0.16), h * 0.09, _look("glow"), 0.25)
	draw_rect(Rect2(c.x - tw, base_y - h * 0.2, tw * 2.0, h * 0.2 + 2.0), near)
	draw_rect(Rect2(c.x - tw * 0.85, base_y - h * 0.27, tw * 1.7, h * 0.07), near)
	for k in 3:
		draw_rect(Rect2(c.x - tw * 0.62 + k * tw * 0.48, base_y - h * 0.26, tw * 0.28, h * 0.045), Color(0.25, 0.14, 0.1))
	Ink.colored_polygon(self, PackedVector2Array([Vector2(c.x - tw, base_y - h * 0.27), Vector2(c.x, base_y - h * 0.37), Vector2(c.x + tw, base_y - h * 0.27)]), near)
	Ink.circle(self, Vector2(c.x, base_y - h * 0.16), tw * 0.65, Color(0.98, 0.88, 0.62))
	draw_line(Vector2(c.x, base_y - h * 0.16), Vector2(c.x + tw * 0.3, base_y - h * 0.16 - tw * 0.4), near, 2.0, true)
	draw_line(Vector2(c.x, base_y - h * 0.16), Vector2(c.x - tw * 0.15, base_y - h * 0.16 + tw * 0.5), near, 1.6, true)
	draw_rect(Rect2(c.x - tw * 3.2, base_y - h * 0.07, tw * 2.4, h * 0.07 + 1.0), near)
	draw_rect(Rect2(0, ground, w, h - ground), near)


## Titella: the great arch from the back of the stalls, the curtain drawn up at each side of it; the cross over the
## house, and three of the troupe on their threads, in the light of the footlights. Their threads go up out of sight,
## to two long hands.
func _titella(w: float, h: float) -> void:
	var c := w * 0.5
	var floor_y := h * 0.74
	var half := minf(w * 0.36, h * 0.72)
	# The back of the stage, and a painted moon.
	draw_rect(Rect2(c - half, h * 0.16, half * 2.0, floor_y - h * 0.16), Color(0.1, 0.06, 0.14))
	_glow(Vector2(c, h * 0.4), h * 0.34, Color(1.0, 0.72, 0.42), 0.3)
	Ink.circle(self, Vector2(c + half * 0.3, h * 0.3), h * 0.05, Color(0.95, 0.85, 0.62))
	for k in 9: # a painted city
		var x := c - half + half * 2.0 * (k + 0.5) / 9.0
		var tall := h * (0.13 + 0.07 * sin(k * 2.3))
		draw_rect(Rect2(x - half * 0.1, floor_y - tall, half * 0.2, tall), Color(0.18, 0.1, 0.2).lightened(0.03 * (k % 3)))
		Ink.colored_polygon(self, PackedVector2Array([Vector2(x - half * 0.12, floor_y - tall), Vector2(x, floor_y - tall - h * 0.05), Vector2(x + half * 0.12, floor_y - tall)]), Color(0.3, 0.1, 0.14))
		draw_rect(Rect2(x - 2.0, floor_y - tall * 0.6, 4.0, 6.0), Color(1.0, 0.76, 0.4, 0.8))
	# Its boards.
	Ink.colored_polygon(self, PackedVector2Array([Vector2(c - half * 0.86, floor_y), Vector2(c + half * 0.86, floor_y), Vector2(c + half * 1.1, h * 0.86), Vector2(c - half * 1.1, h * 0.86)]), Color(0.42, 0.26, 0.16))
	for k in 13:
		var f := k / 12.0
		draw_line(Vector2(lerpf(c - half * 0.86, c + half * 0.86, f), floor_y), Vector2(lerpf(c - half * 1.1, c + half * 1.1, f), h * 0.86), Color(0.24, 0.14, 0.1), 1.6, true)
	# Three of the troupe.
	for k in 3:
		var sway := sin(_t * 0.9 + k * 2.0) * h * 0.012
		var at := Vector2(c + (k - 1) * half * 0.5 + sway, h * (0.6 + 0.02 * sin(_t * 1.3 + k)) - (h * 0.03 if k == 1 else 0.0))
		var hold := Vector2(c + (k - 1) * half * 0.2, -10.0)
		var tone: Color = [Color(0.1, 0.5, 0.48), Color(0.78, 0.12, 0.14), Color(0.92, 0.66, 0.7)][k]
		var s := h * 0.052
		for arm: float in [-1.0, 1.0]:
			var hand := at + Vector2(arm * s * 1.5, -s * (0.3 + 0.5 * sin(_t * 1.1 + k + arm)))
			draw_line(hand, hold + Vector2(arm * 26.0, 0), Color(1.0, 0.5, 0.42, 0.75), 1.4, true)
			draw_line(at + Vector2(arm * s * 0.45, -s * 0.3), hand, Color(0.86, 0.72, 0.56), s * 0.28, true)
			var foot := at + Vector2(arm * s * (0.4 + 0.2 * sin(_t * 1.4 + k)), s * 2.5)
			draw_line(at + Vector2(arm * s * 0.25, s * 0.8), foot, Color(0.2, 0.16, 0.2) if k != 2 else tone, s * 0.32, true)
		draw_line(at + Vector2(0, -s * 1.8), hold, Color(1.0, 0.5, 0.42, 0.75), 1.4, true)
		if k == 2:
			Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-s * 1.5, s * 1.1), at + Vector2(-s * 0.3, s * 0.4), at + Vector2(s * 0.3, s * 0.4), at + Vector2(s * 1.5, s * 1.1), at + Vector2(0, s * 0.8)]), tone.lightened(0.2))
		Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-s * 0.6, -s * 0.6), at + Vector2(s * 0.6, -s * 0.6), at + Vector2(s * 0.42, s * 1.0), at + Vector2(-s * 0.42, s * 1.0)]), tone)
		Ink.circle(self, at + Vector2(0, -s * 1.15), s * 0.52, Color(0.94, 0.84, 0.72))
		if k == 1:
			draw_rect(Rect2(at + Vector2(-s * 0.45, -s * 2.6), Vector2(s * 0.9, s * 1.15)), Color(0.08, 0.07, 0.1))
		elif k == 0:
			for arm: float in [-1.0, 1.0]:
				Ink.colored_polygon(self, PackedVector2Array([at + Vector2(0, -s * 1.5), at + Vector2(arm * s * 0.5, -s * 1.4), at + Vector2(arm * s * 1.1, -s * 2.0)]), Color(0.78, 0.12, 0.14) if arm > 0.0 else tone)
	# The footlights, along the edge.
	for k in 9:
		var at := Vector2(lerpf(c - half * 0.96, c + half * 0.96, k / 8.0), h * 0.85)
		_glow(at, h * 0.07, _look("glow"), 0.34 + 0.05 * sin(_t * 5.0 + k * 1.7))
		Ink.circle(self, at, h * 0.012, Color(1.0, 0.9, 0.62))
	# The curtain at each side, in folds, and the arch of gilt it hangs from.
	for side: float in [-1.0, 1.0]:
		for k in 6:
			var x0 := c + side * half * (1.04 - k * 0.075)
			var x1 := c + side * half * (1.04 - (k + 1) * 0.075)
			var low := h * (0.9 - k * k * 0.018)
			Ink.colored_polygon(self, PackedVector2Array([Vector2(x0, h * 0.1), Vector2(x1, h * 0.1), Vector2(x1 + side * half * 0.05, low - h * 0.03), Vector2(x0 + side * half * 0.05, low)]), Color(0.62, 0.07, 0.11) if k % 2 == 0 else Color(0.4, 0.03, 0.07))
		draw_rect(Rect2(c + side * half * 1.08 - h * 0.035, h * 0.14, h * 0.07, h * 0.78), Color(0.72, 0.5, 0.18))
		draw_rect(Rect2(c + side * half * 1.08 - h * 0.012, h * 0.16, h * 0.024, h * 0.74), Color(0.93, 0.72, 0.32))
	for k in 24:
		var f0 := k / 24.0
		var f1 := (k + 1) / 24.0
		var a := Vector2(c - cos(f0 * PI) * half * 1.08, h * 0.17 - sin(f0 * PI) * h * 0.12)
		var b := Vector2(c - cos(f1 * PI) * half * 1.08, h * 0.17 - sin(f1 * PI) * h * 0.12)
		draw_line(a, b, Color(0.72, 0.5, 0.18), h * 0.06, true)
		draw_line(a, b, Color(0.93, 0.72, 0.32), h * 0.018, true)
	for k in 17: # its fringe
		var x := lerpf(c - half * 0.96, c + half * 0.96, k / 16.0)
		Ink.colored_polygon(self, PackedVector2Array([Vector2(x - half * 0.062, h * 0.1), Vector2(x + half * 0.062, h * 0.1), Vector2(x, h * (0.2 + 0.015 * (k % 2)))]), Color(0.52, 0.05, 0.09))
	# The backs of the seats.
	for row in 2:
		for k in 16:
			var x := w * (k + 0.5 * row) / 15.0
			var y := h * (0.93 + row * 0.05)
			Ink.circle(self, Vector2(x, y), w * 0.026, Color(0.26, 0.04, 0.07).darkened(0.35 * row))
			draw_rect(Rect2(x - w * 0.026, y, w * 0.052, h * 0.12), Color(0.26, 0.04, 0.07).darkened(0.35 * row))


## Gelmar: the aurora over a frozen sea with bergs at its edge; the star fort on its rock with its guns run out,
## its lamps and the splinter's glow, an airship moored over it; and in the ice below, the armies.
func _gelmar(w: float, h: float) -> void:
	for band in 2:
		var pts: Array[Vector2] = []
		for k in 41:
			var f := k / 40.0
			pts.append(Vector2(w * f, h * (0.2 + band * 0.1 + 0.05 * sin(f * 7.0 + band * 2.0 + _t * 0.12) + 0.025 * sin(f * 17.0 - _t * 0.2))))
		for k in 40:
			var tall := h * (0.13 + 0.07 * sin(k * 1.7 + _t * 0.5 + band))
			var lit := Color(0.16, 0.86, 0.72, 0.34 - band * 0.14)
			draw_primitive(PackedVector2Array([pts[k], pts[k + 1], pts[k + 1] - Vector2(0, tall), pts[k] - Vector2(0, tall)]), PackedColorArray([lit, lit, Color(0.3, 0.3, 0.8, 0.0), Color(0.3, 0.3, 0.8, 0.0)]), PackedVector2Array())
	# Bergs on the horizon.
	var sea := h * 0.6
	for k in 11:
		var x := w * (0.02 + 0.098 * k)
		var s := h * (0.045 + 0.035 * (k * 5 % 4) / 3.0)
		Ink.colored_polygon(self, PackedVector2Array([Vector2(x - s * 1.4, sea), Vector2(x - s * 0.4, sea - s * 1.5), Vector2(x + s * 0.4, sea - s * 0.9), Vector2(x + s * 1.3, sea)]), Color(0.3, 0.52, 0.66))
		Ink.colored_polygon(self, PackedVector2Array([Vector2(x - s * 1.4, sea), Vector2(x - s * 0.4, sea - s * 1.5), Vector2(x - s * 0.1, sea)]), Color(0.55, 0.77, 0.88))
	Ink.polygon(self, PackedVector2Array([Vector2(0, sea), Vector2(w, sea), Vector2(w, h), Vector2(0, h)]), PackedColorArray([Color(0.46, 0.66, 0.78), Color(0.46, 0.66, 0.78), Color(0.1, 0.24, 0.36), Color(0.1, 0.24, 0.36)]))
	# The armies in the ice: ranks of dark shapes, spears up, fainter the deeper.
	for row in 3:
		for k in 17:
			var x := w * (0.03 + 0.06 * k) + row * w * 0.02
			var y := h * (0.8 + row * 0.075)
			var s := h * (0.018 + row * 0.008)
			var dark := Color(0.03, 0.1, 0.18, 0.55)
			Ink.circle(self, Vector2(x, y - s * 1.6), s * 0.55, dark)
			draw_rect(Rect2(x - s * 0.55, y - s * 1.1, s * 1.1, s * 1.9), dark)
			draw_line(Vector2(x + s * 0.9, y + s * 0.6), Vector2(x + s * 0.9, y - s * 3.0), dark, 1.6, true)
			if k % 3 == 0:
				Ink.circle(self, Vector2(x - s * 0.2, y - s * 1.65), s * 0.12, Color(0.5, 0.95, 1.0, 0.5 + 0.4 * sin(_t * 1.1 + k + row)))
	for k in 12: # cracks, running out from the rock
		var a := PI * (0.06 + 0.88 * k / 11.0)
		var line := PackedVector2Array()
		for n in 6:
			var r := h * (0.12 + 0.1 * n)
			line.append(Vector2(w * 0.5 + cos(a + 0.06 * sin(n * 2.3 + k)) * r * 1.9, h * 0.665 + sin(a + 0.06 * sin(n * 2.3 + k)) * r * 0.62))
		Ink.polyline(self, line, Color(0.86, 0.97, 1.0, 0.5), 1.6, true)
	# The rock and the fort.
	var c := Vector2(w * 0.5, h * 0.66)
	Ink.colored_polygon(self, PackedVector2Array([c + Vector2(-h * 0.46, h * 0.02), c + Vector2(-h * 0.36, -h * 0.05), c + Vector2(h * 0.36, -h * 0.05), c + Vector2(h * 0.46, h * 0.02), c + Vector2(h * 0.2, h * 0.05), c + Vector2(-h * 0.2, h * 0.05)]), Color(0.86, 0.93, 0.98))
	_glow(c + Vector2(0, -h * 0.17), h * 0.3, _look("glow"), 0.42)
	var wall := Color(0.2, 0.22, 0.32)
	for part: Array in [[-0.34, -0.12, 0.13], [0.12, 0.34, 0.13], [-0.16, 0.16, 0.115]]:
		var tone := wall.lightened(0.1) if part[0] == -0.16 else wall
		draw_rect(Rect2(c + Vector2(h * part[0], -h * (0.03 + part[2])), Vector2(h * (part[1] - part[0]), h * (part[2] + 0.02))), tone)
		var teeth := int((part[1] - part[0]) * 34.0)
		for k in teeth:
			draw_rect(Rect2(c + Vector2(h * (part[0] + (part[1] - part[0]) * (k + 0.2) / teeth), -h * (0.045 + part[2])), Vector2(h * 0.016, h * 0.02)), Color(0.9, 0.95, 1.0))
	draw_rect(Rect2(c + Vector2(-h * 0.034, -h * 0.085), Vector2(h * 0.068, h * 0.075)), Color(0.36, 0.22, 0.12))
	for side: float in [-1.0, 1.0]:
		Ink.circle(self, c + Vector2(side * h * 0.052, -h * 0.075), h * 0.008, _look("glow"))
	draw_line(c + Vector2(0, -h * 0.16), c + Vector2(h * 0.075, -h * 0.185), Color(0.86, 0.66, 0.34), h * 0.017, true)
	draw_line(c + Vector2(-h * 0.24, -h * 0.17), c + Vector2(-h * 0.32, -h * 0.19), Color(0.86, 0.66, 0.34), h * 0.013, true)
	var heart := c + Vector2(0, -h * 0.24)
	Ink.colored_polygon(self, PackedVector2Array([heart + Vector2(0, -h * 0.05), heart + Vector2(h * 0.018, 0), heart + Vector2(0, h * 0.05), heart + Vector2(-h * 0.018, 0)]), Color(1.0, 0.94, 0.78))
	# The ship that brought it.
	var ship := c + Vector2(h * 0.28, -h * 0.3 + sin(_t * 0.5) * h * 0.004)
	var skin := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		skin.append(ship + Vector2(cos(a) * h * 0.13, sin(a) * h * 0.042))
	Ink.colored_polygon(self, skin, Color(0.18, 0.28, 0.5))
	draw_line(ship + Vector2(-h * 0.12, 0), ship + Vector2(h * 0.12, 0), Color(0.86, 0.66, 0.34), 2.4, true)
	draw_rect(Rect2(ship + Vector2(-h * 0.05, h * 0.045), Vector2(h * 0.1, h * 0.022)), Color(0.34, 0.2, 0.12))
	draw_line(ship + Vector2(-h * 0.03, h * 0.05), c + Vector2(h * 0.2, -h * 0.16), Color(0.1, 0.12, 0.18), 1.4, true)
	for k in 60: # snow
		var at := Vector2(fposmod(k * 0.6180339 * w + _t * (9.0 + k % 5 * 3.0), w), fposmod(k * 0.7548776 * h + _t * (14.0 + k % 7 * 3.0), h))
		Ink.circle(self, at, 1.0 + (k % 3) * 0.5, Color(0.95, 0.98, 1.0, 0.6))


## Alhora: one skyline, half of it the city with its lamps lit and half the ruin of the same houses in the
## sand, and where they meet, the tower of the water clock with its great face.
func _alhora(w: float, h: float) -> void:
	_glow(Vector2(w * 0.24, h * 0.2), h * 0.22, _look("glow"), 0.34)
	Ink.circle(self, Vector2(w * 0.24, h * 0.2), h * 0.05, _look("glow"))
	var line := h * 0.66
	for k in 4: # dunes, far to near
		var dune := PackedVector2Array()
		for i in 49:
			var u := i / 48.0
			dune.append(Vector2(w * u, h * (0.6 + k * 0.085) - h * 0.045 * sin(u * (5.0 + k * 1.7) + k * 2.1) - h * 0.012 * sin(u * 19.0 + k)))
		dune.append(Vector2(w, h))
		dune.append(Vector2(0, h))
		var col := Color("a8714a").lerp(Color("5c3826"), k / 3.0)
		if k == 1:
			_skyline(w, h, line)
		Ink.colored_polygon(self, dune, col)
	for k in 26: # sand on the wind, on the ruined side
		var at := Vector2(w * 0.5 + fposmod(k * 0.6180339 * w * 0.5 + _t * (20.0 + k % 5 * 7.0), w * 0.5), h * (0.5 + 0.45 * fposmod(k * 0.7548776, 1.0)))
		draw_line(at, at + Vector2(h * 0.03, -h * 0.004), Color(1.0, 0.86, 0.6, 0.35), 1.4, true)


## Endins: looking across the hollow. Fields all round and overhead, the sun in the middle of it with its iron eyelid
## going round, one half of the land in the day and the other in a night full of windows; below, the terraces, the
## aqueduct along their edge, and the tower that holds the lid.
const FIELDS: Array[Color] = [Color("e0ab3c"), Color("7f9a45"), Color("b98b4a"), Color("9a86c4"), Color("6fae86"), Color("d9c48c"), Color("5f8a4a"), Color("cf7f4a")]
const NIGHT_LAND := Color(0.075, 0.1, 0.27)

func _endins(w: float, h: float) -> void:
	var sun := Vector2(w * 0.57, h * 0.33)
	var lid := _t * 0.05 + 0.5 # the way the day looks
	const RINGS := 13
	const PARTS := 44
	var at := PackedVector2Array()
	var tones := PackedColorArray()
	var order := PackedInt32Array()
	for k in RINGS:
		var r0 := h * (0.17 + 0.105 * k + 0.006 * k * k)
		var r1 := h * (0.17 + 0.105 * (k + 1) + 0.006 * (k + 1) * (k + 1))
		for i in PARTS:
			var a0 := TAU * (i + 0.5 * (k % 2)) / PARTS
			var a1 := TAU * (i + 1 + 0.5 * (k % 2)) / PARTS
			var mid := (a0 + a1) * 0.5
			var far := 1.0 - float(k) / RINGS # deep in the hollow it is all air
			var tone: Color = FIELDS[posmod(i * 7 + k * 5 + (i * k) % 3, FIELDS.size())].lerp(Color(0.92, 0.88, 0.7), far * 0.55)
			tone = (NIGHT_LAND.lerp(tone, 0.12)).lerp(tone, smoothstep(-0.12, 0.12, cos(mid - lid)))
			var n := at.size()
			for q: Array in [[a0, 0.0 if k == 0 else r0 - h * 0.006], [a1, 0.0 if k == 0 else r0 - h * 0.006], [a1, r1], [a0, r1]]:
				at.append(sun + Vector2(cos(q[0]) * 1.35, sin(q[0])) * float(q[1]))
				tones.append(tone)
			order.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, at, tones)
	for k in 90: # hamlets: white by day, by night their windows
		var a := k * 2.39996
		var r := h * (0.24 + 0.92 * fposmod(k * 0.7548776, 1.0))
		var p := sun + Vector2(cos(a) * 1.35, sin(a)) * r
		var s := h * (0.004 + 0.007 * r / h)
		if cos(a - lid) > 0.0:
			draw_rect(Rect2(p - Vector2(s, s * 0.8), Vector2(s * 2.0, s * 1.6)), Color(0.98, 0.96, 0.9, 0.9))
			draw_rect(Rect2(p - Vector2(s, s * 1.3), Vector2(s * 2.0, s * 0.6)), Color(0.8, 0.42, 0.28, 0.9))
		else:
			Ink.circle(self, p, s * 0.55, Color(1.0, 0.8, 0.42, 0.75 + 0.2 * sin(_t * 1.3 + k)))
	# The sun, and half of an eyelid over it.
	_glow(sun, h * 0.52, _look("glow"), 0.42)
	Ink.circle(self, sun, h * 0.082, Color(1.0, 0.95, 0.8))
	var shell := PackedVector2Array()
	for i in 25:
		shell.append(sun + Vector2.from_angle(lid + PI * 0.5 + PI * i / 24.0) * h * 0.112)
	Ink.colored_polygon(self, shell, Color(0.1, 0.13, 0.25))
	for k in 5: # its ribs, drawn as the seams of a globe
		var rib := PackedVector2Array()
		for i in 17:
			var f := lerpf(-1.0, 1.0, i / 16.0)
			rib.append(sun + (Vector2.from_angle(lid + PI * 0.5) * f + Vector2.from_angle(lid + PI) * sqrt(1.0 - f * f) * k / 4.0) * h * 0.112)
		Ink.polyline(self, rib, Color(0.93, 0.7, 0.32), 2.2 if k in [0, 4] else 1.4, true)
	for k in 5: # and its lashes
		var a := lid + PI * (0.62 + 0.19 * k)
		draw_line(sun + Vector2.from_angle(a) * h * 0.115, sun + Vector2.from_angle(a) * h * 0.15, Color(0.93, 0.7, 0.32), 2.4, true)
	# The near terraces, step under step, with the aqueduct along the highest of them.
	var bright := smoothstep(-0.5, 0.5, sin(lid)) # whether the day looks down here
	for row in 5:
		var line := PackedVector2Array()
		var y := h * (0.69 + row * 0.066)
		for i in 33:
			var u := i / 32.0
			line.append(Vector2(w * u, y - h * 0.16 * pow(absf(u - 0.56) * 1.7, 2.0) * (1.0 - row * 0.12) + h * 0.006 * sin(u * 21.0 + row * 2.0)))
		var top := line.duplicate()
		line.append(Vector2(w, h))
		line.append(Vector2(0, h))
		var ground := FIELDS[[5, 0, 1, 3, 6][row]].darkened(0.16)
		var wall := Color("bda883").darkened(0.1 * row)
		var dim := NIGHT_LAND.lerp(ground, 0.2)
		if row == 0:
			for k in 24: # arches
				var x := w * (k + 0.5) / 24.0
				var foot := y - h * 0.16 * pow(absf(x / w - 0.56) * 1.7, 2.0)
				var stone := NIGHT_LAND.lerp(wall, 0.3).lerp(wall, bright)
				draw_rect(Rect2(x - w * 0.0045, foot - h * 0.055, w * 0.009, h * 0.06), stone)
				Ink.arc(self, Vector2(x + w / 48.0, foot - h * 0.036), w * 0.0165, PI, TAU, 9, stone, h * 0.011, true)
			var deck := PackedVector2Array()
			for p in top:
				deck.append(p - Vector2(0, h * 0.062))
			Ink.polyline(self, deck, NIGHT_LAND.lerp(wall, 0.3).lerp(wall.lightened(0.15), bright), h * 0.014, true)
		Ink.colored_polygon(self, line, dim.lerp(ground, bright))
		Ink.polyline(self, top, NIGHT_LAND.lerp(wall, 0.35).lerp(wall.lightened(0.2), bright), h * 0.013, true)
		for k in 34: # what grows on it
			var u := fposmod(k * 0.6180339 + row * 0.23, 1.0)
			var foot := y - h * 0.16 * pow(absf(u - 0.56) * 1.7, 2.0) * (1.0 - row * 0.12) + h * 0.03
			var leaf := [Color("6d8a4a"), Color("f0b73a"), Color("7fae62"), Color("a88fe0"), Color("55753f")][row] as Color
			leaf = NIGHT_LAND.lerp(leaf, 0.28).lerp(leaf, bright)
			Ink.colored_polygon(self, PackedVector2Array([Vector2(w * u - h * 0.009, foot), Vector2(w * u, foot - h * (0.026 + 0.008 * (k % 3))), Vector2(w * u + h * 0.009, foot)]), leaf)
	# The tower under the sun, white and blue, its lamps lit.
	var foot := Vector2(sun.x, h * 0.8)
	var lime := NIGHT_LAND.lerp(Color("efe9da"), 0.45).lerp(Color("efe9da"), bright)
	var tile := NIGHT_LAND.lerp(Color("2f66a8"), 0.5).lerp(Color("2f66a8"), bright)
	for k in 3:
		var half := h * (0.05 - 0.012 * k)
		var up := h * 0.1 * k
		draw_rect(Rect2(foot.x - half, foot.y - up - h * 0.1, half * 2.0, h * 0.1), lime.darkened(0.05 * k))
		draw_rect(Rect2(foot.x - half - h * 0.006, foot.y - up - h * 0.104, half * 2.0 + h * 0.012, h * 0.014), tile)
		draw_rect(Rect2(foot.x - h * 0.007, foot.y - up - h * 0.068, h * 0.014, h * 0.034), Color(1.0, 0.8, 0.42))
	draw_line(foot + Vector2(0, -h * 0.3), sun + Vector2(0, h * 0.11), Color(0.85, 0.64, 0.3), 2.6, true)


## Rodamón: first light behind the hills, the beast walking across it with the town alight on its back, and a long way
## behind it another, chained, with fires on its deck.
func _rodamon(w: float, h: float) -> void:
	var sun := Vector2(w * 0.8, h * 0.62)
	_glow(sun, h * 0.62, _look("accent"), 0.5)
	for k in 4: # hills going past, the near ones faster
		var pace := _t * h * 0.012 * (k + 1)
		var hill := PackedVector2Array()
		for i in 49:
			var x := w * i / 48.0
			var u := (x + pace) / h
			hill.append(Vector2(x, h * (0.6 + k * 0.05) - h * (0.075 - k * 0.012) * (sin(u * (2.1 + k * 0.6) + k * 2.0) * 0.6 + sin(u * (4.7 + k) + k) * 0.4)))
		hill.append(Vector2(w, h))
		hill.append(Vector2(0, h))
		Ink.colored_polygon(self, hill, Color(0.52, 0.4, 0.42).lerp(Color(0.13, 0.17, 0.14), k / 3.0))
		if k == 0:
			_walker(Vector2(w * 0.17, h * 0.55), h * 0.2, _t * 1.43 + 1.0, true)
		elif k == 2:
			_walker(Vector2(w * 0.52, h * 0.55), h * 0.56, _t * 1.43, false)
	for k in 26: # pines, close by, going the other way
		var x := fposmod(k * 0.6180339 * w * 1.3 - _t * h * 0.09, w * 1.3) - w * 0.15
		var s := h * (0.11 + 0.07 * (k * 5 % 4) / 3.0)
		var foot := Vector2(x, h * (0.98 + 0.03 * (k % 3)))
		for q in 3:
			Ink.colored_polygon(self, PackedVector2Array([foot + Vector2(-s * (0.36 - q * 0.08), -s * q * 0.5), foot + Vector2(0, -s * (0.95 + q * 0.5)), foot + Vector2(s * (0.36 - q * 0.08), -s * q * 0.5)]), Color(0.05, 0.09, 0.07))


## One of its kind, `s` from tail to brow, walking towards the light: `chained` with a war fort for a town.
func _walker(at: Vector2, s: float, step: float, chained: bool) -> void:
	var hide := Color(0.32, 0.27, 0.3) if chained else Color(0.17, 0.19, 0.18)
	var shell := Color(0.27, 0.22, 0.25) if chained else Color(0.24, 0.18, 0.13)
	at.y += sin(step * 2.0) * s * 0.006
	for far in [true, false]:
		for k in 3:
			var swing := sin(step + PI * float((k + int(far)) % 2))
			var hip := at + Vector2((-0.27 + k * 0.25) * s, s * 0.03)
			var foot := hip + Vector2(swing * s * 0.07, s * 0.27 - maxf(0.0, cos(step + PI * float((k + int(far)) % 2))) * s * 0.03)
			var knee := hip.lerp(foot, 0.5) + Vector2(s * 0.02, 0)
			var tone := hide.darkened(0.35) if far else hide
			draw_line(hip, knee, tone, s * 0.085, true)
			draw_line(knee, foot, tone, s * 0.07, true)
			draw_rect(Rect2(foot - Vector2(s * 0.045, s * 0.012), Vector2(s * 0.1, s * 0.03)), tone)
	var spine := PackedVector2Array([at + Vector2(s * 0.3, s * 0.0), at + Vector2(s * 0.43, -s * 0.02), at + Vector2(s * 0.54, -s * 0.09), at + Vector2(s * 0.62, -s * 0.13)])
	for k in 3:
		draw_line(spine[k], spine[k + 1], hide, s * (0.15 - k * 0.022), true)
		Ink.circle(self, spine[k + 1], s * (0.068 - k * 0.011), hide)
	var brow := spine[3]
	Ink.colored_polygon(self, PackedVector2Array([brow + Vector2(-s * 0.06, -s * 0.07), brow + Vector2(s * 0.05, -s * 0.06), brow + Vector2(s * 0.17, s * 0.02), brow + Vector2(s * 0.14, s * 0.06), brow + Vector2(-s * 0.04, s * 0.065)]), hide.lightened(0.05))
	for q in 5: # a horn, out and forward
		var a := brow + Vector2(-0.03 + q * 0.026, -0.06 - 0.05 * sin(q * 0.55)) * s
		var b := brow + Vector2(-0.03 + (q + 1) * 0.026, -0.06 - 0.05 * sin((q + 1) * 0.55)) * s
		draw_line(a, b, Color(0.7, 0.64, 0.52), s * (0.03 - q * 0.005), true)
	Ink.circle(self, brow + Vector2(s * 0.035, -s * 0.012), s * 0.011, Color(1.0, 0.24, 0.12) if chained else _look("glow"))
	var back := PackedVector2Array()
	for i in 21:
		var a := PI + PI * i / 20.0
		back.append(at + Vector2(cos(a) * s * 0.4, sin(a) * s * 0.13 + s * 0.05))
	back.append(at + Vector2(s * 0.36, s * 0.09))
	back.append(at + Vector2(-s * 0.36, s * 0.09))
	Ink.colored_polygon(self, back, shell)
	var deck := at + Vector2(0, -s * 0.065)
	if chained:
		for k in 15:
			var x := (-0.27 + k * 0.0385) * s
			Ink.colored_polygon(self, PackedVector2Array([deck + Vector2(x - s * 0.017, 0), deck + Vector2(x, -s * (0.1 + 0.02 * (k * 3 % 4))), deck + Vector2(x + s * 0.017, 0)]), shell.darkened(0.25))
		for x: float in [-0.2, 0.02, 0.2]:
			_glow(deck + Vector2(x * s, -s * 0.12), s * 0.12, Color(1.0, 0.45, 0.2), 0.7)
		return
	_glow(deck + Vector2(0, -s * 0.1), s * 0.34, _look("glow"), 0.4)
	draw_rect(Rect2(deck + Vector2(-s * 0.29, -s * 0.085), Vector2(s * 0.58, s * 0.1)), Color(0.31, 0.2, 0.13))
	for k in 12:
		draw_rect(Rect2(deck + Vector2((-0.285 + k * 0.049) * s, -s * 0.1), Vector2(s * 0.028, s * 0.018)), Color(0.42, 0.28, 0.17))
		if k % 2 == 0 and k < 11:
			Ink.circle(self, deck + Vector2((-0.24 + k * 0.05) * s, -s * 0.045), s * 0.014, [Color(0.66, 0.22, 0.15), Color(0.84, 0.62, 0.24), Color(0.2, 0.32, 0.56)][k / 2 % 3])
	for k in 7: # roofs, lamps, and the mill turning
		var foot := deck + Vector2((-0.235 + k * 0.078) * s, -s * 0.085)
		var tall := s * (0.045 + 0.018 * (k * 3 % 4) / 2.0)
		draw_rect(Rect2(foot - Vector2(s * 0.026, tall), Vector2(s * 0.052, tall)), Color(0.72, 0.66, 0.56))
		Ink.colored_polygon(self, PackedVector2Array([foot + Vector2(-s * 0.036, -tall), foot + Vector2(0, -tall - s * 0.05), foot + Vector2(s * 0.036, -tall)]), Color(0.45, 0.33, 0.17))
		draw_rect(Rect2(foot - Vector2(s * 0.006, tall * 0.7), Vector2(s * 0.012, s * 0.016)), _look("glow"))
	var mill := deck + Vector2(s * 0.1, -s * 0.2)
	draw_line(mill, mill + Vector2(0, s * 0.11), Color(0.7, 0.64, 0.54), s * 0.04, true)
	for k in 4:
		var a := _t * 0.6 + TAU * k / 4.0
		draw_line(mill, mill + Vector2(cos(a), sin(a)) * s * 0.085, Color(0.86, 0.8, 0.66), s * 0.012, true)
	for k in 3:
		var pole := deck + Vector2((-0.27 + k * 0.27) * s, -s * 0.1)
		draw_line(pole, pole - Vector2(0, s * 0.12), Color(0.16, 0.11, 0.08), s * 0.006, true)
		var tip := pole - Vector2(0, s * 0.12)
		Ink.colored_polygon(self, PackedVector2Array([tip, tip + Vector2(-s * 0.075, s * (0.02 + 0.006 * sin(_t * 3.0 + k))), tip + Vector2(0, s * 0.036)]), Color(0.68, 0.22, 0.15) if k != 1 else Color(0.86, 0.62, 0.24))


func _skyline(w: float, h: float, line: float) -> void:
	for k in 15:
		var x := w * (0.04 + 0.066 * k)
		if absf(x - w * 0.5) < h * 0.1:
			continue
		var wide := h * (0.075 + 0.02 * (k * 3 % 4))
		var tall := h * (0.12 + 0.05 * (k * 7 % 5) / 2.0)
		if x < w * 0.5:
			var white := Color("e9d9bd").darkened(0.16 * (k % 3))
			draw_rect(Rect2(x - wide * 0.5, line - tall, wide, tall + h * 0.1), white)
			draw_rect(Rect2(x - wide * 0.55, line - tall, wide * 1.1, h * 0.014), Color("2a7ea8"))
			if k % 4 == 1:
				var dome := PackedVector2Array()
				for i in 13:
					var a := PI + PI * i / 12.0
					dome.append(Vector2(x + cos(a) * wide * 0.42, line - tall + sin(a) * wide * 0.46))
				Ink.colored_polygon(self, dome, Color("2f8fb8"))
				draw_line(Vector2(x, line - tall - wide * 0.45), Vector2(x, line - tall - wide * 0.72), _look("glow"), 2.0, true)
			for i in 2:
				var lamp := Vector2(x + wide * (0.22 if i else -0.22), line - tall * (0.62 - 0.2 * i))
				_glow(lamp, h * 0.03, _look("glow"), 0.5)
				draw_rect(Rect2(lamp - Vector2(h * 0.006, h * 0.011), Vector2(h * 0.012, h * 0.022)), Color(1.0, 0.84, 0.46))
		else:
			var stone := Color("8a5f42").darkened(0.12 * (k % 3))
			var up := tall * (0.45 + 0.4 * (k * 5 % 3) / 2.0)
			Ink.colored_polygon(self, PackedVector2Array([Vector2(x - wide * 0.5, line + h * 0.1), Vector2(x - wide * 0.5, line - up), Vector2(x - wide * 0.2, line - up * 0.72), Vector2(x, line - up * 0.95), Vector2(x + wide * 0.24, line - up * 0.4), Vector2(x + wide * 0.5, line - up * 0.5), Vector2(x + wide * 0.5, line + h * 0.1)]), stone)
			if k % 3 == 0: # an arch with nothing behind it
				Ink.arc(self, Vector2(x + wide * 0.9, line - up * 0.3), wide * 0.36, PI, TAU, 14, stone, h * 0.018, true)
	# The clock.
	var c := Vector2(w * 0.5, line - h * 0.3)
	var r := h * 0.085
	draw_rect(Rect2(c.x - r * 1.05, c.y, r * 1.05, h * 0.42), Color("efe0c4"))
	draw_rect(Rect2(c.x, c.y, r * 1.05, h * 0.42), Color("9a6c48"))
	Ink.colored_polygon(self, PackedVector2Array([c + Vector2(-r * 1.2, -r * 0.7), c + Vector2(0, -r * 2.1), c + Vector2(0, -r * 0.7)]), Color("2f8fb8"))
	Ink.colored_polygon(self, PackedVector2Array([c + Vector2(0, -r * 2.1), c + Vector2(r * 0.55, -r * 1.3), c + Vector2(r * 0.7, -r * 0.7), c + Vector2(0, -r * 0.7)]), Color("7d563b"))
	_glow(c, r * 2.4, _look("glow"), 0.5)
	Ink.circle(self, c, r * 1.12, Color("c9974c"))
	Ink.circle(self, c, r, Color("123e58"))
	for k in 12:
		var a := TAU * k / 12.0
		draw_line(c + Vector2(sin(a), -cos(a)) * r * 0.78, c + Vector2(sin(a), -cos(a)) * r * 0.94, _look("glow"), 2.4, true)
	for hand: Array in [[-_t * 0.5, 0.72, 3.0], [-_t * 0.05 - 0.9, 0.48, 4.2]]: # backwards
		draw_line(c, c + Vector2(sin(hand[0]), -cos(hand[0])) * r * hand[1], Color(1.0, 0.94, 0.78), hand[2], true)


## Astravale: the broken star, its halves apart and its shards still falling round it; the floating regions
## at their heights with the undersides hanging, bridges of light between them, the Orrery's rings turning
## over the middle one, and the Armada coming in small from the left. Below, cloud.
func _astravale(w: float, h: float) -> void:
	var star := Vector2(w * 0.56, h * 0.2)
	var warm := _look("glow")
	_glow(star, h * 0.5, warm, 0.34)
	_glow(star, h * 0.2, Color(1.0, 0.93, 0.82), 0.5)
	for half in 2:
		var side := 1.0 if half else -1.0
		var c := star + Vector2(side * h * 0.022, side * -h * 0.008)
		var lump := PackedVector2Array()
		for i in 9:
			var a := -PI * 0.5 + PI * i / 8.0
			lump.append(c + Vector2(cos(a) * side, sin(a)) * h * 0.062 * (1.0 + 0.14 * sin(i * 2.7 + half * 2.0)))
		Ink.colored_polygon(self, lump, Color(1.0, 0.95, 0.86))
	for k in 22:
		var a := k * 2.39996 + _t * 0.02
		var d := h * (0.1 + 0.012 * k)
		var at := star + Vector2(cos(a) * d * 1.5, sin(a) * d * 0.5)
		var s := h * (0.004 + 0.003 * (k % 4))
		Ink.colored_polygon(self, PackedVector2Array([at + Vector2(0, -s * 1.8), at + Vector2(s, 0), at + Vector2(0, s * 1.8), at + Vector2(-s, 0)]), Color(1.0, 0.86, 0.68, 0.85))
	# A sea of cloud, lit along its tops.
	for row in 4:
		var y := h * (0.74 + row * 0.075)
		var col := Color(0.78, 0.87, 0.93).lerp(Color(0.97, 0.97, 0.95), row / 3.0)
		for k in 15:
			var x := fposmod(w * (k / 13.0) + row * w * 0.031 + _t * (3.0 + row * 2.0), w * 1.16) - w * 0.08
			Ink.circle(self, Vector2(x, y + h * 0.035 * sin(k * 1.9 + row)), h * (0.07 + 0.02 * ((k + row) % 3)), col)
		draw_rect(Rect2(0, y + h * 0.03, w, h), col)
	# The regions, the far ones first: x, y, width, how near (0 far to 1).
	var isles := [[0.36, 0.45, 0.075, 0.1], [0.7, 0.42, 0.07, 0.1], [0.84, 0.53, 0.1, 0.4], [0.2, 0.55, 0.1, 0.4], [0.53, 0.54, 0.15, 0.6], [0.32, 0.7, 0.13, 1.0], [0.76, 0.71, 0.13, 1.0]]
	var tops: Array[Vector2] = []
	for i in isles.size():
		tops.append(Vector2(w * isles[i][0], h * isles[i][1] + sin(_t * 0.4 + i * 1.7) * h * 0.004))
	for link: Array in [[0, 1], [0, 3], [1, 2], [3, 4], [4, 2], [3, 5], [2, 6], [4, 5], [4, 6], [0, 4], [1, 4]]:
		var a := tops[link[0]]
		var b := tops[link[1]]
		var lit := 0.3 + 0.15 * sin(_t * 0.9 + link[0] * 2.0 + link[1])
		draw_line(a, b, Color(_look("accent"), lit * 0.5), 5.0, true)
		draw_line(a, b, Color(1.0, 0.92, 1.0, lit), 1.6, true)
	for i in isles.size():
		var at := tops[i]
		var half: float = w * isles[i][2] * 0.5 * 1.4
		var col := _look("far").lerp(_look("near"), isles[i][3])
		var under := PackedVector2Array([at + Vector2(-half, 0)])
		for k in 9:
			var f := (k + 1) / 10.0
			var x := lerpf(-half, half, f)
			under.append(at + Vector2(x, half * (1.05 - absf(f * 2.0 - 1.0)) * (0.62 + 0.34 * sin(k * 2.6 + i * 1.3))))
		under.append(at + Vector2(half, 0))
		for k in 7:
			var f := (k + 1) / 8.0
			under.append(at + Vector2(lerpf(half, -half, f), -half * 0.09 * sin(f * PI) * (1.0 + 0.4 * sin(k * 2.0 + i))))
		Ink.colored_polygon(self, under, col)
		var green := Color(0.52, 0.64, 0.5).lerp(Color(0.3, 0.52, 0.2), isles[i][3])
		for k in 20:
			var f := k / 20.0
			var g := (k + 1) / 20.0
			var rise0 := half * 0.1 * sin(f * PI) * (1.0 + 0.4 * sin(k * 0.7 + i))
			var rise1 := half * 0.1 * sin(g * PI) * (1.0 + 0.4 * sin((k + 1) * 0.7 + i))
			draw_primitive(PackedVector2Array([at + Vector2(lerpf(-half, half, f), -rise0), at + Vector2(lerpf(-half, half, g), -rise1),
				at + Vector2(lerpf(-half, half, g), rise1 * 0.8 + 1.0), at + Vector2(lerpf(-half, half, f), rise0 * 0.8 + 1.0)]), PackedColorArray([green, green, green, green]), PackedVector2Array())
		var ink := Color(0.9, 0.88, 0.84).lerp(Color(0.8, 0.77, 0.74), isles[i][3])
		var ground := at.y - half * 0.05
		match i:
			0: # the Observatory
				draw_rect(Rect2(at.x - half * 0.14, ground - half * 0.95, half * 0.28, half), ink)
				Ink.circle(self, Vector2(at.x, ground - half * 0.95), half * 0.2, ink)
				draw_line(Vector2(at.x, ground - half * 1.0), Vector2(at.x + half * 0.4, ground - half * 1.35), ink, half * 0.1, true)
			1: # the Mirror Lake's stones
				for k in 3:
					Ink.colored_polygon(self, PackedVector2Array([Vector2(at.x + half * (-0.4 + k * 0.35), ground - half * (0.3 + k * 0.25)), Vector2(at.x + half * (-0.1 + k * 0.35), ground - half * (0.3 + k * 0.25)), Vector2(at.x + half * (-0.25 + k * 0.35), ground - half * (0.08 + k * 0.25))]), ink)
			2, 3: # arcades of the Sleeping Court and the Foundry's stacks
				for k in 6:
					var x := at.x - half * 0.7 + k * half * 0.28
					draw_rect(Rect2(x, ground - half * (0.32 + 0.1 * (k % 2)), half * 0.08, half * 0.42), ink)
				draw_rect(Rect2(at.x - half * 0.72, ground - half * 0.46, half * 1.5, half * 0.07), ink)
			4: # the Orrery: a dome, and its rings turning over it
				var dome := PackedVector2Array()
				for k in 13:
					var a := PI + PI * k / 12.0
					dome.append(Vector2(at.x + cos(a) * half * 0.4, ground - half * 0.12 + sin(a) * half * 0.42))
				Ink.colored_polygon(self, dome, ink)
				draw_rect(Rect2(at.x - half * 0.44, ground - half * 0.14, half * 0.88, half * 0.18), ink)
				var heart := Vector2(at.x, ground - half * 0.72)
				_glow(heart, half * 0.3, warm, 0.5)
				for k in 3:
					var ring := PackedVector2Array()
					var lean := _t * (0.1 + 0.05 * k) + k * 1.1
					for n in 41:
						var a := TAU * n / 40.0
						var q := Vector2(cos(a), sin(a) * (0.24 + 0.2 * absf(sin(lean)))) * half * (0.42 + 0.17 * k)
						ring.append(heart + q.rotated(sin(lean * 0.7) * 0.5))
					Ink.polyline(self, ring, Color(warm, 0.75 - 0.15 * k), 2.2, true)
			5: # the Orchard's crystal trees
				for k in 7:
					var x := at.x - half * 0.75 + k * half * 0.25
					var tall := half * (0.34 + 0.12 * ((k * 5) % 3))
					draw_line(Vector2(x, ground + 2.0), Vector2(x, ground - tall * 0.6), ink, 3.0, true)
					Ink.colored_polygon(self, PackedVector2Array([Vector2(x - tall * 0.3, ground - tall * 0.55), Vector2(x, ground - tall * 1.2), Vector2(x + tall * 0.3, ground - tall * 0.55), Vector2(x, ground - tall * 0.35)]), Color(_look("accent").darkened(0.35), 0.95))
			6: # the Sky Quay's crane and masts
				draw_line(Vector2(at.x - half * 0.2, ground), Vector2(at.x - half * 0.2, ground - half * 0.95), ink, 5.0, true)
				draw_line(Vector2(at.x - half * 0.55, ground - half * 0.75), Vector2(at.x + half * 0.5, ground - half * 1.0), ink, 4.0, true)
				draw_line(Vector2(at.x + half * 0.5, ground - half * 1.0), Vector2(at.x + half * 0.5, ground - half * 0.55), ink, 1.5, true)
				draw_rect(Rect2(at.x + half * 0.3, ground - half * 0.05, half * 1.0, half * 0.07), ink)
	# The Navy, coming in.
	for k in 4:
		var at := Vector2(w * (0.07 + 0.055 * k) + sin(_t * 0.2 + k) * 3.0 + _t * 0.6, h * (0.24 + 0.05 * ((k * 2) % 3)))
		var s := h * (0.05 - 0.007 * k)
		var env := PackedVector2Array()
		for i in 18:
			var a := TAU * i / 18.0
			env.append(at + Vector2(cos(a) * s * 1.2, sin(a) * s * 0.42))
		Ink.colored_polygon(self, env, Color(0.95, 0.91, 0.8))
		draw_line(at + Vector2(-s, 0), at + Vector2(s, 0), Color(0.16, 0.3, 0.62), s * 0.16)
		Ink.colored_polygon(self, PackedVector2Array([at + Vector2(-s * 0.75, s * 0.5), at + Vector2(s * 0.85, s * 0.5), at + Vector2(s * 0.6, s * 0.8), at + Vector2(-s * 0.6, s * 0.8)]), _look("near"))
		Ink.circle(self, at + Vector2(0, s * 0.65), 1.6, warm)


func _selvaria(w: float, h: float) -> void:
	var near := _look("near")
	var ground := h * 0.8
	# The glade's floor, and the near trees closing in at both sides.
	draw_rect(Rect2(0, ground, w, h - ground), near)
	for side: float in [0.0, 1.0]:
		for k in 4:
			var x := w * (0.02 + k * 0.055) if side == 0.0 else w * (0.98 - k * 0.055)
			var tall := h * (0.55 + 0.08 * ((k * 7) % 3))
			var half := w * (0.035 + 0.008 * k)
			var tree := PackedVector2Array([Vector2(x, ground - tall)])
			for step in 5:
				var f := (step + 1) / 5.0
				tree.append(Vector2(x + half * f, ground - tall * (1.0 - f) - h * 0.02))
				tree.append(Vector2(x + half * f * 0.55, ground - tall * (1.0 - f) - h * 0.02))
			tree.append(Vector2(x + half, ground + 2.0))
			tree.append(Vector2(x - half, ground + 2.0))
			for step in range(4, -1, -1):
				var f := (step + 1) / 5.0
				tree.append(Vector2(x - half * f * 0.55, ground - tall * (1.0 - f) - h * 0.02))
				tree.append(Vector2(x - half * f, ground - tall * (1.0 - f) - h * 0.02))
			Ink.colored_polygon(self, tree, near)
	# The Heart Oak: a trunk as broad as a house, roots spreading, a crown of great rounded masses.
	var oak := Vector2(w * 0.5, ground)
	var crown := Color(0.05, 0.1, 0.07)
	_glow(oak + Vector2(0, -h * 0.03), h * 0.22, _look("accent"), 0.16 + 0.05 * sin(_t * 0.8))
	Ink.colored_polygon(self, PackedVector2Array([oak + Vector2(-w * 0.07, 0), oak + Vector2(-w * 0.03, -h * 0.05), oak + Vector2(-w * 0.025, -h * 0.3),
		oak + Vector2(w * 0.028, -h * 0.3), oak + Vector2(w * 0.035, -h * 0.05), oak + Vector2(w * 0.075, 0)]), crown)
	for blob: Vector3 in [Vector3(0.0, -0.42, 0.13), Vector3(-0.1, -0.36, 0.1), Vector3(0.1, -0.35, 0.1), Vector3(-0.05, -0.5, 0.1), Vector3(0.06, -0.49, 0.09), Vector3(-0.16, -0.3, 0.07), Vector3(0.16, -0.29, 0.07)]:
		Ink.circle(self, oak + Vector2(w * blob.x, h * blob.y), h * blob.z, crown)
	# Light caught in its crown, as the hollow's glow comes up through the leaves.
	for k in 9:
		var at := oak + Vector2(w * (sin(k * 2.3) * 0.12), h * (-0.33 - 0.12 * absf(cos(k * 1.7))))
		Ink.circle(self, at, h * 0.004, Color(_look("accent"), 0.25 + 0.2 * sin(_t * 1.3 + k)))
	# A lodge far off between the trees, its window lit.
	var lodge := Vector2(w * 0.25, h * 0.64)
	draw_rect(Rect2(lodge + Vector2(-w * 0.018, -h * 0.03), Vector2(w * 0.036, h * 0.03)), _look("far"))
	Ink.colored_polygon(self, PackedVector2Array([lodge + Vector2(-w * 0.024, -h * 0.03), lodge + Vector2(0, -h * 0.055), lodge + Vector2(w * 0.024, -h * 0.03)]), _look("far"))
	_glow(lodge + Vector2(w * 0.004, -h * 0.014), h * 0.05, Color(1.0, 0.7, 0.35), 0.35 + 0.08 * sin(_t * 2.6))
	draw_rect(Rect2(lodge + Vector2(0, -h * 0.02), Vector2(w * 0.008, h * 0.011)), Color(1.0, 0.78, 0.45))
	# The White Hart in the glade, head up, listening: a deep chest, slim legs, a long neck and its antlers.
	var hart := Vector2(w * 0.7, ground + h * 0.02)
	var pale := Color(0.86, 0.9, 0.86)
	var s := h * 0.0014
	_glow(hart + Vector2(0, -60 * s), 90 * s, pale, 0.12)
	Ink.colored_polygon(self, PackedVector2Array([hart + Vector2(-44, -58) * s, hart + Vector2(-36, -66) * s, hart + Vector2(-6, -68) * s, hart + Vector2(26, -70) * s,
		hart + Vector2(38, -62) * s, hart + Vector2(36, -46) * s, hart + Vector2(22, -42) * s, hart + Vector2(-20, -44) * s, hart + Vector2(-38, -46) * s]), pale)
	Ink.colored_polygon(self, PackedVector2Array([hart + Vector2(-44, -58) * s, hart + Vector2(-50, -50) * s, hart + Vector2(-44, -54) * s]), pale) # the white flag of its tail
	for leg: Array in [[Vector2(-34, -46), Vector2(-38, -24), Vector2(-34, 0)], [Vector2(-26, -46), Vector2(-24, -24), Vector2(-28, 0)],
			[Vector2(26, -44), Vector2(28, -22), Vector2(26, 0)], [Vector2(32, -44), Vector2(36, -22), Vector2(34, 0)]]:
		Ink.polyline(self, PackedVector2Array([hart + leg[0] * s, hart + leg[1] * s, hart + leg[2] * s]), pale, maxf(1.5, 3.4 * s), true)
	Ink.colored_polygon(self, PackedVector2Array([hart + Vector2(26, -68) * s, hart + Vector2(40, -98) * s, hart + Vector2(48, -100) * s, hart + Vector2(64, -92) * s,
		hart + Vector2(62, -88) * s, hart + Vector2(50, -88) * s, hart + Vector2(38, -60) * s]), pale) # neck and head
	Ink.colored_polygon(self, PackedVector2Array([hart + Vector2(42, -100) * s, hart + Vector2(36, -108) * s, hart + Vector2(46, -102) * s]), pale) # an ear
	for k in 2:
		var root := hart + Vector2(46 + k * 5, -102) * s
		var tip := root + Vector2(-18 + k * 26, -40) * s
		Ink.polyline(self, PackedVector2Array([root, root.lerp(tip, 0.5) + Vector2(-4 + k * 8, 0) * s, tip]), pale, maxf(1.2, 2.4 * s), true)
		draw_line(root.lerp(tip, 0.45), root.lerp(tip, 0.45) + Vector2(-12 + k * 24, -8) * s, pale, maxf(1.0, 2.0 * s), true)
		draw_line(root.lerp(tip, 0.75), root.lerp(tip, 0.75) + Vector2(-8 + k * 16, -10) * s, pale, maxf(1.0, 1.8 * s), true)
	# Fireflies drifting over the grass.
	for k in 22:
		var x := fmod(k * w * 0.137 + sin(_t * 0.3 + k) * w * 0.03, w)
		var y := h * (0.62 + 0.18 * fmod(k * 0.371, 1.0)) + sin(_t * 0.9 + k * 1.7) * h * 0.012
		var lit := 0.5 + 0.5 * sin(_t * (1.5 + (k % 4) * 0.4) + k * 2.2)
		_glow(Vector2(x, y), h * 0.012, _look("accent"), 0.5 * lit)
		Ink.circle(self, Vector2(x, y), h * 0.0025, Color(0.9, 1.0, 0.7, 0.4 + 0.5 * lit))


func _fontanova(w: float, h: float) -> void:
	var sea_top := h * 0.6
	draw_rect(Rect2(0, sea_top, w, h - sea_top), Color(0.03, 0.05, 0.12))
	# The sea: slow swells, fainter towards the horizon, and the moon's path broken into glints.
	for i in 12:
		var y := sea_top + h * 0.012 + pow(i / 11.0, 1.6) * (h - sea_top) * 0.95
		var pts := PackedVector2Array()
		for k in 33:
			var f := k / 32.0
			pts.append(Vector2(w * f, y + sin(f * (10.0 + i * 0.8) + _t * (0.5 + i * 0.05) + i * 1.3) * h * (0.002 + i * 0.0006)))
		Ink.polyline(self, pts, Color(_look("accent").lerp(_look("glow"), 0.3), 0.05 + i * 0.008), 1.0 + i * 0.12, true)
	for i in 46:
		var row := float(i % 23) / 22.0
		var y := sea_top + h * 0.01 + pow(row, 1.4) * (h - sea_top) * 0.95
		var spread := w * (0.01 + 0.07 * row)
		var x := w * 0.62 + sin(i * 12.9898) * spread
		var flick := 0.5 + 0.5 * sin(_t * (1.6 + (i % 5) * 0.3) + i * 2.1)
		var len := w * (0.006 + 0.014 * row) * (0.5 + flick * 0.5)
		draw_line(Vector2(x - len, y), Vector2(x + len, y), Color(_look("glow"), 0.1 + 0.3 * flick * (1.0 - row * 0.5)), 1.5 + row)
	# The archipelago on the horizon.
	var far := _look("far")
	for isle: Array in [[0.0, 0.2, 0.06], [0.16, 0.3, 0.035], [0.84, 1.02, 0.07]]:
		var pts := PackedVector2Array([Vector2(w * isle[0], sea_top)])
		for k in 13:
			var f := k / 12.0
			pts.append(Vector2(w * lerpf(isle[0], isle[1], f), sea_top - h * isle[2] * pow(sin(f * PI), 0.8)))
		pts.append(Vector2(w * isle[1], sea_top))
		Ink.colored_polygon(self, pts, far)
	Ink.circle(self, Vector2(w * 0.08, sea_top - h * 0.055), h * 0.006, Color(0.45, 0.95, 0.9))
	# Fontanova: terraced slopes rising from a beach to the crag of the Acropolis, sheer on both sides,
	# its top level, the temple standing on it.
	var near := _look("near")
	var top := sea_top - h * 0.27
	var crag_l := w * 0.47
	var crag_r := w * 0.64
	var shore := sea_top + h * 0.012
	var island := PackedVector2Array([Vector2(w * 0.2, shore)])
	# Terraces up the left slope, in steps.
	for k in 6:
		var x0 := w * (0.22 + k * 0.04)
		var y0 := sea_top - h * (0.01 + k * 0.03)
		island.append(Vector2(x0, y0))
		island.append(Vector2(x0 + w * 0.032, y0))
		island.append(Vector2(x0 + w * 0.04, y0 - h * 0.03))
	island.append(Vector2(crag_l - w * 0.01, sea_top - h * 0.2))
	# The crag's west cliff, broken.
	island.append(Vector2(crag_l, top + h * 0.02))
	island.append(Vector2(crag_l + w * 0.006, top))
	island.append(Vector2(crag_r - w * 0.006, top))
	island.append(Vector2(crag_r, top + h * 0.03))
	island.append(Vector2(crag_r + w * 0.012, sea_top - h * 0.17))
	island.append(Vector2(crag_r + w * 0.05, sea_top - h * 0.15))
	island.append(Vector2(w * 0.78, sea_top - h * 0.1))
	island.append(Vector2(w * 0.86, sea_top - h * 0.03))
	island.append(Vector2(w * 0.92, shore))
	Ink.colored_polygon(self, island, near)
	# Where the island's skyline is at any x, from its own outline: everything below stands on it.
	var skyline := island.duplicate()
	var ground_at := func(x: float) -> float:
		for i in skyline.size() - 1:
			var a: Vector2 = skyline[i]
			var b: Vector2 = skyline[i + 1]
			if x >= a.x and x <= b.x:
				if b.x - a.x < 1.0:
					return minf(a.y, b.y) # a sheer face: its top
				return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
		return shore
	# Its reflection, broken by the swell, and the surf along the beach.
	for k in 10:
		var y := shore + h * (0.004 + k * 0.007)
		var fade := 1.0 - k / 10.0
		var x0 := w * (0.24 + k * 0.012) + sin(_t * 0.9 + k) * w * 0.004
		var x1 := w * (0.88 - k * 0.012) + sin(_t * 1.1 + k * 2.0) * w * 0.004
		draw_line(Vector2(x0, y), Vector2(x1, y), Color(near, 0.55 * fade), h * 0.006)
	for k in 9:
		var x := w * (0.22 + k * 0.078)
		var flick := 0.5 + 0.5 * sin(_t * 1.4 + k * 2.3)
		draw_line(Vector2(x, shore - 1.0), Vector2(x + w * 0.04, shore - 1.0), Color(_look("glow"), 0.12 + 0.18 * flick), 1.5)
	# Strata on the crag's face.
	for k in 5:
		var y := top + h * (0.035 + k * 0.03)
		draw_line(Vector2(crag_l + w * 0.002, y), Vector2(crag_l + w * 0.008, y + h * 0.004), near.lightened(0.12), 1.0)
		draw_line(Vector2(crag_r - w * 0.002, y), Vector2(crag_r + w * 0.004, y + h * 0.006), near.lightened(0.12), 1.0)
	# The temple, standing on the crag: a stepped floor, its columns on it, the roof fallen at one end.
	var temple_l := w * 0.5
	var temple_r := w * 0.61
	var stand: float = ground_at.call((temple_l + temple_r) * 0.5)
	draw_rect(Rect2(temple_l - w * 0.006, stand - h * 0.008, temple_r - temple_l + w * 0.012, h * 0.008 + 2.0), near)
	draw_rect(Rect2(temple_l - w * 0.002, stand - h * 0.014, temple_r - temple_l + w * 0.004, h * 0.006 + 2.0), near)
	var col_h := h * 0.07
	var floor_y := stand - h * 0.014
	for k in 7:
		var x := lerpf(temple_l + w * 0.004, temple_r - w * 0.004, k / 6.0)
		var tall := col_h if k != 5 else col_h * 0.45 # one broken
		draw_rect(Rect2(x - w * 0.0045, floor_y - tall, w * 0.009, tall + 1.0), near)
	draw_rect(Rect2(temple_l - w * 0.002, floor_y - col_h - h * 0.012, (temple_r - temple_l) * 0.72, h * 0.012), near)
	Ink.colored_polygon(self, PackedVector2Array([Vector2(temple_l - w * 0.004, floor_y - col_h - h * 0.012), Vector2(temple_l + (temple_r - temple_l) * 0.36, floor_y - col_h - h * 0.04), Vector2(temple_l + (temple_r - temple_l) * 0.72, floor_y - col_h - h * 0.012)]), near)
	var pulse := 0.6 + 0.4 * sin(_t * 1.3)
	_glow(Vector2((temple_l + temple_r) * 0.5, floor_y - col_h * 0.45), h * 0.05, _look("accent"), 0.45 * pulse)
	# Cypresses like dark flames by the crag, olives round and grey on the terraces.
	# Each stands on the ground under it, its foot a little sunk into the slope, so none hangs in the air.
	for c: Array in [[0.43, 0.07], [0.443, 0.05], [0.67, 0.06]]:
		var x := w * float(c[0])
		var base: float = maxf(ground_at.call(x - w * 0.006), ground_at.call(x + w * 0.006)) + h * 0.004
		var tall := h * float(c[1])
		Ink.colored_polygon(self, PackedVector2Array([Vector2(x - w * 0.006, base), Vector2(x, base - tall), Vector2(x + w * 0.006, base)]), near.lightened(0.04))
	for k in 6:
		var x := w * (0.235 + k * 0.04)
		for j in 2:
			var ox := x + w * (0.004 + j * 0.014)
			var foot: float = ground_at.call(ox) + 1.0
			draw_line(Vector2(ox, foot - h * 0.012), Vector2(ox, foot), near, 2.0)
			Ink.circle(self, Vector2(ox, foot - h * 0.02), h * 0.011, near.lightened(0.09))


func _vael(w: float, h: float) -> void:
	var sea_top := h * 0.56
	draw_rect(Rect2(0, sea_top, w, h - sea_top), Color(0.05, 0.11, 0.13))
	# The moon's path on the water.
	for i in 14:
		var y := sea_top + (h - sea_top) * (i + 0.5) / 14.0
		var spread := w * (0.02 + 0.012 * i)
		var flick := 0.5 + 0.5 * sin(_t * 2.0 + i * 1.9)
		draw_line(Vector2(w * 0.24 - spread, y), Vector2(w * 0.24 + spread * (0.4 + 0.3 * flick), y), Color(_look("glow"), 0.1 + 0.12 * flick), 2.0)
	for i in 10:
		var y := sea_top + h * 0.02 + i * h * 0.04
		var pts := PackedVector2Array()
		for k in 25:
			var f := k / 24.0
			pts.append(Vector2(w * f, y + sin(f * 18.0 + _t * 1.1 + i * 0.7) * h * 0.004))
		Ink.polyline(self, pts, Color(_look("accent"), 0.07), 1.5, true)
	# The town on its rise to the left, a few windows lit, the chapel's roof among them.
	var town := _look("near").darkened(0.25)
	var g := sea_top - h * 0.04
	Ink.colored_polygon(self, PackedVector2Array([Vector2(0, h), Vector2(0, g - h * 0.06), Vector2(w * 0.12, g - h * 0.07), Vector2(w * 0.3, g - h * 0.02), Vector2(w * 0.36, g + h * 0.05), Vector2(w * 0.36, h)]), town)
	for i in 6:
		var x := w * (0.02 + i * 0.05)
		var top := g - h * (0.08 + 0.02 * (i % 3)) + i * h * 0.008
		var hw := w * 0.02
		Ink.colored_polygon(self, PackedVector2Array([Vector2(x - hw, top + h * 0.06), Vector2(x - hw, top), Vector2(x, top - h * 0.03), Vector2(x + hw, top), Vector2(x + hw, top + h * 0.06)]), town.lightened(0.05))
		var lit := 0.5 + 0.5 * sin(_t * 1.7 + i * 2.3)
		if i % 2 == 0:
			draw_rect(Rect2(x - hw * 0.4, top + h * 0.015, hw * 0.35, h * 0.018), Color(_look("glow"), 0.5 + 0.4 * lit))
	# The harbour wall, and the breakwater running out to the lighthouse.
	var wall := Color(0.2, 0.22, 0.24)
	draw_rect(Rect2(0, g + h * 0.04, w * 0.6, h * 0.025), wall)
	Ink.colored_polygon(self, PackedVector2Array([Vector2(w * 0.56, g + h * 0.04), Vector2(w * 0.86, sea_top + h * 0.08), Vector2(w * 0.86, sea_top + h * 0.1), Vector2(w * 0.56, g + h * 0.065)]), wall)
	var lx := w * 0.84
	var ly := sea_top + h * 0.08
	Ink.colored_polygon(self, PackedVector2Array([Vector2(lx - w * 0.018, ly), Vector2(lx - w * 0.012, ly - h * 0.24), Vector2(lx + w * 0.012, ly - h * 0.24), Vector2(lx + w * 0.018, ly)]), Color(0.62, 0.6, 0.56))
	for k in 2:
		draw_rect(Rect2(lx - w * 0.016, ly - h * (0.08 + k * 0.08), w * 0.032, h * 0.02), Color(0.5, 0.16, 0.13))
	draw_rect(Rect2(lx - w * 0.014, ly - h * 0.29, w * 0.028, h * 0.05), Color(0.12, 0.15, 0.17))
	Ink.colored_polygon(self, PackedVector2Array([Vector2(lx - w * 0.02, ly - h * 0.29), Vector2(lx, ly - h * 0.33), Vector2(lx + w * 0.02, ly - h * 0.29)]), Color(0.3, 0.45, 0.4))
	# A wreck on the flats, and the drowned bell tower leaning.
	var flats := Color(0.07, 0.1, 0.11)
	var wx := w * 0.46
	var wy := sea_top + h * 0.2
	Ink.colored_polygon(self, PackedVector2Array([Vector2(wx - w * 0.09, wy), Vector2(wx - w * 0.06, wy - h * 0.06), Vector2(wx + w * 0.07, wy - h * 0.08), Vector2(wx + w * 0.1, wy)]), flats)
	draw_line(Vector2(wx, wy - h * 0.07), Vector2(wx + w * 0.05, wy - h * 0.2), flats, 3.0)
	for k in 5:
		var rx := wx - w * 0.05 + k * w * 0.025
		draw_line(Vector2(rx, wy - h * 0.06), Vector2(rx + w * 0.004, wy - h * 0.1), flats, 2.0)
	var bx := w * 0.68
	var by := sea_top + h * 0.26
	Ink.colored_polygon(self, PackedVector2Array([Vector2(bx - w * 0.02, by), Vector2(bx - w * 0.008, by - h * 0.2), Vector2(bx + w * 0.026, by - h * 0.19), Vector2(bx + w * 0.022, by)]), flats)
	Ink.circle(self, Vector2(bx + w * 0.009, by - h * 0.15), h * 0.012, Color(0.32, 0.5, 0.42))
	# The tide's mist, curling over the flats.
	for i in 5:
		var x := fmod(i * w / 4.0 + _t * (8.0 + i * 2.0), w * 1.2) - w * 0.1
		_glow(Vector2(x, sea_top + h * (0.18 + 0.04 * (i % 3))), h * 0.1, _look("accent"), 0.1)


## The Lantern Road: the drowned Sound under the stars, the causeway running out across it in a line
## of cold lanterns, the barge's light on it, and far off on its isle the dark lighthouse.
func _lantern_road(w: float, h: float) -> void:
	var sea_top := h * 0.6
	draw_rect(Rect2(0, sea_top, w, h - sea_top), Color(0.04, 0.09, 0.11))
	for i in 10:
		var y := sea_top + h * 0.02 + i * h * 0.04
		var pts := PackedVector2Array()
		for k in 25:
			var f := k / 24.0
			pts.append(Vector2(w * f, y + sin(f * 16.0 + _t * 0.9 + i * 0.7) * h * 0.004))
		Ink.polyline(self, pts, Color(_look("accent"), 0.07), 1.5, true)
	# The isle and its dark lighthouse on the horizon.
	var lx := w * 0.72
	Ink.colored_polygon(self, PackedVector2Array([Vector2(lx - w * 0.08, sea_top), Vector2(lx - w * 0.03, sea_top - h * 0.03), Vector2(lx + w * 0.04, sea_top - h * 0.025), Vector2(lx + w * 0.09, sea_top)]), _look("far").darkened(0.3))
	Ink.colored_polygon(self, PackedVector2Array([Vector2(lx - w * 0.01, sea_top - h * 0.025), Vector2(lx - w * 0.006, sea_top - h * 0.16), Vector2(lx + w * 0.006, sea_top - h * 0.16), Vector2(lx + w * 0.01, sea_top - h * 0.025)]), Color(0.36, 0.38, 0.38))
	draw_rect(Rect2(lx - w * 0.007, sea_top - h * 0.19, w * 0.014, h * 0.03), Color(0.1, 0.12, 0.14))
	# The causeway, from the near left out to the isle, its lanterns in a line (the nearest lit).
	var road := PackedVector2Array()
	var lamps: Array[Vector2] = []
	for k in 21:
		var f := k / 20.0
		var x := lerpf(w * 0.05, lx - w * 0.04, f) + sin(f * 5.0) * w * 0.06 * (1.0 - f)
		var y := lerpf(h * 0.98, sea_top + h * 0.01, pow(f, 0.6))
		road.append(Vector2(x, y))
		if k % 3 == 1:
			lamps.append(Vector2(x, y))
	Ink.polyline(self, road, Color(0.42, 0.4, 0.37), maxf(2.0, h * 0.02), true)
	for i in lamps.size():
		var p := lamps[i]
		var near := 1.0 - float(i) / lamps.size()
		draw_line(p, p - Vector2(0, h * 0.05 * near + 2.0), Color(0.15, 0.15, 0.16), 2.0)
		if i < 2:
			_glow(p - Vector2(0, h * 0.05 * near + 2.0), h * 0.05 * near + 4.0, _look("glow"), 0.5)
	# The barge's great light, on the water near the start of the road.
	var b := road[3] + Vector2(w * 0.05, 0)
	_glow(b, h * 0.18, _look("glow"), 0.3)
	Ink.colored_polygon(self, PackedVector2Array([b + Vector2(-w * 0.05, 0), b + Vector2(w * 0.05, 0), b + Vector2(w * 0.04, h * 0.02), b + Vector2(-w * 0.04, h * 0.02)]), Color(0.12, 0.09, 0.07))
	Ink.circle(self, b - Vector2(0, h * 0.06), h * 0.012, _look("glow"))
