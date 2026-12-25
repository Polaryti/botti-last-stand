class_name CrashReport
extends RefCounted
## Why the game closed, when it closed by itself. Android keeps a note of how each run ended, with where the game was
## when it broke; on the next start this reads those notes and puts them, in words, beside the game's own log of its
## last minutes (FlightLog), so the player can copy it all and send it. Nothing leaves the phone by itself.
## Off Android there is only the log.

const SEEN := "user://crash_seen.cfg"
const SAVED := "user://crash_report.txt"
const MOST := 4 # runs told of
const FRAMES := 40
## ApplicationExitInfo's reasons that mean something went wrong.
const REASONS := {2: "killed by a signal", 3: "low memory", 4: "crash in Java", 5: "native crash", 6: "not responding", 7: "failed to start", 9: "used too much", 12: "dependency died"}
const IN_FRONT := 125 # (RunningAppProcessInfo.IMPORTANCE_FOREGROUND_SERVICE: behind that, Android closes what it likes)


## Looks once, at the start. The new report, or "" if the last runs ended well.
static func look() -> String:
	var seen := ConfigFile.new()
	seen.load(SEEN)
	if seen.get_value("crash", "looking", false):
		return "" # (the last look never came back: on this phone it is not asked again)
	seen.set_value("crash", "looking", true)
	seen.save(SEEN)
	var ended := exits()
	seen.set_value("crash", "looking", false)
	seen.save(SEEN)
	var after := int(seen.get_value("crash", "at", 0))
	var newest := after
	var parts: Array[String] = []
	for e: Dictionary in ended:
		if int(e["at"]) <= after or not went_wrong(e):
			continue
		newest = maxi(newest, int(e["at"]))
		if parts.size() < MOST:
			parts.append(told(e))
	if parts.is_empty():
		return ""
	var text := "Botti's Last Stand %s\n%s · Android %s · %s\n\n%s\n\nLAST MINUTES\n%s" % [ProjectSettings.get_setting("application/config/version"), OS.get_model_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), "\n\n".join(parts), FlightLog.before()]
	var f := FileAccess.open(SAVED, FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()
	seen.set_value("crash", "at", newest)
	seen.save(SEEN)
	return text


static func saved() -> String:
	return FileAccess.get_file_as_string(SAVED) if FileAccess.file_exists(SAVED) else ""


static func went_wrong(e: Dictionary) -> bool:
	var why := int(e["reason"])
	if why == 2 or why == 3: # Android also clears away games that wait behind other apps, and that is no fault
		return int(e["importance"]) <= IN_FRONT
	return REASONS.has(why)


static func told(e: Dictionary) -> String:
	var out := "ENDED %s: %s\n%s\nmemory %d MB, status %d" % [Time.get_datetime_string_from_unix_time(int(e["at"]) / 1000, true), REASONS.get(int(e["reason"]), "reason %d" % int(e["reason"])), str(e["words"]), int(e["memory"]) / 1024, int(e["status"])]
	var trace: PackedByteArray = e["trace"]
	if trace.is_empty():
		return out
	if int(e["reason"]) == 5:
		return out + "\n" + tombstone(trace)
	return out + "\n" + plain(trace)


## How the last runs ended, the newest first, as Android tells it (from Android 11).
static func exits() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return out
	var version: Variant = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if version == null or int(version.SDK_INT) < 30:
		return out
	var activity: Variant = Engine.get_singleton("AndroidRuntime").call("getActivity")
	var manager: Variant = activity.getSystemService("activity") if activity else null
	if manager == null:
		return out
	var list: Variant = manager.getHistoricalProcessExitReasons(activity.getPackageName(), 0, 16)
	if list == null or not list is Object:
		return out
	var all: Variant = list.toArray() # (the engine's own "get" would answer before Java's)
	if not all is Array:
		return out
	for info: Variant in all:
		if info == null:
			continue
		var e := {"reason": int(info.getReason()), "at": int(info.getTimestamp()), "importance": int(info.getImportance()), "status": int(info.getStatus()),
			"memory": maxi(int(info.getRss()), int(info.getPss())), "words": info.getDescription(), "trace": PackedByteArray()}
		if went_wrong(e) and int(version.SDK_INT) >= 33:
			var stream: Variant = info.getTraceInputStream()
			if stream:
				var bytes: Variant = stream.readAllBytes()
				if bytes is PackedByteArray:
					e["trace"] = bytes
				stream.close()
		out.append(e)
	return out


## A trace that is already words (not responding): the part about the game's own thread.
static func plain(b: PackedByteArray) -> String:
	var t := b.get_string_from_utf8()
	var from := t.find("GLThread")
	if from < 0:
		from = t.find("\"main\"")
	return t.substr(maxi(0, from - 2), 2600)


# --- A native crash's record (a "tombstone") is a protocol buffer: numbered fields one after another. ------------

## Reads a tombstone: what the phone's processor complained of, and where the thread that broke was.
static func tombstone(b: PackedByteArray) -> String:
	var out: Array[String] = []
	var broken := 0
	var threads := {}
	for f: Array in fields(b):
		match int(f[0]):
			6: broken = int(f[1])
			10: out.append(_signal(f[1]))
			14: out.append("abort: " + _text(f[1]))
			15:
				for c: Array in fields(f[1]):
					if int(c[0]) == 1: out.append("cause: " + _text(c[1]))
			20: out.append("ran for %d s" % int(f[1]))
			16:
				var id := 0
				var body := PackedByteArray()
				for c: Array in fields(f[1]):
					if int(c[0]) == 1: id = int(c[1])
					elif int(c[0]) == 2: body = c[1]
				threads[id] = body
	out.append("threads: %d" % threads.size())
	if threads.has(broken):
		var n := 0
		for f: Array in fields(threads[broken]):
			if int(f[0]) == 2:
				out.append("thread " + _text(f[1]))
			elif int(f[0]) == 4 and n < FRAMES:
				out.append("#%02d %s" % [n, _frame(f[1])])
				n += 1
	return "\n".join(out)


static func _signal(b: PackedByteArray) -> String:
	var name := ""
	var code := ""
	var at := ""
	for f: Array in fields(b):
		match int(f[0]):
			2: name = _text(f[1])
			4: code = _text(f[1])
			9: at = " at %x" % int(f[1])
	return "signal %s %s%s" % [name, code, at]


static func _frame(b: PackedByteArray) -> String:
	var pc := 0
	var what := ""
	var off := 0
	var file := ""
	for f: Array in fields(b):
		match int(f[0]):
			1: pc = int(f[1])
			4: what = _text(f[1])
			5: off = int(f[1])
			6: file = _text(f[1]).get_file()
	return "%x %s%s" % [pc, file, "" if what == "" else " (%s+%d)" % [what, off]]


static func _text(v: Variant) -> String:
	return (v as PackedByteArray).get_string_from_utf8() if v is PackedByteArray else str(v)


## Every field of a message: [number, value], the value a whole number or a run of bytes. Stops at anything odd.
static func fields(b: PackedByteArray) -> Array[Array]:
	var out: Array[Array] = []
	var at := [0]
	while int(at[0]) < b.size():
		var tag := _varint(b, at)
		var number := tag >> 3
		match tag & 7:
			0: out.append([number, _varint(b, at)])
			1:
				if int(at[0]) + 8 > b.size(): return out
				out.append([number, b.decode_s64(at[0])])
				at[0] += 8
			2:
				var size := _varint(b, at)
				if size < 0 or int(at[0]) + size > b.size(): return out
				out.append([number, b.slice(at[0], int(at[0]) + size)])
				at[0] += size
			5:
				if int(at[0]) + 4 > b.size(): return out
				out.append([number, b.decode_s32(at[0])])
				at[0] += 4
			_: return out
	return out


static func _varint(b: PackedByteArray, at: Array) -> int:
	var v := 0
	var shift := 0
	while int(at[0]) < b.size() and shift < 64:
		var c := b[at[0]]
		at[0] += 1
		v |= (c & 127) << shift
		if c < 128:
			break
		shift += 7
	return v
