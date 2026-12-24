class_name LightBake
extends Resource
## A map's light, worked out beforehand (tools/bake_light.py) and read by the shaders
## (light_bake.gdshaderinc): the shadows the moon casts and how open each place is to the sky. One file
## a map, assets/light/<map>.res. A map changed after its bake shows shadows where nothing stands, so
## the features suite asks each whether it `fits` its map (DEC-034).

const TOP := 14.0 # metres over the ground that the block of air reaches (BAKED_TOP in the shader)
const LAYERS := 8
const FEW := 2 # lamps: a map with fewer keeps them live
const LAND_MARKS := 24 # heights kept each way, to know the land by
const FOLDER := "res://assets/light/"
const SHADOW := 0.82 # how much of the moon a shadow takes: some always comes round from the sky
const DARK := 0.6 # how much of a corner's dark is shown

@export var half := 0
@export var mark := PackedFloat32Array() # what it was made from (mark_of)
@export var ground: Image # moon (red) and sky (green) at the ground
@export var volume_side := 0
@export var volume := PackedByteArray() # the same, for LAYERS squares of volume_side, the lowest first

@export var lamp_ground: Image # what the map's lamps and fires give the ground, coloured
@export var lamp_volume := PackedByteArray() # and the air, in squares as many as `volume`
@export var lamp_mark := PackedFloat32Array() # which lamps those were (lamps_of)

static var lamplit := false # whether the map in use has its lamplight baked
static var current: LightBake
static var _level := 1.0
static var _floor: ImageTexture
static var _held: Array = [] # the textures in use: the shaders do not keep them


## The light of this map, for every shader that reads it. A map without a bake has none.
static func use(file: String, terrain: Terrain, tint := Vector3.ONE, dark := DARK) -> void:
	wear(prepare(file, terrain, tint, dark))
	if current:
		_lay_mist_floor(terrain)


## A map's light made ready to be worn at once: {bake, held, set}, or empty without a bake. Alhora has two.
static func prepare(file: String, terrain: Terrain, tint := Vector3.ONE, dark := DARK) -> Dictionary:
	var path := path_of(file)
	var bake: LightBake = load(path) if ResourceLoader.exists(path) else null
	if bake == null or bake.half != terrain.half_extent or bake.ground == null:
		return {}
	var picture := bake.ground.duplicate() as Image
	picture.generate_mipmaps()
	var ground_texture := ImageTexture.create_from_image(picture)
	var layers: Array[Image] = []
	var size := bake.volume_side * bake.volume_side * 2
	for i in LAYERS:
		layers.append(Image.create_from_data(bake.volume_side, bake.volume_side, false, Image.FORMAT_RG8, bake.volume.slice(i * size, (i + 1) * size)))
	var air := ImageTexture3D.new()
	air.create(Image.FORMAT_RG8, bake.volume_side, bake.volume_side, LAYERS, false, layers)
	var side := terrain.vertices_per_side
	var ground_colours := PackedColorArray()
	ground_colours.resize(side * side)
	for i in mini(side * side, terrain.tones.size()):
		var tone := terrain.tones[i]
		ground_colours[i] = Color(tone.r * tint.x, tone.g * tint.y, tone.b * tint.z, terrain.visual[i])
	var land := Image.create_from_data(side, side, false, Image.FORMAT_RGBAF, ground_colours.to_byte_array())
	land.convert(Image.FORMAT_RGBAH) # (a phone need not be able to blend full floats)
	var land_texture := ImageTexture.create_from_image(land)
	var out := {"bake": bake, "held": [ground_texture, air, land_texture], "set": [["baked_ground", ground_texture.get_rid()], ["baked_volume", air.get_rid()],
		["baked_land", land_texture.get_rid()], ["baked_half", float(bake.half)], ["baked_dark", dark]]}
	if bake.lamp_ground != null:
		var lamp_layers: Array[Image] = []
		size = bake.volume_side * bake.volume_side * 3
		for i in LAYERS:
			lamp_layers.append(Image.create_from_data(bake.volume_side, bake.volume_side, false, Image.FORMAT_RGB8, bake.lamp_volume.slice(i * size, (i + 1) * size)))
		var lamp_air := ImageTexture3D.new()
		lamp_air.create(Image.FORMAT_RGB8, bake.volume_side, bake.volume_side, LAYERS, false, lamp_layers)
		var lamp_ground_texture := ImageTexture.create_from_image(bake.lamp_ground)
		out["held"].append_array([lamp_air, lamp_ground_texture])
		out["set"].append_array([["baked_lamps", lamp_air.get_rid()], ["baked_lamps_ground", lamp_ground_texture.get_rid()]])
	return out


## Puts a prepared light on. The mist's floor, which is the land's, stays.
static func wear(ready: Dictionary) -> void:
	if ready.is_empty():
		drop()
		return
	current = ready["bake"]
	_held = ready["held"]
	for one: Array in ready["set"]:
		SharedLook.set_now(one[0], one[1])
	set_moon(SHADOW)
	lamplit = current.lamp_ground != null
	set_lamps(1.0)


## The height of the land round about each place: where the ground dips under it, mist gathers
## (hollow_mist.gdshaderinc). The land made small and large again, which the engine does at once.
static func _lay_mist_floor(terrain: Terrain) -> void:
	var side := terrain.vertices_per_side
	var smooth := Image.create_from_data(side, side, false, Image.FORMAT_RF, terrain.visual.to_byte_array())
	smooth.resize(maxi(8, side / 10), maxi(8, side / 10), Image.INTERPOLATE_BILINEAR)
	smooth.resize(maxi(8, side / 3), maxi(8, side / 3), Image.INTERPOLATE_CUBIC)
	smooth.convert(Image.FORMAT_RH)
	var texture := ImageTexture.create_from_image(smooth)
	_floor = texture
	SharedLook.set_now("mist_floor", texture.get_rid())


static func drop() -> void:
	lamplit = false
	current = null
	SharedLook.set_now("baked_half", 0.0)
	SharedLook.set_now("lamp_level", 0.0)


## How brightly the baked lamps burn: less as day comes. They waver a little together (LAMP_WAVER, in the shaders).
static func set_lamps(level: float) -> void:
	_level = level
	SharedLook.put("lamp_level", _level if lamplit else 0.0)


## The light a place stands in, for what is lit by hand (the weapon in the hands): [how much of the moon,
## how much of the sky, the lamps' colour]. From the bake itself, square by square, blended along the ground.
static func at(place: Vector3, land: float) -> Array:
	if current == null:
		return [1.0, 1.0, Color.BLACK]
	var side := current.volume_side
	var size := side * side
	var layer := clampi(roundi(sqrt(maxf(place.y - land, 0.0) / TOP) * (LAYERS - 1)), 0, LAYERS - 1)
	var u := clampf((place.x / (2.0 * current.half) + 0.5) * side - 0.5, 0.0, side - 1.001)
	var v := clampf((place.z / (2.0 * current.half) + 0.5) * side - 0.5, 0.0, side - 1.001)
	var i := int(u)
	var j := int(v)
	var moon := 0.0
	var sky := 0.0
	var lamp := Color.BLACK
	for k in 4:
		var share := (u - i if k & 1 else 1.0 - u + i) * (v - j if k & 2 else 1.0 - v + j)
		var cell := layer * size + (j + (k >> 1)) * side + i + (k & 1)
		moon += current.volume[cell * 2] / 255.0 * share
		sky += current.volume[cell * 2 + 1] / 255.0 * share
		if lamplit:
			lamp += Color(current.lamp_volume[cell * 3], current.lamp_volume[cell * 3 + 1], current.lamp_volume[cell * 3 + 2]) * (share / 255.0)
	return [moon, sky, Color(lamp.r * lamp.r, lamp.g * lamp.g, lamp.b * lamp.b) * (4.0 * _level)]


static func has(file: String) -> bool:
	return ResourceLoader.exists(path_of(file))


## The lamps a bake was made with: how many, and where and how strong they are, summed up.
static func lamps_of(w: World, time := -1) -> PackedFloat32Array:
	var sum := Vector3.ZERO
	var strength := 0.0
	var all := w.lamps + (w.times.sets[time]["lamps"] as Array if time >= 0 else [])
	for lamp: Array in all:
		sum += lamp[0]
		strength += float(lamp[2]) * float(lamp[3])
	return PackedFloat32Array([all.size(), sum.x, sum.y, sum.z, strength])


## How much of the moon a baked shadow takes away. The sun rises elsewhere, so they go as dawn comes.
static func set_moon(amount: float) -> void:
	SharedLook.put("baked_moon", amount)


## The mode a map is baked in, which is the one it is played in: a fort has its gates and walls up.
static func mode_of(file: String) -> int:
	return Game.Mode.FORT if file.get_file().get_basename() in ["fort", "bastion", "thalys", "gelmar", "rodamon"] else Game.Mode.NIGHT


static func path_of(file: String) -> String:
	return FOLDER + file.get_file().get_basename() + ".res"


## What the bake was made from: the land's height every so often, and how many things stand where one can
## walk that can be bumped into, and where they are, summed up (how thick the trees stand round the edge
## depends on the graphics setting, so they are left out).
static func mark_of(w: World, time := -1) -> PackedFloat32Array:
	var count := 0.0
	var sum := Vector3.ZERO
	var spread := Vector3.ZERO
	for body: StaticBody3D in [w._body, w._barriers, w._windows] + ([w.times.sets[time]["body"]] if time >= 0 else []):
		for shape in body.get_children():
			if shape is CollisionShape3D:
				var at := (shape as CollisionShape3D).position
				if maxf(absf(at.x), absf(at.z)) > w.play_half * 0.88:
					continue
				count += 1.0
				sum += at
				spread += Vector3(at.x * at.x, at.x * at.z, at.z * at.z) * 0.01
	var out := PackedFloat32Array([count, sum.x, sum.y, sum.z, spread.x, spread.y, spread.z])
	for j in LAND_MARKS:
		for i in LAND_MARKS:
			var reach := w.terrain.half_extent * 0.94
			out.append(w.terrain.ground_height(lerpf(-reach, reach, float(i) / (LAND_MARKS - 1)), lerpf(-reach, reach, float(j) / (LAND_MARKS - 1))))
	return out


## Whether this bake is of the map as it stands. Not to the last digit: processors round differently, so
## a bake made on one machine must still be known on another (LL-082).
func fits(w: World, time := -1) -> bool:
	var now := mark_of(w, time)
	if half != w.terrain.half_extent or mark.size() != now.size() or mark[0] != now[0]:
		return false
	for i in range(1, now.size()):
		if absf(mark[i] - now[i]) > (0.3 if i < 7 else 0.05):
			return false
	var burning := lamps_of(w, time)
	for i in lamp_mark.size():
		if absf(lamp_mark[i] - burning[i]) > 0.3:
			return false
	return true
