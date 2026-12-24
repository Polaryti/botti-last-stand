class_name Pickup
extends Node3D
## Something lying on the map, with a soft coloured beacon so it can be found at night.

enum Kind { WEAPON, FOOD, ARROWS, POWER, WOOD, TROPHY }

const ARROW_BUNDLE := 12
const SHOWN_TO := [55.0, 70.0, 90.0] # metres, by Game.quality: how far what lies there is drawn
const WEAPON_LIFE := 60.0
const ITEM_LIFE := 45.0
const FAMILIAR_LIFE := 80.0
const WOOD_LIFE := 150.0
const TROPHY_LIFE := 150.0 # a Thrall's trophy (Selvaria), for the Trophy Hall's gate (SelvaHall)
const TROPHY_SCALE := 0.42
const BLINK_TIME := 10.0
const SHUN_REACH := 3.2 # how far you walk from a weapon you put down before it can be picked up again

static var _beacon_mesh: CylinderMesh
static var _beacon_mats := {}
static var _wood: Mesh

var kind: int = Kind.WEAPON
var item_id := ""
var weapon_id := ""
var bonus_arrows := 0
var net_id := 0
var life := 45.0
var _spin: Node3D
var _beam: MeshInstance3D


static func _beacon_material(col: Color) -> StandardMaterial3D:
	if _beacon_mats.has(col):
		return _beacon_mats[col]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col, 0.15)
	_beacon_mats[col] = m
	return m


## For a weapon with its own ammunition, the throws it brings: a fresh one its full share, one that
## was put down what it had left (kept as throws + 1, so that 0 still means fresh).
func throws() -> int:
	if bonus_arrows <= 0:
		return WeaponDefs.own_ammo(weapon_id)
	return bonus_arrows - 1


func setup(k: int, id: String, bonus := 0) -> void:
	kind = k
	item_id = id
	bonus_arrows = bonus
	life = WEAPON_LIFE if k == Kind.WEAPON else ITEM_LIFE
	if k == Kind.POWER and PowerDefs.ALL[id]["familiar"]:
		life = FAMILIAR_LIFE
	if k == Kind.POWER and PowerDefs.ALL[id].get("relic", false):
		life = PowerDefs.CROWN_TIME # a relic lies where it fell until someone takes it
	if k == Kind.WOOD:
		life = WOOD_LIFE
	if k == Kind.TROPHY:
		life = TROPHY_LIFE
	if k == Kind.WEAPON and WeaponDefs.ALL[id].has("found"):
		life = PowerDefs.CROWN_TIME # a weapon found in one place only (the Trophy Hall's) lies until taken
	_spin = Node3D.new()
	_spin.position.y = 0.8
	add_child(_spin)
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var col := Color(1.0, 0.72, 0.2)
	match k:
		Kind.WEAPON:
			weapon_id = id
			mi.mesh = WeaponDefs.mesh(id)
			match id:
				"dagger": mi.scale = Vector3.ONE * 0.5
				"sword": mi.scale = Vector3.ONE * 0.5
				"crossbow", "resin_repeater": mi.scale = Vector3.ONE * 0.42
				"spear", "boar_spear": mi.scale = Vector3.ONE * 0.5
				_: mi.scale = Vector3.ONE * 0.75
			if id == "dagger" or id == "sword" or id == "mace":
				mi.position.y = -0.3
			if WeaponDefs.chain_mesh(id) != null:
				# A Flail's ball, a Censer Flail's censer: shown on its chain, swung out to the side, so
				# what lies there is the whole weapon and not a bare handle.
				var hang := MeshInstance3D.new()
				hang.name = "Chain"
				hang.mesh = WeaponDefs.chain_mesh(id)
				hang.position.y = 0.36
				hang.rotation.z = 2.0
				hang.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.add_child(hang)
		Kind.FOOD:
			mi.mesh = PowerDefs.mesh(id)
			mi.scale = Vector3.ONE * 1.1
			col = Color(0.5, 1.0, 0.5)
		Kind.ARROWS:
			mi.mesh = PowerDefs.mesh("arrows")
			mi.scale = Vector3.ONE * 1.0
			col = Color(0.92, 0.92, 0.92)
		Kind.POWER:
			mi.mesh = PowerDefs.mesh(id)
			mi.scale = Vector3.ONE * 1.5
			col = PowerDefs.ALL[id]["color"]
		Kind.WOOD:
			mi.mesh = _wood_mesh()
			col = Color(0.9, 0.62, 0.32)
		Kind.TROPHY:
			# The trophy board, the skull looking out, turning slowly like anything else lying there.
			mi.mesh = SelvaGear.trophy_mesh()
			mi.scale = Vector3.ONE * TROPHY_SCALE
			mi.position = -SelvaGear.TROPHY_MIDDLE * TROPHY_SCALE
			col = Color(0.95, 0.75, 0.45)
	_spin.add_child(mi)
	# A few pixels from this far: its beam still shows where it is.
	mi.visibility_range_end = SHOWN_TO[clampi(Game.quality, 0, 2)]
	if _beacon_mesh == null:
		_beacon_mesh = CylinderMesh.new()
		_beacon_mesh.top_radius = 0.05
		_beacon_mesh.bottom_radius = 0.28
		_beacon_mesh.height = 2.8
		_beacon_mesh.radial_segments = 6
		_beacon_mesh.rings = 1
		_beacon_mesh.cap_top = false
		_beacon_mesh.cap_bottom = false
	_beam = MeshInstance3D.new()
	_beam.mesh = _beacon_mesh
	_beam.material_override = _beacon_material(col)
	_beam.position.y = 1.4
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)


static func _wood_mesh() -> Mesh:
	if _wood == null:
		var l := LowPoly.new()
		var c := Color(0.5, 0.33, 0.18)
		for s: Vector3 in [Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0), Vector3(0, 0.25, 0)]:
			l.prism(s + Vector3(0, 0, -0.5), s + Vector3(0, 0, 0.5), 0.14, 0.14, 6, c)
		l.box(Vector3(0, 0.05, 0), Vector3(0.5, 0.06, 0.1), Color(0.18, 0.14, 0.1))
		_wood = l.commit()
	return _wood


func display_name() -> String:
	match kind:
		Kind.WOOD: return "Wood"
		Kind.TROPHY: return "Thrall Trophy"
		Kind.WEAPON: return WeaponDefs.ALL[weapon_id]["name"]
		Kind.FOOD: return PowerDefs.FOODS[item_id]["name"]
		Kind.ARROWS: return "Arrows"
	return PowerDefs.title(item_id)


func effect_description(who: Player) -> String:
	match kind:
		Kind.WEAPON: return WeaponDefs.ALL[weapon_id]["desc"]
		Kind.FOOD: return PowerDefs.food_description(item_id)
		Kind.ARROWS: return "Refills up to %d arrows." % ARROW_BUNDLE
		Kind.POWER: return PowerDefs.effect_description(item_id, who.power_duration(item_id))
		Kind.WOOD: return "Adds %d wood for gate repairs." % Fort.WOOD_PER_PICKUP
		Kind.TROPHY: return "Carry it to the Trophy Hall. When %d hang on its gate, the gate opens. You can carry %d." % [SelvaHall.PEGS, SelvaHall.TROPHY_MAX]
	return ""


func in_delivery() -> bool:
	return has_meta("rat_fetch") or has_meta("imp_fetch")


func _process(delta: float) -> void:
	_spin.rotation.y += delta * 1.6
	life -= delta
	if life <= 0.0:
		var w := get_parent() as World
		if w:
			w.remove_pickup(self)
		return
	# Blinking warns that it is about to vanish, faster at the very end.
	if life < BLINK_TIME:
		var speed := 3.0 if life > 3.0 else 7.0
		_spin.visible = fmod(life * speed, 1.0) > 0.35
	# Hide the beacon up close, so the camera never ends up inside it.
	var w := get_parent() as World
	if w:
		var show := position.distance_squared_to(w.view_at) > 7.0
		if _beam.visible != show:
			_beam.visible = show
