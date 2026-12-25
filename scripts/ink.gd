class_name Ink
extends RefCounted
## Circles, arcs, lines, shapes and boxes for whatever is drawn again and again (the HUD, the minimap), called as the
## engine's own draw_* are, with the thing drawn on first. The engine gives each of those a graphics buffer of its own
## and throws it away when the item is next drawn: the HUD made 90 to 300 a frame, 5,000 to 18,000 a second (LL-108).
## What is used here (textures, and shapes of up to four corners) goes in one shared buffer.

const SIZES := [16, 32, 64, 128, 256]
const SHARP := 2.2 # texels for each unit of the 1280-wide canvas: a phone's screen is about twice that
const KEPT := 96 # textures kept

static var _discs: Texture2D # (_disc_sheet)
static var _rings := {} # Vector2i(size, thickness in 48ths of the radius) -> Texture2D
static var _edges := {} # width in halves -> Texture2D, soft at both sides
static var _p := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _t := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
static var _c := PackedColorArray([Color.WHITE])
static var _tri := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _tri_c := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])
static var _none := PackedVector2Array()


static func circle(ci: CanvasItem, at: Vector2, r: float, col: Color, filled := true, width := -1.0, _soft := false) -> void:
	if r <= 0.0 or col.a <= 0.0:
		return
	if not filled:
		arc(ci, at, r, 0.0, TAU, 32, col, width)
		return
	var out := r + 0.4
	ci.draw_texture_rect_region(_disc_sheet(), Rect2(at.x - out, at.y - out, out * 2.0, out * 2.0), _disc_on(out), col)


static func arc(ci: CanvasItem, at: Vector2, r: float, from: float, to: float, points: int, col: Color, width := 1.0, _soft := false) -> void:
	if r <= 0.0 or col.a <= 0.0 or absf(to - from) < 0.001:
		return
	width = maxf(width, 1.0)
	if absf(to - from) >= TAU - 0.001:
		var out := r + width * 0.5 + 0.4
		ci.draw_texture_rect(_ring(out, width), Rect2(at.x - out, at.y - out, out * 2.0, out * 2.0), false, col)
		return
	var n := clampi(ceili(absf(to - from) / TAU * clampf(r * 0.9 + 8.0, 12.0, 56.0)), 2, maxi(points, 2) * 2)
	var half := width * 0.5 + 0.5
	var edge := _edge(width)
	_c[0] = col
	var step := (to - from) / n
	var way := Vector2(cos(from), sin(from))
	for i in n:
		var next := Vector2(cos(from + step * (i + 1)), sin(from + step * (i + 1)))
		_p[0] = at + way * (r - half)
		_p[1] = at + way * (r + half)
		_p[2] = at + next * (r + half)
		_p[3] = at + next * (r - half)
		ci.draw_primitive(_p, _c, _t, edge)
		way = next


static func polyline(ci: CanvasItem, pts: PackedVector2Array, col: Color, width := 1.0, _soft := false) -> void:
	var n := pts.size()
	if n < 2 or col.a <= 0.0:
		return
	width = maxf(width, 1.0)
	var half := width * 0.5 + 0.5
	var edge := _edge(width)
	_c[0] = col
	var closed := n > 2 and pts[0].is_equal_approx(pts[n - 1])
	var before := (pts[n - 1] - pts[n - 2]).normalized() if closed else (pts[1] - pts[0]).normalized()
	var side := Vector2.ZERO
	for i in n:
		var after := before
		if i < n - 1:
			after = (pts[i + 1] - pts[i]).normalized()
		elif closed:
			after = (pts[1] - pts[0]).normalized()
		if after == Vector2.ZERO:
			after = before
		var mean := (before + after).normalized()
		if mean == Vector2.ZERO:
			mean = after
		var out := mean.orthogonal() * half / maxf(0.4, mean.dot(after)) # (a sharp corner is cut short)
		if i > 0:
			_p[0] = pts[i - 1] - side
			_p[1] = pts[i - 1] + side
			_p[2] = pts[i] + out
			_p[3] = pts[i] - out
			ci.draw_primitive(_p, _c, _t, edge)
		side = out
		before = after


static func dashed_line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, width := 1.0, dash := 2.0) -> void:
	var long := a.distance_to(b)
	var way := (b - a) / maxf(long, 0.001)
	var d := 0.0
	while d < long:
		ci.draw_line(a + way * d, a + way * minf(d + dash, long), col, width)
		d += dash * 2.0


static func colored_polygon(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	_c[0] = col
	_fan(ci, pts, PackedColorArray())


static func polygon(ci: CanvasItem, pts: PackedVector2Array, cols: PackedColorArray) -> void:
	if cols.size() == pts.size():
		_fan(ci, pts, cols)
	else:
		colored_polygon(ci, pts, cols[0])


static func _fan(ci: CanvasItem, pts: PackedVector2Array, cols: PackedColorArray) -> void:
	var n := pts.size()
	if n < 3:
		return
	var many := not cols.is_empty()
	if n <= 4 and _convex(pts):
		ci.draw_primitive(pts, cols if many else _c, _none)
		return
	var order := PackedInt32Array()
	if not _convex(pts):
		order = Geometry2D.triangulate_polygon(pts)
	if order.is_empty():
		for i in n - 2:
			order.append_array([0, i + 1, i + 2])
	for k in range(0, order.size() - 2, 3):
		for j in 3:
			_tri[j] = pts[order[k + j]]
			_tri_c[j] = cols[order[k + j]] if many else _c[0]
		ci.draw_primitive(_tri, _tri_c, _none)


static func _convex(pts: PackedVector2Array) -> bool:
	var n := pts.size()
	var turn := 0.0
	for i in n:
		var c := (pts[(i + 1) % n] - pts[i]).cross(pts[(i + 2) % n] - pts[(i + 1) % n])
		if absf(c) < 0.0001:
			continue
		if turn * c < 0.0:
			return false
		turn = c
	return true


static func rect(ci: CanvasItem, box_: Rect2, col: Color, filled := true, width := 1.0) -> void:
	if filled:
		ci.draw_rect(box_, col)
		return
	var o := box_.abs().grow(width * 0.5)
	ci.draw_rect(Rect2(o.position, Vector2(o.size.x, width)), col)
	ci.draw_rect(Rect2(o.position.x, o.end.y - width, o.size.x, width), col)
	ci.draw_rect(Rect2(o.position.x, o.position.y + width, width, o.size.y - width * 2.0), col)
	ci.draw_rect(Rect2(o.end.x - width, o.position.y + width, width, o.size.y - width * 2.0), col)


## A StyleBoxFlat with one radius and one border width all round, as UiTheme.flat makes them.
static func style_box(ci: CanvasItem, style: StyleBox, box_: Rect2) -> void:
	var s := style as StyleBoxFlat
	if s == null:
		ci.draw_style_box(style, box_)
		return
	var r := minf(float(s.corner_radius_top_left), minf(box_.size.x, box_.size.y) * 0.5)
	var w := float(s.border_width_left)
	if s.draw_center and s.bg_color.a > 0.0:
		_round(ci, box_.grow(-w * 0.5), maxf(0.0, r - w * 0.5), s.bg_color)
	if w <= 0.0 or s.border_color.a <= 0.0:
		return
	var col := s.border_color
	if r < 0.5:
		rect(ci, box_.grow(-w * 0.5), col, false, w)
		return
	var p := box_.position
	var e := box_.end
	ci.draw_rect(Rect2(p.x + r, p.y, box_.size.x - r * 2.0, w), col)
	ci.draw_rect(Rect2(p.x + r, e.y - w, box_.size.x - r * 2.0, w), col)
	ci.draw_rect(Rect2(p.x, p.y + r, w, box_.size.y - r * 2.0), col)
	ci.draw_rect(Rect2(e.x - w, p.y + r, w, box_.size.y - r * 2.0), col)
	var ring := _ring(r, w)
	_corners(ci, ring, Rect2(Vector2.ZERO, ring.get_size()), box_, r, col)


static func _round(ci: CanvasItem, b: Rect2, r: float, col: Color) -> void:
	if r < 0.5:
		ci.draw_rect(b, col)
		return
	# (Its middle out of the discs' sheet as well: from one texture a whole panel of boxes goes to the graphics chip at once.)
	var sheet := _disc_sheet()
	ci.draw_texture_rect_region(sheet, Rect2(b.position.x + r, b.position.y, b.size.x - r * 2.0, b.size.y), WHITE, col)
	ci.draw_texture_rect_region(sheet, Rect2(b.position.x, b.position.y + r, r, b.size.y - r * 2.0), WHITE, col)
	ci.draw_texture_rect_region(sheet, Rect2(b.end.x - r, b.position.y + r, r, b.size.y - r * 2.0), WHITE, col)
	_corners(ci, sheet, _disc_on(r), b, r, col)


## The four quarters of a round texture in the four corners of a box.
static func _corners(ci: CanvasItem, tex: Texture2D, on: Rect2, b: Rect2, r: float, col: Color) -> void:
	var h := on.size * 0.5
	var at := on.position
	var q := Vector2(r, r)
	ci.draw_texture_rect_region(tex, Rect2(b.position, q), Rect2(at, h), col)
	ci.draw_texture_rect_region(tex, Rect2(Vector2(b.end.x - r, b.position.y), q), Rect2(at + Vector2(h.x, 0), h), col)
	ci.draw_texture_rect_region(tex, Rect2(Vector2(b.position.x, b.end.y - r), q), Rect2(at + Vector2(0, h.y), h), col)
	ci.draw_texture_rect_region(tex, Rect2(b.end - q, q), Rect2(at + h, h), col)


static func _size_for(r: float) -> int:
	for s: int in SIZES:
		if s >= r * 2.0 * SHARP:
			return s
	return SIZES[-1]


## The discs of every size side by side on one texture, so that boxes and discs of any size are drawn in one go.
const DISC_AT := {256: Vector2(0, 0), 128: Vector2(256, 0), 64: Vector2(384, 0), 32: Vector2(448, 0), 16: Vector2(480, 0)}
const WHITE := Rect2(124, 124, 8, 8) # the middle of the biggest

static func _disc_sheet() -> Texture2D:
	if _discs == null:
		var sheet := Image.create(512, 256, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(1, 1, 1, 0))
		for s: int in SIZES:
			var one := _round_texture(s, PackedFloat32Array([0.0, 1.0 - 3.0 / s, 1.0]), PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])).get_image()
			one.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(one, Rect2i(0, 0, s, s), Vector2i(DISC_AT[s]))
		_discs = ImageTexture.create_from_image(sheet)
	return _discs


static func _disc_on(r: float) -> Rect2:
	var s := _size_for(r)
	return Rect2(DISC_AT[s], Vector2(s, s))


## A ring that fills a square to its edges: `r` is its outer radius.
static func _ring(r: float, width: float) -> Texture2D:
	var s := _size_for(r)
	var thick := clampi(roundi((width + 0.4) / r * 48.0), 1, 48)
	var key := Vector2i(s, thick)
	if not _rings.has(key):
		if _rings.size() >= KEPT:
			_rings.clear()
		var soft := 2.0 / s
		var inner := maxf(0.0, 1.0 - thick / 48.0 - soft)
		var clear := Color(1, 1, 1, 0)
		_rings[key] = _round_texture(s, PackedFloat32Array([inner - 0.0001, inner + soft, maxf(inner + soft + 0.0001, 1.0 - soft * 1.5), 1.0]), PackedColorArray([clear if inner > 0.0 else Color.WHITE, Color.WHITE, Color.WHITE, clear]))
	return _rings[key]


static func _round_texture(s: int, offsets: PackedFloat32Array, cols: PackedColorArray) -> Texture2D:
	var g := Gradient.new()
	g.offsets = offsets
	g.colors = cols
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = s
	t.height = s
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return ImageTexture.create_from_image(t.get_image())


## A line's cross-section: whole in the middle, gone at both sides over about a pixel.
static func _edge(width: float) -> Texture2D:
	var key := clampi(roundi(width * 2.0), 2, 120)
	if not _edges.has(key):
		var w := key * 0.5
		var n := clampi(ceili((w + 1.0) * 4.0), 8, 128)
		var img := Image.create(n, 1, false, Image.FORMAT_RGBA8)
		for i in n:
			var in_ := minf(i + 0.5, n - i - 0.5) / n * (w + 1.0)
			img.set_pixel(i, 0, Color(1, 1, 1, clampf(in_ / 0.9, 0.0, 1.0)))
		_edges[key] = ImageTexture.create_from_image(img)
	return _edges[key]
