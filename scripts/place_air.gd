class_name PlaceAir
extends Control
## What drifts through the air of a place, over its picture (PlacePicture): snow at Gelmar, embers over the Fort,
## fireflies in Selvaria. It keeps a painting from looking like a photograph pinned to the screen, and costs one small
## picture drawn a few dozen times.

## [how many, colour, size, which way it goes (screens a second), how much it wavers, whether it winks]
const AIRS := {
	"village": [26, Color(1.0, 0.72, 0.4, 0.55), 5.0, Vector2(0.012, -0.05), 0.02, true],
	"fort": [34, Color(1.0, 0.6, 0.3, 0.65), 5.0, Vector2(0.03, -0.06), 0.03, true],
	"mists": [30, Color(0.7, 0.6, 1.0, 0.5), 7.0, Vector2(0.01, -0.02), 0.03, true],
	"mesenlla": [24, Color(1.0, 0.8, 0.6, 0.45), 6.0, Vector2(-0.03, 0.02), 0.04, false],
	"bastion": [28, Color(0.55, 0.95, 1.0, 0.5), 6.0, Vector2(0.0, -0.03), 0.03, true],
	"vael": [30, Color(0.6, 0.95, 0.88, 0.35), 8.0, Vector2(0.03, -0.006), 0.02, false],
	"fontanova": [26, Color(1.0, 0.8, 0.88, 0.7), 6.0, Vector2(-0.035, 0.035), 0.05, false],
	"thalys": [30, Color(1.0, 0.86, 0.5, 0.6), 5.0, Vector2(0.012, -0.03), 0.03, true],
	"selvaria": [34, Color(0.85, 1.0, 0.5, 0.75), 6.0, Vector2(0.006, -0.008), 0.05, true],
	"campanara": [32, Color(1.0, 0.66, 0.32, 0.6), 5.0, Vector2(0.03, -0.05), 0.03, true],
	"astravale": [30, Color(1.0, 0.95, 0.75, 0.7), 6.0, Vector2(-0.01, 0.045), 0.02, true],
	"gelmar": [70, Color(0.95, 0.98, 1.0, 0.75), 6.0, Vector2(-0.05, 0.12), 0.03, false],
	"alhora": [40, Color(1.0, 0.82, 0.55, 0.4), 4.0, Vector2(0.14, 0.008), 0.02, false],
	"rodamon": [26, Color(1.0, 0.85, 0.6, 0.5), 5.0, Vector2(0.03, -0.012), 0.03, true],
	"endins": [30, Color(1.0, 0.95, 0.7, 0.55), 5.0, Vector2(0.01, -0.015), 0.04, true],
	"tornada": [34, Color(1.0, 0.6, 0.3, 0.6), 5.0, Vector2(0.03, -0.045), 0.03, true],
	"titella": [30, Color(1.0, 0.85, 0.62, 0.45), 5.0, Vector2(0.004, 0.014), 0.03, true],
}

static var _dot: GradientTexture2D

var place := ""
var _t := randf() * 40.0


func _init(of_place := "") -> void:
	place = of_place
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func dot() -> Texture2D:
	if _dot == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.width = 24
		_dot.height = 24
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
	return _dot


func _process(delta: float) -> void:
	_t += delta
	if AIRS.has(place):
		queue_redraw()


func _draw() -> void:
	if not AIRS.has(place):
		return
	var a: Array = AIRS[place]
	var way: Vector2 = a[3]
	var tex := dot()
	for i in int(a[0]):
		var near := 0.5 + fmod(i * 0.618, 1.0) # the nearer, the larger and the faster
		var x := fposmod(i * 0.754 + way.x * near * _t + sin(_t * 0.7 + i) * float(a[4]), 1.1) - 0.05
		var y := fposmod(i * 0.569 + way.y * near * _t + cos(_t * 0.55 + i * 1.7) * float(a[4]) * 0.6, 1.1) - 0.05
		var col: Color = a[1]
		if a[5]:
			col.a *= 0.35 + 0.65 * absf(sin(_t * (0.6 + fmod(i * 0.37, 0.8)) + i * 2.1))
		var r := float(a[2]) * near * size.y / 720.0
		draw_texture_rect(tex, Rect2(Vector2(x * size.x - r, y * size.y - r), Vector2(r, r) * 2.0), false, col)
