class_name FlightLog
extends Node
## The last minutes of a match in a small file, a line every few seconds, for CrashReport: if the game closes by itself,
## the next start still knows what was going on. The file begins again with each run of the game.

const FILE := "user://flight.txt"
const BEFORE := "user://flight_before.txt"
const EVERY := 5.0
const KEEP := 40 # lines
const WEIGH_EVERY := 60.0 # seconds between two readings of the memory: on Android each goes through Java, on the game's own time

static var _lines: PackedStringArray = []
static var _open := false
var main: Node
var _t := 0.0
var _weighed := -INF
var _weight := ""


func _init(m: Node) -> void:
	main = m
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _open: # what the run before left is put aside, not lost
		_open = true
		if FileAccess.file_exists(FILE):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(FILE), ProjectSettings.globalize_path(BEFORE))


static func before() -> String:
	return FileAccess.get_file_as_string(BEFORE) if FileAccess.file_exists(BEFORE) else "(no log)"


## Something worth knowing happened. Written on another thread, so the match does not wait for it.
static func note(what: String) -> void:
	_lines.append("%d %s" % [Time.get_ticks_msec() / 1000, what])
	if _lines.size() > KEEP:
		_lines = _lines.slice(_lines.size() - KEEP)
	QuietFile.write(FILE, "\n".join(_lines))


func _process(delta: float) -> void:
	_t += delta
	if _t < EVERY:
		return
	_t = 0.0
	var w: World = main.world if main.world and is_instance_valid(main.world) else null
	if w == null or w.mode == Game.Mode.MENU or w.player == null or not w.is_inside_tree():
		return
	var p := w.player
	var now := Time.get_ticks_msec() / 1000.0
	if now - _weighed >= WEIGH_EVERY:
		_weighed = now
		_weight = _phone_memory()
	var line := "%s %d:%02d · %s l%d · foes %d friends %d · %d fps q%d · %s · tex %d buf %d · nodes %d objects %d" % [w.map_id, int(w.director.elapsed) / 60, int(w.director.elapsed) % 60,
		Game.player_class, p.level, w.count_living(), w.allies.size(), Engine.get_frames_per_second(), Game.quality, _weight,
		int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576, int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)) / 1048576,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT))]
	if p.rig:
		line += " · %s/%s/%s %s" % [p.rig.frame + ("+" + p.rig.evo if p.rig.evo != "" else ""), p.rig.core, p.rig.style, ",".join(p.rig.cards)]
	note(line)


## What the whole app holds: what it has asked the system for (heap), and what is in use (rss), in MB. On Android both
## come through Java, because the engine may not read /proc there; the engine's own count is 0 in a released game.
static func _phone_memory() -> String:
	var status := ""
	var out := ""
	if OS.get_name() == "Android":
		var debug: Variant = JavaClassWrapper.wrap("android.os.Debug")
		if debug:
			out = "heap %d " % (int(debug.getNativeHeapAllocatedSize()) / 1048576)
		var streams: Variant = JavaClassWrapper.wrap("java.io.FileInputStream")
		var stream: Variant = streams.FileInputStream("/proc/self/status") if streams else null
		if stream:
			var bytes: Variant = stream.readAllBytes()
			stream.close()
			if bytes is PackedByteArray:
				status = (bytes as PackedByteArray).get_string_from_ascii()
	else:
		var f := FileAccess.open("/proc/self/status", FileAccess.READ)
		if f:
			status = f.get_buffer(4096).get_string_from_ascii()
	return out + in_use(status)


## The memory in use out of Linux's own words about a process.
static func in_use(status: String) -> String:
	for line in status.split("\n"):
		if line.begins_with("VmRSS:"):
			return "rss %d" % (int(line) / 1024)
	return "rss ?"
