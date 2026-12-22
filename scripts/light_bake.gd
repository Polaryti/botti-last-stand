class_name LightBake
extends Resource
## A map's light, worked out beforehand (tools/bake_light.py) and read by the shaders
## (light_bake.gdshaderinc): the shadows the moon casts and how open each place is to the sky. One file
## a map, assets/light/<map>.res. A map changed after its bake shows shadows where nothing stands, so
## the features suite asks each whether it `fits` its map (DEC-034).

const TOP := 14.0 # metres over the ground that the block of air reaches (BAKED_TOP in the shader)
const LAYERS := 8
const LAND_MARKS := 24 # heights kept each way, to know the land by
const FOLDER := "res://assets/light/"
const SHADOW := 0.82 # how much of the moon a shadow takes: some always comes round from the sky
const DARK := 0.6 # how much of a corner's dark is shown

@export var half := 0
@export var mark := PackedFloat32Array() # what it was made from (mark_of)
@export var ground: Image # moon (red) and sky (green) at the ground
@export var volume_side := 0
@export var volume := PackedByteArray() # the same, for LAYERS squares of volume_side, the lowest first

static var _held: Array = [] # the textures in use: the shaders do not keep them


## The light of this map, for every shader that reads it. A map without a bake has none.
static func use(file: String, terrain: Terrain, tint := Vector3.ONE, dark := DARK) -> void:
	var path := path_of(file)
	var bake: LightBake = load(path) if ResourceLoader.exists(path) else null
	if bake == null or bake.half != terrain.half_extent or bake.ground == null:
		drop()
		return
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
	_held = [ground_texture, air, land_texture]
	RenderingServer.global_shader_parameter_set("baked_ground", ground_texture.get_rid())
	RenderingServer.global_shader_parameter_set("baked_volume", air.get_rid())
	RenderingServer.global_shader_parameter_set("baked_land", land_texture.get_rid())
	RenderingServer.global_shader_parameter_set("baked_half", float(bake.half))
	RenderingServer.global_shader_parameter_set("baked_dark", dark)
	set_moon(SHADOW)


static func drop() -> void:
	RenderingServer.global_shader_parameter_set("baked_half", 0.0)


## How much of the moon a baked shadow takes away. The sun rises elsewhere, so they go as dawn comes.
static func set_moon(amount: float) -> void:
	RenderingServer.global_shader_parameter_set("baked_moon", amount)


## The mode a map is baked in, which is the one it is played in: a fort has its gates and walls up.
static func mode_of(file: String) -> int:
	return Game.Mode.FORT if file.get_file().get_basename() in ["fort", "bastion", "thalys"] else Game.Mode.NIGHT


static func path_of(file: String) -> String:
	return FOLDER + file.get_file().get_basename() + ".res"


## What the bake was made from: the land's height every so often, and how many things stand where one can
## walk that can be bumped into, and where they are, summed up (how thick the trees stand round the edge
## depends on the graphics setting, so they are left out).
static func mark_of(w: World) -> PackedFloat32Array:
	var count := 0.0
	var sum := Vector3.ZERO
	var spread := Vector3.ZERO
	for body: StaticBody3D in [w._body, w._barriers, w._windows]:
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
func fits(w: World) -> bool:
	var now := mark_of(w)
	if half != w.terrain.half_extent or mark.size() != now.size() or mark[0] != now[0]:
		return false
	for i in range(1, now.size()):
		if absf(mark[i] - now[i]) > (0.3 if i < 7 else 0.05):
			return false
	return true
