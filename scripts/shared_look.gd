class_name SharedLook
extends RefCounted
## What every shader of the world reads: how the lamps burn, how wet it is, the mist and the edge of moonlight on
## bodies (project.godot, shader_globals). They all live in one block of the graphics chip's memory, 64 KB, and a Pixel
## 9's driver keeps a copy of the whole block each time it is written while a picture that uses it is being drawn. The
## light on the weapon in the hand wrote it every frame: 2 GB in ten minutes, and then the game was gone (LL-108).
## So nothing writes it but this, once a second at most, and only when something has changed enough to be seen. What
## moves every frame goes to its own material (HeldLook), or is worked out in the shader from TIME (the lamps' waver).

const EVERY := 1000 # ms
const SEEN := 0.012 # less of a change than this waits

static var writes := 0 # frames in which the block was written (for tests and FlightLog)
static var _want := {}
static var _shown := {}
static var _next := 0


## A value to show soon.
static func put(what: StringName, value: Variant) -> void:
	if _shown.has(what) and _same(_shown[what], value):
		_want.erase(what)
	else:
		_want[what] = value


## Now: for a map as it is built, and for textures.
static func set_now(what: StringName, value: Variant) -> void:
	_want.erase(what)
	_shown[what] = value
	RenderingServer.global_shader_parameter_set(what, value)


static func tick() -> void:
	if _want.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now < _next:
		return
	_next = now + EVERY
	flush()


static func flush() -> void:
	if _want.is_empty():
		return
	writes += 1
	for what: StringName in _want:
		_shown[what] = _want[what]
		RenderingServer.global_shader_parameter_set(what, _want[what])
	_want.clear()


static func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b):
		return false
	match typeof(a):
		TYPE_FLOAT: return absf(a - b) < SEEN and (b != 0.0 or a == 0.0)
		TYPE_VECTOR3, TYPE_VECTOR4: return (a - b).length() < SEEN
	return a == b
