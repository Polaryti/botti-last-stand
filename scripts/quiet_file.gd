class_name QuietFile
extends RefCounted
## Small files written while a match is played, on another thread. To open, write, close and rename a file holds a
## phone for some milliseconds, and it used to happen on the very blow that killed something new, on every chest and
## every five seconds (LL-128). The last text given for a file is the one that stays, and it replaces the file only
## when it is whole.

static var _wanted := {} # path -> what it is to hold
static var _task := -1


static func write(path: String, text: String) -> void:
	_wanted[path] = text
	tick()


## Starts what waits, once the thread is free. Called each frame (Game).
static func tick() -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if not _wanted.is_empty():
		var now := _wanted
		_wanted = {}
		_task = WorkerThreadPool.add_task(_save.bind(now), false, "small files")


## Everything asked for is on the phone when this returns: before leaving, and before reading or writing one directly.
static func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if not _wanted.is_empty():
		_save(_wanted)
		_wanted = {}


static func _save(files: Dictionary) -> void:
	for path: String in files:
		var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
		var whole := f != null and f.store_string(files[path])
		if f:
			f.close()
		if not whole or DirAccess.rename_absolute(path + ".tmp", path) != OK:
			push_error("Could not write %s" % path)
