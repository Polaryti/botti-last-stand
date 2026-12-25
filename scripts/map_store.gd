class_name MapStore
extends Resource
## What this phone has worked out of a map, kept on it from one day to the next (user://maps/): the shape of its land
## and everything planted on it. To plant Selvaria, Campanara or Fontanova takes most of the time they load, and it comes
## out the same every time; so each is worked out once after an update, and read from then on (LL-132). A session
## already kept them from one match to the next (FontaFlora "Kept between worlds"): this is the same, kept for longer.
## Whatever is missing, old or broken is simply worked out again.

const FOLDER := "user://maps/"
const OPENING := "user://maps/opening.txt" # which one is being read: still there at the next start, it was the last thing done
## Only in an exported game. In the editor and the tests the code that draws a map changes under the same version.
static var on := OS.has_feature("template")

@export var heights := PackedFloat32Array() # the land before anything is laid on it (Terrain.bake)
@export var cut := {} # how its surfaces are parted from one another (LandCut)
@export var open_for := "" # what the next was worked out for
@export var cells := PackedByteArray() # which square metres can be walked (Terrain.open_cells)
@export var ground_for := ""
@export var ground: Array = [] # the land's patches, as drawn; null where there is nothing but void (MapBuilder.ground)
@export var tones := PackedColorArray() # and the colour of each of its points (Terrain.tones)
@export var key := "" # what the planting was made for (FontaFlora.memo_key)
@export var planting := {}
@export var dress := {} # part of the planting -> for each of its meshes, which look each surface wears (_looks)

static var _books := {} # those read or made in this session, by name
static var _name := ""
static var _now: MapStore # that of the map being built
static var _new := false # whether something was worked out that it did not hold


## The materials that kept meshes wear. They belong to the game, which changes them as it goes (the wind), so a file
## says which one and never holds one.
static func _looks() -> Array[Material]:
	return [LowPoly.material(), FontaFlora.herb_material(), MesenllaBuilder.glow_material()]


## A map is about to be built: what is kept of it. Null where nothing is ever kept.
static func open(file: String, quality: int) -> MapStore:
	_now = null
	_new = false
	if not on:
		return null
	var mark := str(ProjectSettings.get_setting("application/config/version")).sha256_text().left(10)
	_name = "%s_%d_%s" % [file.get_file().get_basename(), quality, mark]
	if not _books.has(_name):
		_books[_name] = _read(FOLDER + _name + ".res", mark)
	_now = _books[_name]
	return _now


static func _read(path: String, mark: String) -> MapStore:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for old in DirAccess.get_files_at(FOLDER): # (of a version before this one)
		if old.ends_with(".res") and not old.ends_with(mark + ".res"):
			DirAccess.remove_absolute(FOLDER + old)
	if FileAccess.file_exists(OPENING) and FileAccess.get_file_as_string(OPENING) == _name:
		DirAccess.remove_absolute(path) # (the game closed while it read this one: never again)
		DirAccess.remove_absolute(OPENING)
	if FileAccess.file_exists(path):
		_note(_name)
		var kept := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MapStore
		if kept and kept._put_on():
			return kept
	return MapStore.new()


## Built: what was worked out this time is written, while the loading screen is still up.
static func close() -> void:
	if FileAccess.file_exists(OPENING):
		DirAccess.remove_absolute(OPENING)
	var book := _now
	_now = null
	if book and not book.planting.is_empty():
		# One planted island at a time in mind: each holds 40 to 80 MB, and the others are read again in a moment.
		for other: String in _books.keys():
			var b: MapStore = _books[other]
			if b != book and not b.planting.is_empty() and FileAccess.file_exists(FOLDER + other + ".res"):
				FontaFlora.let_go(b.key)
				_books.erase(other)
	if not on or book == null or not _new or not book._take_off():
		return
	var part := FOLDER + "part.res"
	if ResourceSaver.save(book, part, ResourceSaver.FLAG_COMPRESS) == OK:
		DirAccess.rename_absolute(part, FOLDER + _name + ".res")
	else:
		DirAccess.remove_absolute(part)
	book._put_on()


static func keep_land(shape: PackedFloat32Array) -> void:
	if _now:
		_now.heights = shape
		_new = true


static func keep_cut(parts: Dictionary) -> void:
	if _now:
		_now.cut = parts
		_new = true


static func keep_cells(what_for: String, open_ones: PackedByteArray) -> void:
	if _now:
		_now.open_for = what_for
		_now.cells = open_ones
		_new = true


static func cells_for(what_for: String) -> PackedByteArray:
	return _now.cells if _now and _now.open_for == what_for else PackedByteArray()


static func keep_ground(what_for: String, patches: Array, colours: PackedColorArray) -> void:
	if _now:
		_now.ground_for = what_for
		_now.ground = patches
		_now.tones = colours
		_new = true


static func ground_of(what_for: String) -> Array:
	return _now.ground if _now and _now.ground_for == what_for else []


static func tones_of() -> PackedColorArray:
	return _now.tones


static func keep_planting(made_for: String, made: Dictionary) -> void:
	if _now:
		_now.key = made_for
		_now.planting = made
		_new = true


static func _note(what: String) -> void:
	var f := FileAccess.open(OPENING, FileAccess.WRITE)
	if f:
		f.store_string(what)
		f.close()


static func _meshes_of(list: Array) -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	for x: Variant in list:
		if x is ArrayMesh:
			out.append(x)
		elif x is Array and not (x as Array).is_empty() and (x as Array)[0] is MultiMesh:
			var m := ((x as Array)[0] as MultiMesh).mesh as ArrayMesh
			if m and not out.has(m):
				out.append(m)
	return out


## The meshes without their materials, and which each wore. False if one wears a look that is not known: then nothing
## is written.
func _take_off() -> bool:
	var looks := _looks()
	dress = {}
	var known := true
	for part: Variant in planting:
		if not planting[part] is Array:
			continue
		var worn := []
		for m in _meshes_of(planting[part]):
			var each := PackedInt32Array()
			for s in m.get_surface_count():
				var mat := m.surface_get_material(s)
				each.append(looks.find(mat) if mat else -1)
				known = known and (mat == null or each[-1] >= 0)
			worn.append(each)
		dress[part] = worn
	if known:
		for part: Variant in dress:
			for m in _meshes_of(planting[part]):
				for s in m.get_surface_count():
					m.surface_set_material(s, null)
	return known


func _put_on() -> bool:
	var looks := _looks()
	for part: Variant in dress:
		if not planting.get(part) is Array:
			return false
		var all := _meshes_of(planting[part])
		if all.size() != (dress[part] as Array).size():
			return false
		for i in all.size():
			var each: PackedInt32Array = dress[part][i]
			if each.size() != all[i].get_surface_count():
				return false
			for s in each.size():
				if each[s] >= 0:
					all[i].surface_set_material(s, looks[each[s]])
	return true
