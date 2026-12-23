class_name FlightLog
extends Node
## The last minutes of a match in a small file, a line every few seconds, for CrashReport: if the game closes by itself,
## the next start still knows what was going on. The file begins again with each run of the game.

const FILE := "user://flight.txt"
const BEFORE := "user://flight_before.txt"
const EVERY := 5.0
const KEEP := 40 # lines

static var _lines: PackedStringArray = []
static var _open := false
var main: Node
var _t := 0.0


func _init(m: Node) -> void:
	main = m
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _open: # what the run before left is put aside, not lost
		_open = true
		if FileAccess.file_exists(FILE):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(FILE), ProjectSettings.globalize_path(BEFORE))


static func before() -> String:
	return FileAccess.get_file_as_string(BEFORE) if FileAccess.file_exists(BEFORE) else "(no log)"


## Something worth knowing happened. Written at once.
static func note(what: String) -> void:
	_lines.append("%d %s" % [Time.get_ticks_msec() / 1000, what])
	if _lines.size() > KEEP:
		_lines = _lines.slice(_lines.size() - KEEP)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_lines))
		f.close()


func _process(delta: float) -> void:
	_t += delta
	if _t < EVERY:
		return
	_t = 0.0
	var w: World = main.world if main.world and is_instance_valid(main.world) else null
	if w == null or w.mode == Game.Mode.MENU or w.player == null or not w.is_inside_tree():
		return
	var p := w.player
	var line := "%s %d:%02d · %s l%d · foes %d friends %d · %d fps q%d · mem %d tex %d buf %d · nodes %d objects %d" % [w.map_id, int(w.director.elapsed) / 60, int(w.director.elapsed) % 60,
		Game.player_class, p.level, w.count_living(), w.allies.size(), Engine.get_frames_per_second(), Game.quality, OS.get_static_memory_usage() / 1048576,
		int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576, int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)) / 1048576,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT))]
	line += " · %s · shared %d" % [_phone_memory(), SharedLook.writes]
	if p.rig:
		line += " · %s/%s/%s %s" % [p.rig.frame, p.rig.core, p.rig.style, ",".join(p.rig.cards)]
	note(line)


## What the whole app holds, as Linux counts it: memory in use, and how many pieces it is mapped in (Android allows an
## app some 65,000, and past that no memory is given at all: LL-108).
static func _phone_memory() -> String:
	var out := ""
	var status := FileAccess.open("/proc/self/status", FileAccess.READ)
	if status:
		for line in status.get_buffer(4096).get_string_from_ascii().split("\n"):
			if line.begins_with("VmRSS:"):
				out = "rss %d" % (int(line) / 1024)
	var maps := FileAccess.open("/proc/self/maps", FileAccess.READ)
	if maps:
		var n := 0
		while true:
			var some := maps.get_buffer(65536)
			if some.is_empty():
				break
			n += some.count(10)
		out += " maps %d" % n
	return out
