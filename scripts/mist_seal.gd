class_name MistSeal
extends Node3D
## A ground-following, one-hit warning. Each phone hurts only its locally owned targets.
## The style says what lands when it closes: mist that slows (the Mists), a quake that stuns, a bolt
## of lightning, a gout of fire, a blast of frost that freezes and then slows (an Ice wyvern), or a boulder
## thrown from whoever cast it (Mesenlla), or a Lantern Jelly's sting (Port Vael), which stuns.
## The drowned court of Port Vael (VaelMind) adds: a Press Gang's weighted net (it holds you where you
## stand), a wave that throws you back and slows you, the Harbourmaster's hook (it drags you to him), a
## burning oil lamp, a Kraken's Arm slamming down, the Lighthouse Keeper's great lamp (it dazzles whoever
## is looking at him as it blazes) and the Sunken Crown's judgement.
## The mutants of Fontanova (FontaMind) add: a bee's sting and a wasp's bite where they dive, a spider's
## web where it lands (it holds you and poisons you), an ostrich's kick (it throws you back) and a
## moth's burning dust (it dazzles you and sets you alight).
const LIMIT := 40 # at once on the field: a god's rain round four of you and its lances need room
const STING_STUN := 0.8 # how long a Lantern Jelly's sting stuns you (ZombieDefs "sting_stun")
## How hard a closing circle hits a stronghold's portal it lands on, for each point it does to a player.
const PORTAL_SHARE := 1.5
enum Style { MIST, QUAKE, STORM, FIRE, BOULDER, FROST, STING, NET, WAVE, HOOK, LAMP, SLAM, FLASH, CROWN, SALT, BRINE_BOLT, KNELL, INK, STINGER, BITE, WEB, KICK, DUST, ELIXIR, BASH, SWEEP, CHANGE, NOVA, SHARD, FEAST, PIPS, OVEN, PEPPER, KRAKEN_SWEEP, DRIVE, HOIST, LASH, SPORE, SPEAR, SPEAR_PATH, BOLAS, HORN, VOLLEY, CHARGE, SNARE, POUNCE, TUSK, NIP, LUNGE, WARDWAVE, STARFALL, HOUR, CUT, MUD, GUST, DUSK, BOMB, SHELL, STEAM } # new ones go at the end
const FROST_FREEZE := 0.6
const FROST_SLOW := 2.0
const LOOKS := {
	Style.SALT: [Color(0.4, 0.85, 0.75), Color(0.9, 1, 0.86)],
	Style.BRINE_BOLT: [Color(0.35, 0.7, 1), Color(0.85, 0.95, 1)],
	Style.KNELL: [Color(0.95, 0.72, 0.25), Color(0.4, 1, 0.78)],
	Style.MIST: [Color(0.2, 0.8, 1.0), Color(0.85, 0.4, 1.0)],
	Style.QUAKE: [Color(0.95, 0.86, 0.32), Color(1.0, 0.6, 0.12)],
	Style.STORM: [Color(0.75, 0.85, 1.0), Color(1.0, 1.0, 0.75)],
	Style.FIRE: [Color(1.0, 0.42, 0.1), Color(0.9, 0.08, 0.04)],
	Style.BOULDER: [Color(0.78, 0.76, 0.72), Color(0.66, 0.36, 0.22)],
	Style.FROST: [Color(0.55, 0.9, 1.0), Color(0.9, 0.98, 1.0)],
	Style.STING: [Color(0.55, 1.0, 0.85), Color(0.8, 0.95, 1.0)],
	Style.NET: [Color(0.85, 0.74, 0.5), Color(0.62, 0.5, 0.32)],
	Style.WAVE: [Color(0.35, 0.8, 0.85), Color(0.75, 0.98, 1.0)],
	Style.KRAKEN_SWEEP: [Color("64d1ae"), Color("c2ffdf")],
	Style.DRIVE: [Color(0.86, 0.66, 0.34), Color(0.62, 0.24, 0.14)], # wicker and the hunt's ochre
	Style.HOIST: [Color(0.9, 0.86, 0.7), Color(0.55, 0.42, 0.24)], # pale cord, green wood
	Style.LASH: [Color(0.62, 0.8, 0.38), Color(0.36, 0.5, 0.2)],
	Style.SPORE: [Color(0.55, 1.0, 0.74), Color(0.85, 1.0, 0.9)], # a Glowcap's spores, glowing
	# The Master of the Horn's: the boar spear's line, the bolas, the horn's blast (SelvaMind).
	Style.SPEAR: [Color(0.95, 0.62, 0.3), Color(0.7, 0.2, 0.12)],
	Style.SPEAR_PATH: [Color(0.95, 0.62, 0.3), Color(0.7, 0.2, 0.12)],
	Style.BOLAS: [Color(0.86, 0.74, 0.5), Color(0.55, 0.4, 0.24)],
	Style.HORN: [Color(1.0, 0.86, 0.5), Color(0.85, 0.55, 0.2)],
	# Venadora's: her arrows, her charge's line, her snare of roots, her pounce (VenaMind).
	Style.VOLLEY: [Color(0.8, 1.0, 0.6), Color(0.35, 0.7, 0.3)],
	Style.CHARGE: [Color(0.95, 0.9, 0.7), Color(0.75, 0.55, 0.3)],
	Style.SNARE: [Color(0.62, 0.85, 0.35), Color(0.4, 0.3, 0.18)],
	Style.POUNCE: [Color(0.85, 1.0, 0.65), Color(0.25, 0.55, 0.2)],
	Style.TUSK: [Color(1.0, 0.82, 0.55), Color(0.6, 0.36, 0.2)],
	Style.NIP: [Color(1.0, 0.85, 0.6), Color(0.7, 0.45, 0.3)],
	Style.LUNGE: [Color(0.7, 1.0, 0.5), Color(0.3, 0.45, 0.25)],
	# Astravale's: a Warden's wave, and the Astrarch's falling stars and bursts (AstraMind).
	Style.WARDWAVE: [Color(1.0, 0.45, 0.5), Color(1.0, 0.86, 0.7)],
	Style.STARFALL: [Color(1.0, 0.82, 0.5), Color(1.0, 0.96, 0.85)],
	# Alhora's: an Astrologer's hour, and the line of the Last Queen's sword (AlhoraMind).
	Style.HOUR: [Color(1.0, 0.78, 0.32), Color(0.45, 0.8, 1.0)],
	Style.CUT: [Color(1.0, 0.88, 0.55), Color(0.3, 0.75, 1.0)],
	# Rodamón's: what a Mudback spits, and the wind of the Bonepicker's wings (RodamonMind).
	Style.MUD: [Color(0.62, 0.5, 0.26), Color(0.4, 0.46, 0.2)],
	Style.GUST: [Color(0.9, 0.86, 0.78), Color(0.6, 0.52, 0.5)],
	# Endins's: what a Lampbearer throws, and what falls from the Lidkeeper's mantle (EndinsMind).
	Style.DUSK: [Color(0.46, 0.4, 1.0), Color(0.86, 0.78, 1.0)],
	# Tornada's: a Hyena's bomb, a shell of theirs coming down, and steam let off (FerralMind).
	Style.BOMB: [Color(1.0, 0.5, 0.18), Color(1.0, 0.85, 0.5)],
	Style.SHELL: [Color(1.0, 0.32, 0.14), Color(1.0, 0.7, 0.3)],
	Style.STEAM: [Color(0.86, 0.88, 0.9), Color(1.0, 0.66, 0.4)],
	Style.HOOK: [Color(0.7, 0.72, 0.76), Color(0.95, 0.55, 0.2)],
	Style.LAMP: [Color(1.0, 0.7, 0.25), Color(1.0, 0.36, 0.08)],
	Style.SLAM: [Color(0.5, 0.85, 0.75), Color(0.85, 0.4, 0.55)],
	Style.FLASH: [Color(1.0, 0.95, 0.7), Color(1.0, 1.0, 0.92)],
	Style.CROWN: [Color(0.95, 0.78, 0.3), Color(0.45, 1.0, 0.82)],
	Style.INK: [Color(0.42, 0.16, 0.5), Color(0.12, 0.04, 0.16)],
	Style.STINGER: [Color(0.95, 0.8, 0.2), Color(0.55, 1.0, 0.35)],
	Style.BITE: [Color(0.95, 0.35, 0.2), Color(1.0, 0.75, 0.3)],
	Style.WEB: [Color(0.8, 0.78, 0.9), Color(0.72, 0.4, 1.0)],
	Style.KICK: [Color(0.95, 0.6, 0.3), Color(0.85, 0.2, 0.15)],
	Style.DUST: [Color(1.0, 0.6, 0.25), Color(0.72, 0.4, 1.0)],
	Style.ELIXIR: [Color(0.55, 1.0, 0.45), Color(0.72, 0.4, 1.0)],
	Style.BASH: [Color(0.9, 0.7, 0.32), Color(0.85, 0.3, 0.18)],
	Style.SWEEP: [Color(1.0, 0.82, 0.4), Color(0.75, 0.14, 0.1)],
	Style.CHANGE: [Color(0.82, 0.5, 1.0), Color(0.45, 1.0, 0.5)],
	Style.NOVA: [Color(0.7, 1.0, 0.55), Color(1.0, 0.95, 0.7)],
	Style.PIPS: [Color("ef5d89"), Color("9b3357")],
	Style.OVEN: [Color("ffa941"), Color("b45332")],
	Style.PEPPER: [Color("f07149"), Color("d12b44")],
	Style.FEAST: [Color("ffb64f"), Color("ba3054")],
	Style.SHARD: [Color(0.75, 0.55, 1.0), Color(0.95, 0.85, 1.0)],
}
## What each sounds like as its circle appears, and as it closes.
const WARN_SOUNDS := {Style.MIST: "mist_warning", Style.QUAKE: "quake_warning", Style.STORM: "storm_call", Style.FIRE: "fire_warning",
	Style.BOULDER: "boulder_throw", Style.FROST: "frost_warning", Style.STING: "jelly_hum", Style.NET: "", Style.WAVE: "wave_rise", Style.KRAKEN_SWEEP: "kraken_strain", Style.DRIVE: "", Style.HOIST: "", Style.LASH: "", Style.SPORE: "", Style.SPEAR: "", Style.SPEAR_PATH: "", Style.BOLAS: "", Style.HORN: "", Style.VOLLEY: "", Style.CHARGE: "", Style.SNARE: "", Style.POUNCE: "", Style.TUSK: "", Style.NIP: "", Style.LUNGE: "", Style.WARDWAVE: "", Style.STARFALL: "", Style.HOUR: "astrologer_ring", Style.CUT: "", Style.MUD: "", Style.GUST: "",
	Style.HOOK: "", Style.LAMP: "", Style.SLAM: "", Style.FLASH: "lamp_flare", Style.CROWN: "crown_toll", Style.SALT: "", Style.BRINE_BOLT: "", Style.KNELL: "", Style.INK: "",
	Style.STINGER: "", Style.BITE: "", Style.WEB: "", Style.KICK: "", Style.DUST: "moth_flutter", Style.ELIXIR: "", Style.BASH: "", Style.SWEEP: "", Style.CHANGE: "transmute_rite", Style.NOVA: "alq_gather", Style.SHARD: "", Style.BOMB: "bomb_lob", Style.SHELL: "shell_whistle", Style.STEAM: ""}
const STRIKE_SOUNDS := {Style.MIST: "mist_burst", Style.QUAKE: "earth_slam", Style.STORM: "thunder", Style.FIRE: "fire_breath",
	Style.BOULDER: "boulder_impact", Style.FROST: "frost_burst", Style.STING: "jelly_sting", Style.NET: "net_land", Style.WAVE: "wave_crash", Style.KRAKEN_SWEEP: "kraken_slam", Style.DRIVE: "beater_drive", Style.HOIST: "springbough_snap", Style.LASH: "springbough_lash", Style.SPORE: "glowcap_burst", Style.SPEAR: "master_spear_hit", Style.SPEAR_PATH: "", Style.BOLAS: "master_bolas_wrap", Style.HORN: "", Style.VOLLEY: "venadora_arrows", Style.CHARGE: "", Style.SNARE: "venadora_roots", Style.POUNCE: "venadora_strike", Style.TUSK: "sow_gore", Style.NIP: "tuskling_nip", Style.LUNGE: "vhound_bite", Style.WARDWAVE: "ward_wave", Style.STARFALL: "star_strike", Style.HOUR: "clock_warning", Style.CUT: "", Style.MUD: "mud_land", Style.GUST: "vulture_wings",
	Style.HOOK: "hook_catch", Style.LAMP: "lamp_smash", Style.SLAM: "kraken_slam", Style.FLASH: "lamp_blaze", Style.CROWN: "crown_fall", Style.SALT: "salt_splash", Style.BRINE_BOLT: "brine_crack", Style.KNELL: "knell_strike", Style.INK: "kraken_ink",
	Style.STINGER: "bee_sting", Style.BITE: "wasp_bite", Style.WEB: "spider_bite", Style.KICK: "ostrich_kick", Style.DUST: "moth_dust", Style.ELIXIR: "elixir_shatter", Style.BASH: "shield_bash", Style.SWEEP: "spear_sweep", Style.CHANGE: "alq_change", Style.NOVA: "alq_nova", Style.SHARD: "alq_shard", Style.FEAST: "pelagros_crash", Style.PIPS: "pipburst_pop", Style.OVEN: "ovenback_crash", Style.PEPPER: "pepperwing_blast", Style.BOMB: "bomb_blast", Style.SHELL: "shell_blast", Style.STEAM: "steam_burst"}
## Thrown things (a net, a hook, a lamp) leave the thrower's hand for the last part of the tell.
const THROWN := [Style.BOMB, Style.SHELL, Style.MUD, Style.STARFALL, Style.NET, Style.HOOK, Style.LAMP, Style.SALT, Style.INK, Style.ELIXIR, Style.PEPPER, Style.SPEAR, Style.BOLAS, Style.VOLLEY]


## How wide a cone a style's seal is, either side of its aim (sweep_yaw), or 0 for a full circle.
static func sector_of(kind: int) -> float:
	match kind:
		Style.KRAKEN_SWEEP: return VaelMind.KRAKEN_SWEEP_HALF_ANGLE
		Style.HORN: return SelvaMind.HORN_HALF_ANGLE
	return 0.0
const THROW_FLIGHT := 0.55
## Rings laid along a line that land one after another as something goes by (a spear, a charge): each
## of them hits whoever it catches only once, however many of its rings they are carried through.
const LINE_STYLES := [Style.SPEAR_PATH, Style.CHARGE, Style.TUSK, Style.WARDWAVE, Style.CUT]
const LINE_ONCE := 2.0
## What each of the drowned court's circles does to you (VaelMind has the numbers).
const NET_HOLD := VaelMind.NET_HOLD
const WAVE_SLOW := VaelMind.WAVE_SLOW
const WAVE_KNOCK := VaelMind.WAVE_KNOCK
const HOOK_STUN := VaelMind.HOOK_STUN
const HOOK_STOP := VaelMind.HOOK_STOP
const LAMP_BURN := VaelMind.LAMP_BURN
const SLAM_STUN := VaelMind.KRAKEN_STUN
const FLASH_STUN := VaelMind.FLASH_STUN
const JUDGEMENT_STUN := VaelMind.JUDGEMENT_STUN
const INK_BLIND := VaelMind.KRAKEN_INK_BLIND
const INK_SLOW := VaelMind.KRAKEN_INK_SLOW
const STING_POISON := FontaMind.STING_POISON
const WEB_ROOT := FontaMind.WEB_ROOT
const WEB_POISON := FontaMind.WEB_POISON
const KICK_KNOCK := FontaMind.KICK_KNOCK
const DUST_BLIND := FontaMind.DUST_BLIND
const DUST_BURN := FontaMind.DUST_BURN
const ELIXIR_POISON := CultMind.ELIXIR_POISON
const ELIXIR_SLOW := CultMind.ELIXIR_SLOW
const BASH_STUN := CultMind.BASH_STUN
const BASH_KNOCK := CultMind.BASH_KNOCK
const SPEAR_STUN := CultMind.SPEAR_STUN
const SPEAR_KNOCK := CultMind.SPEAR_KNOCK
const CHANGE_POISON := GodMind.CHANGE_POISON
const CHANGE_ROOT := GodMind.CHANGE_ROOT
const NOVA_KNOCK := GodMind.NOVA_KNOCK
const NOVA_BURN := GodMind.NOVA_BURN
const SHARD_SLOW := GodMind.SHARD_SLOW
var style := 0
var _boulder: MeshInstance3D
var _chain: MeshInstance3D
var _from := Vector3.ZERO
static var _boulder_mesh: Mesh
static var _thrown_meshes := {}
var world: World
var radius := 3.0
var inner := 0.0
var warning := 1.5
var damage := 12.0
var source_id := -1
var elapsed := 0.0
var struck := false
var sweep_yaw := 0.0
var _material: ShaderMaterial

static func cast(z: Zombie, at: Vector3, reach: float, delay: float, amount: float, eye := 0.0, kind := 0, yaw := 0.0) -> void:
	if z.world.mist_seals.size() >= LIMIT or not z.world.terrain.is_walkable(at.x, at.z):
		return
	# Aim at the surface below a jumping target, never at an invisible plane in mid-air.
	var ground := z.world.ground_at(at)
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.35, Vector3(at.x, ground - 0.5, at.z), 1)
	var hit := z.world.get_world_3d().direct_space_state.intersect_ray(query)
	at.y = (hit["position"] as Vector3).y if not hit.is_empty() else ground
	if Net.active():
		if Net.is_host():
			Net.mist_seal(at, reach, eye, delay, amount, z.net_id, kind, yaw)
	else:
		create(z.world, at, reach, eye, delay, amount, z.net_id, kind, yaw)

## A caster's attack broken: each of its rings that has not landed fades without striking, on every phone.
static func break_from(w: World, source: int, told := false) -> int:
	var gone := 0
	for seal: MistSeal in w.mist_seals.duplicate():
		if seal.source_id == source and not seal.struck:
			seal.fizzle()
			gone += 1
	if not told and Net.active() and Net.is_host():
		Net.seals_broken(source)
	return gone


## Gone without landing: a flicker of light where it was.
func fizzle() -> void:
	struck = true
	if style == Style.FEAST and world.director.banner == FeastMind.OFFERING_WARNING:
		world.director.banner_time = 0.0
	world.show_ring(position, radius * 0.6, Color(1.0, 0.95, 0.8))
	world.fx_blast(position + Vector3.UP * 0.3, radius * 0.4, Color(1.0, 0.95, 0.8, 0.35))
	world.mist_seals.erase(self)
	queue_free()


static func create(w: World, at: Vector3, reach: float, eye: float, delay: float, amount: float, source: int, kind := 0, yaw := 0.0) -> MistSeal:
	var seal := MistSeal.new()
	w.add_child(seal)
	seal.world = w
	seal.position = at
	seal.radius = reach
	seal.inner = eye
	seal.warning = delay
	seal.sweep_yaw = yaw
	seal.damage = amount
	seal.source_id = source
	seal.style = kind if LOOKS.has(kind) else 0
	w.mist_seals.append(seal)
	seal.tree_exiting.connect(func() -> void: w.mist_seals.erase(seal))
	seal._build()
	var warn: String = WARN_SOUNDS.get(seal.style, "")
	if warn != "":
		w.sfx_at(warn, at, 0.0)
	if seal.style == Style.BOULDER or seal.style in THROWN:
		seal._throw()
	return seal

func _build() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Laid over the land and what is built on it. A small ring needs few points: at 81 each, a thrown spear's ten rings
	# took 5 ms on one frame (LL-124).
	var steps := clampi(ceili(radius * 1.4), 3, 8)
	var query := PhysicsRayQueryParameters3D.new()
	var met := PhysicsIntersectRayResult3D.new()
	query.collision_mask = 1
	var space := world.get_world_3d().direct_space_state
	for row in steps + 1:
		for col in steps + 1:
			var p := Vector3((float(col) / steps * 2.0 - 1.0) * radius, 0, (float(row) / steps * 2.0 - 1.0) * radius)
			var at := position + p
			var ground := world.ground_at(at)
			query.from = Vector3(at.x, maxf(position.y, ground) + 0.35, at.z)
			query.to = Vector3(at.x, ground - 0.5, at.z)
			p.y = (met.get_position().y if space.intersect_ray_into(query, met) else ground) - position.y + 0.12
			st.set_color(Color(1, 1, 1, 1 if world.terrain.is_walkable(at.x, at.z) else 0))
			st.set_uv(Vector2(float(col), float(row)) / steps)
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	for row in steps:
		for col in steps:
			var a := row * (steps + 1) + col
			for i: int in [a, a + steps + 1, a + 1, a + 1, a + steps + 1, a + steps + 2]:
				st.add_index(i)
	_material = ShaderMaterial.new()
	_material.render_priority = 4
	_material.shader = preload("res://assets/shaders/mist_seal.gdshader")
	_material.set_shader_parameter("eye", inner / radius)
	if sector_of(style) > 0.0:
		_material.set_shader_parameter("direction", Vector2(sin(sweep_yaw), cos(sweep_yaw)))
		_material.set_shader_parameter("sector_cos", cos(sector_of(style)))
	_material.set_shader_parameter("col_a", LOOKS[style][0])
	_material.set_shader_parameter("col_b", LOOKS[style][1])
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = st.commit()
	mesh_node.material_override = _material
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_node)

## A boulder flies from its thrower to where the seal will close, landing just as it does.
func _throw() -> void:
	var source := world.zombie_by_id(source_id)
	_from = source.centre() + Vector3.UP * (1.2 if style == Style.BOULDER else 0.6) if source and source.active else position + Vector3(0, 14.0, 0)
	if style == Style.VOLLEY:
		_from = position + Vector3(randf_range(-2.0, 2.0), 18.0, randf_range(-2.0, 2.0)) # (arrows come down out of the sky)
	elif style == Style.STARFALL:
		_from = position + Vector3(6.0, 34.0, 3.0) # (and stars, all down one slope)
	elif style == Style.SHELL:
		_from = position + Vector3(4.0, 40.0, -5.0)
	if _boulder_mesh == null:
		var l := LowPoly.new()
		l.prism(Vector3(0, -0.55, 0), Vector3(0, 0.55, 0), 0.6, 0.48, 6, Color(0.46, 0.43, 0.4))
		l.prism(Vector3(0.2, 0.2, 0.3), Vector3(0.1, 0.5, 0.5), 0.2, 0.0, 4, Color(0.3, 0.55, 0.3))
		l.box(Vector3(-0.3, 0.1, 0.42), Vector3(0.2, 0.08, 0.1), Color(0.55, 0.95, 0.92))
		_boulder_mesh = l.commit()
	_boulder = MeshInstance3D.new()
	_boulder.mesh = _boulder_mesh if style == Style.BOULDER else thrown_mesh(style)
	if style == Style.HOOK:
		# The chain, paid out behind the hook from his hand.
		_chain = MeshInstance3D.new()
		var links := BoxMesh.new()
		links.size = Vector3(0.07, 0.07, 1.0)
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.32, 0.31, 0.3)
		iron.metallic = 0.6
		iron.roughness = 0.5
		links.material = iron
		_chain.mesh = links
		_chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_chain.top_level = true
		_chain.visible = false
		add_child(_chain)
	_boulder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boulder.top_level = true
	_boulder.visible = style == Style.BOULDER
	add_child(_boulder)
	_boulder.global_position = _from


## A net, a hook or an oil lamp, as it flies (low-poly, made once).
static func thrown_mesh(kind: int) -> Mesh:
	if _thrown_meshes.has(kind):
		return _thrown_meshes[kind]
	var l := LowPoly.new()
	match kind:
		Style.MUD:
			# A gout of river mud: a wet lump, clods flying off it, weed and a stick caught in it.
			var mud := Color(0.36, 0.29, 0.17)
			l.ovoid(Vector3.ZERO, Vector3(0.36, 0.3, 0.42), mud.lightened(0.14), mud.darkened(0.25), 4, 8)
			for i in 7:
				var a := TAU * i / 7.0
				var off := Vector3(cos(a) * 0.42, sin(a * 2.0) * 0.16, sin(a) * 0.46)
				l.prism(off * 0.5, off * 1.35, 0.13, 0.0, 5, mud.darkened(0.05 * (i % 3)))
				l.ovoid(off * 1.6 + Vector3(0, 0.05 * (i % 2), 0), Vector3.ONE * (0.05 + 0.02 * (i % 3)), mud, mud.darkened(0.2), 2, 5)
			for i in 3:
				l.prism(Vector3(0.1 * i - 0.1, 0.2, -0.1), Vector3(0.28 * i - 0.28, 0.32, 0.5), 0.03, 0.008, 3, Color(0.42, 0.5, 0.2))
			l.prism(Vector3(-0.35, 0.12, -0.3), Vector3(0.38, 0.3, 0.22), 0.025, 0.018, 4, Color(0.34, 0.24, 0.14))
		Style.SPEAR:
			SelvaGear.boar_spear(l)
		Style.BOMB:
			FerralModels._bomb(l, Vector3.ZERO, 1.5)
		Style.SHELL:
			l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.75, 0), 0.24, 0.24, 9, FerralModels.BRASS)
			l.prism(Vector3(0, -0.2, 0), Vector3(0, -0.75, 0), 0.24, 0.03, 9, FerralModels.RUST)
			for k in 4:
				l.prism(Vector3(0, 0.6, 0), Vector3(cos(k * 1.57) * 0.34, 1.0, sin(k * 1.57) * 0.34), 0.05, 0.06, 4, FerralModels.IRON)
		Style.STARFALL:
			MagitechLook.gem(l, Vector3.ZERO, Vector3.UP, 2.2, 0.42, Color(1.0, 0.9, 0.7), 5)
			for k in 4:
				MagitechLook.gem(l, Vector3(0, -0.4, 0), Vector3(cos(k * 1.57), -1.6, sin(k * 1.57)), 2.6, 0.16, Color(1.0, 0.7, 0.45), 4)
		Style.VOLLEY:
			# A sheaf of arrows coming down point first (built along +Y), fletched in green and gold.
			for k in 5:
				var off := Vector3(cos(k * 1.26) * 0.6, -k * 0.35, sin(k * 1.26) * 0.6)
				l.prism(off + Vector3(0, -0.5, 0), off + Vector3(0, 0.5, 0), 0.015, 0.015, 3, Color(0.5, 0.36, 0.2))
				l.prism(off + Vector3(0, 0.5, 0), off + Vector3(0, 0.68, 0), 0.04, 0.0, 4, Color(0.75, 0.75, 0.78))
				l.turned_box(off + Vector3(0, -0.42, 0), Vector3(0.1, 0.16, 0.01), Color(0.3, 0.55, 0.22) if k % 2 else Color(0.8, 0.65, 0.25), Basis.IDENTITY)
		Style.BOLAS:
			# Three stones on cords, knotted at the middle, spinning.
			for k in 3:
				var a := TAU * k / 3.0
				var stone := Vector3(cos(a) * 0.45, 0, sin(a) * 0.45)
				l.prism(Vector3.ZERO, stone, 0.012, 0.012, 3, Color(0.55, 0.42, 0.28))
				l.ovoid(stone, Vector3(0.08, 0.08, 0.08), Color(0.46, 0.44, 0.4), Color(0.28, 0.27, 0.25), 2, 6)
			l.ovoid(Vector3.ZERO, Vector3(0.04, 0.04, 0.04), Color(0.4, 0.3, 0.2), Color(0.3, 0.22, 0.15), 2, 5)
		Style.PEPPER:
			l.ovoid(Vector3(0, 0.01, 0), Vector3(0.23, 0.35, 0.16), Color("ffe39b"), Color("dd6332"), 4, 8)
			l.prism(Vector3.UP * 0.19, Vector3(0.03, 0.51, -0.09), 0.13, 0.015, 6, Color("e94336"))
		Style.ELIXIR:
			# A priest's flask: a round glass belly of green elixir, a long neck, a wax seal, a violet glint.
			l.prism(Vector3(0, -0.16, 0), Vector3(0, 0.1, 0), 0.15, 0.16, 8, Color(0.45, 0.95, 0.4))
			l.prism(Vector3(0, 0.1, 0), Vector3(0, 0.18, 0), 0.16, 0.05, 8, Color(0.4, 0.85, 0.36))
			l.prism(Vector3(0, 0.18, 0), Vector3(0, 0.34, 0), 0.045, 0.04, 6, Color(0.82, 0.9, 0.86))
			l.prism(Vector3(0, 0.34, 0), Vector3(0, 0.4, 0), 0.06, 0.05, 6, Color(0.62, 0.2, 0.16))
			l.box(Vector3(0.1, 0.0, 0.1), Vector3(0.05, 0.12, 0.02), Color(0.85, 0.6, 1.0))
		Style.INK:
			# A gout of ink, ragged at the edges, trailing a tail.
			var ink := Color(0.08, 0.03, 0.1)
			l.prism(Vector3(0, -0.3, 0), Vector3(0, 0.3, 0), 0.38, 0.3, 7, ink)
			for i in 6:
				var a := TAU * i / 6.0
				l.prism(Vector3(cos(a) * 0.25, 0, sin(a) * 0.25), Vector3(cos(a) * 0.55, 0.12, sin(a) * 0.55), 0.14, 0.0, 4, ink.lightened(0.08))
			l.prism(Vector3(0, 0.25, 0), Vector3(0, 0.9, -0.2), 0.18, 0.0, 5, ink)
		Style.SALT:
			l.prism(Vector3(0, -0.17, 0), Vector3(0, 0.18, 0), 0.16, 0.12, 7, Color(0.65, 0.95, 0.8))
			for i in 5:
				var a := TAU * i / 5.0
				l.prism(Vector3(cos(a) * 0.12, 0, sin(a) * 0.12), Vector3(cos(a) * 0.3, 0.1, sin(a) * 0.3), 0.06, 0.0, 4, Color(0.9, 1, 0.88))
		Style.NET:
			# A net spread as it falls: a ring of cork floats and lead weights, the mesh between them.
			var rope := Color(0.62, 0.52, 0.36)
			for i in 10:
				var a := TAU * i / 10.0
				var b := TAU * (i + 1) / 10.0
				l.prism(Vector3(cos(a) * 1.4, 0, sin(a) * 1.4), Vector3(cos(b) * 1.4, 0, sin(b) * 1.4), 0.03, 0.03, 3, rope)
				l.prism(Vector3(cos(a) * 1.4, 0, sin(a) * 1.4), Vector3(0, 0.25, 0), 0.02, 0.02, 3, rope.darkened(0.15))
				l.box(Vector3(cos(a) * 1.4, -0.04, sin(a) * 1.4), Vector3(0.12, 0.1, 0.12), Color(0.3, 0.31, 0.33) if i % 2 == 0 else Color(0.72, 0.55, 0.3))
			for r in [0.5, 0.95]:
				for i in 10:
					var a := TAU * i / 10.0
					var b := TAU * (i + 1) / 10.0
					l.prism(Vector3(cos(a) * r, 0.25 * (1.0 - r / 1.4), sin(a) * r), Vector3(cos(b) * r, 0.25 * (1.0 - r / 1.4), sin(b) * r), 0.018, 0.018, 3, rope)
		Style.HOOK:
			# A great iron hook, its eye and a few links of chain.
			var iron := Color(0.3, 0.29, 0.28)
			l.prism(Vector3(0, 0.6, 0), Vector3(0, -0.2, 0), 0.07, 0.07, 6, iron)
			l.prism(Vector3(0, -0.2, 0), Vector3(0.22, -0.42, 0), 0.07, 0.06, 6, iron)
			l.prism(Vector3(0.22, -0.42, 0), Vector3(0.42, -0.25, 0), 0.06, 0.05, 6, iron)
			l.prism(Vector3(0.42, -0.25, 0), Vector3(0.44, 0.02, 0), 0.05, 0.0, 6, Color(0.55, 0.52, 0.48))
			l.prism(Vector3(0, 0.62, -0.08), Vector3(0, 0.62, 0.08), 0.12, 0.12, 8, iron)
		Style.LAMP:
			# A ship's oil lamp: a brass base and cap, glass, a burning wick, oil sloshing out.
			var brass := Color(0.72, 0.52, 0.22)
			l.prism(Vector3(0, -0.2, 0), Vector3(0, -0.1, 0), 0.16, 0.18, 8, brass)
			l.prism(Vector3(0, -0.1, 0), Vector3(0, 0.18, 0), 0.13, 0.13, 8, Color(1.0, 0.8, 0.4))
			l.prism(Vector3(0, 0.18, 0), Vector3(0, 0.28, 0), 0.16, 0.06, 8, brass)
			l.prism(Vector3(0, 0.28, 0), Vector3(0, 0.38, 0), 0.04, 0.04, 6, brass)
			l.prism(Vector3(0, -0.05, 0), Vector3(0, 0.14, 0), 0.05, 0.0, 5, Color(1.0, 0.95, 0.7))
	_thrown_meshes[kind] = l.commit()
	return _thrown_meshes[kind]


## A basis that points a spear (built along +Y) along `along`.
static func _spear_basis(along: Vector3) -> Basis:
	var y := along.normalized() if along.length() > 0.01 else Vector3.FORWARD
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


func _physics_process(delta: float) -> void:
	elapsed += delta
	_material.set_shader_parameter("progress", minf(elapsed / warning, 1.0))
	if _boulder and not struck:
		var t := minf(elapsed / warning, 1.0)
		if style in THROWN:
			# Thrown at the end of the wind-up: in the air for the last moments only.
			var flight := minf(SelvaMind.SPEAR_FLIGHT if style == Style.SPEAR else THROW_FLIGHT, warning)
			t = clampf((elapsed - (warning - flight)) / flight, 0.0, 1.0)
			_boulder.visible = elapsed >= warning - flight
		var at := _from.lerp(position + Vector3.UP * (0.15 if style == Style.NET else 0.6), t)
		var lift := maxf(1.5 if style in THROWN else 4.0, _from.distance_to(position) * (0.2 if style in THROWN else 0.35))
		if style == Style.SPEAR:
			lift = maxf(0.5, _from.distance_to(position) * 0.05) # thrown hard and flat
		elif style == Style.VOLLEY:
			lift = 0.0 # straight down
		at.y += sin(t * PI) * lift
		_boulder.global_position = at
		if style == Style.VOLLEY:
			_boulder.global_basis = _spear_basis(position - _from)
		elif style == Style.SPEAR:
			# Point first, along its flight.
			var ahead := (position - _from) + Vector3.UP * cos(t * PI) * lift * PI
			_boulder.global_basis = _spear_basis(ahead)
		elif style == Style.NET:
			# It opens as it flies.
			_boulder.scale = Vector3.ONE * lerpf(0.3, radius / 1.4, t)
			_boulder.rotation = Vector3(0, t * 2.0, 0)
		elif style == Style.HOOK:
			_boulder.rotation = Vector3(t * 9.0, 0, 0)
		else:
			_boulder.rotation = Vector3(t * 7.0, t * 4.0, 0)
	if _chain:
		var source := world.zombie_by_id(source_id)
		var hand := source.centre() + Vector3.UP * 0.5 if source and source.active else _from
		_chain.visible = _boulder != null and _boulder.visible and elapsed < warning + 0.3
		if _chain.visible:
			var end := _boulder.global_position
			var span := hand.distance_to(end)
			if span > 0.1:
				_chain.global_transform = Transform3D(Basis.looking_at(end - hand, Vector3.UP if absf((end - hand).normalized().y) < 0.95 else Vector3.RIGHT).scaled(Vector3(1, 1, span)), (hand + end) * 0.5)
	if not struck and elapsed >= warning:
		struck = true
		strike()
	if elapsed >= warning + 0.45:
		queue_free()

func strike() -> void:
	var col: Color = LOOKS[style][1]
	if sector_of(style) == 0.0:
		world.show_ring(position, radius, col)
	if style not in [Style.KNELL, Style.KRAKEN_SWEEP, Style.HORN, Style.SPEAR_PATH]:
		world.fx_blast(position + Vector3.UP * 0.5, radius, Color(col, 0.65))
	match style:
		Style.SALT:
			world.fx_water(position, radius * 0.8, Color(0.65, 0.95, 0.8))
			if _boulder: _boulder.visible = false
		Style.BRINE_BOLT:
			var caster := world.zombie_by_id(source_id)
			world.fx_spark(caster.centre() if caster and caster.active else position + Vector3.UP * 6, position + Vector3.UP * 0.2)
			world.fx_water(position, radius * 0.6, Color(0.5, 0.8, 1))
		Style.KNELL:
			world.show_ring(position + Vector3.UP * 0.4, inner, Color(0.4, 1, 0.78))
			world.fx_mist(position + Vector3.UP, radius * 0.25)
		Style.MIST:
			world.fx_mist(position + Vector3.UP, radius * 0.5)
		Style.STORM:
			world.flash_bolt(position)
		Style.STING:
			world.fx_spark(position + Vector3(-radius * 0.6, 1.2, 0), position + Vector3(radius * 0.6, 0.3, 0))
			world.fx_spark(position + Vector3(0, 1.4, -radius * 0.6), position + Vector3(0, 0.3, radius * 0.6))
		Style.FROST:
			world.fx_mist(position + Vector3.UP * 0.6, radius * 0.4)
		Style.QUAKE, Style.BOULDER:
			world.fx_gore(position + Vector3.UP * 0.4, Color(0.42, 0.36, 0.3))
			if _boulder:
				_boulder.visible = false
		Style.KRAKEN_SWEEP:
			for i in 4:
				var yaw := sweep_yaw + lerpf(-0.88, 0.88, float(i) / 3.0) * VaelMind.KRAKEN_SWEEP_HALF_ANGLE
				var at := position + Vector3(sin(yaw), 0.0, cos(yaw)) * radius * 0.82
				at.y = world.ground_at(at)
				world.fx_water(at, 2.2, col)
		Style.WAVE, Style.SLAM:
			world.fx_water(position, radius * 0.8)
		Style.LAMP:
			world.fx_water(position, radius * 0.5, Color(1.0, 0.55, 0.15))
			world.fx_fire_patch(position, radius * 0.7)
			if _boulder:
				_boulder.visible = false
		Style.NET:
			if _boulder:
				_boulder.global_position = position + Vector3.UP * 0.12
				_boulder.scale = Vector3.ONE * radius / 1.4
		Style.FLASH:
			world.fx_blast(position + Vector3.UP * 3.0, radius * 0.5, Color(1.0, 1.0, 0.9, 0.9))
		Style.CROWN:
			world.fx_water(position, radius * 0.6, Color(0.95, 0.82, 0.4))
			world.flash_bolt(position)
		Style.STINGER, Style.BITE:
			world.fx_gore(position + Vector3.UP * 0.8, col)
		Style.WEB:
			world.fx_mist(position + Vector3.UP * 0.4, radius * 0.35)
			world.show_ring(position + Vector3.UP * 0.05, radius * 0.6, Color(0.9, 0.88, 1.0))
		Style.KICK:
			world.fx_gore(position + Vector3.UP * 0.5, Color(0.5, 0.42, 0.32))
		Style.DUST:
			world.fx_fire_patch(position, radius * 0.6)
			world.fx_mist(position + Vector3.UP * 1.0, radius * 0.5)
		Style.ELIXIR:
			world.fx_water(position, radius * 0.5, Color(0.5, 1.0, 0.42))
			world.fx_mist(position + Vector3.UP * 0.5, radius * 0.45)
			if _boulder:
				_boulder.visible = false
		Style.SPEAR:
			# The spear stands in the ground where it lands, quivering, until the ring fades.
			world.fx_gore(position + Vector3.UP * 0.3, Color(0.42, 0.34, 0.24))
			if _boulder:
				var flew := (position - _from)
				flew.y = 0.0
				_boulder.global_transform = Transform3D(_spear_basis(flew.normalized() + Vector3.DOWN * 0.45), position + Vector3.UP * 0.5)
		Style.SPEAR_PATH:
			pass # (its ring flashes as the spear goes by: nothing more in the eyes of whoever stands in it)
		Style.BOLAS:
			world.fx_gore(position + Vector3.UP * 0.2, Color(0.5, 0.42, 0.3))
			if _boulder:
				_boulder.visible = false
		Style.VOLLEY:
			world.fx_gore(position + Vector3.UP * 0.2, Color(0.4, 0.32, 0.2))
			if _boulder:
				_boulder.global_position = position + Vector3.UP * 0.35 # the arrows stand in the ground
		Style.CHARGE, Style.TUSK:
			world.fx_gore(position + Vector3.UP * 0.3, Color(0.45, 0.38, 0.26))
		Style.SNARE:
			# Roots burst up out of the ground and close.
			world.fx_gore(position + Vector3.UP * 0.4, Color(0.4, 0.3, 0.18))
			world.show_ring(position + Vector3.UP * 0.05, radius * 0.7, Color(0.55, 0.42, 0.24))
		Style.POUNCE:
			world.fx_gore(position + Vector3.UP * 0.5, Color(0.3, 0.5, 0.22))
		Style.HORN:
			# The blast: a wave of dust and leaves thrown out along the cone.
			for i in 5:
				var yaw := sweep_yaw + lerpf(-0.85, 0.85, float(i) / 4.0) * sector_of(style)
				var at := position + Vector3(sin(yaw), 0.0, cos(yaw)) * radius * 0.7
				at.y = world.ground_at(at)
				world.fx_mist(at + Vector3.UP * 0.6, 1.4)
			world.show_ring(position, radius * 0.4, col)
		Style.SPORE:
			# A cloud of spores, glowing, and whatever of the dead stood in it lit up with them, on
			# every phone (each phone's own player is coated below).
			world.fx_mist(position + Vector3.UP * 0.9, radius * 0.45)
			world.fx_ring(position + Vector3.UP * 0.15, radius, LOOKS[style][1])
			for z: Zombie in world.zombies:
				if z.is_alive() and z.net_id != source_id and contains(z.position):
					z.spore_glow(SelvaMind.SPORE_TIME)
		Style.DRIVE:
			world.fx_gore(position + Vector3.UP * 0.4, Color(0.55, 0.45, 0.3)) # torn leaves and bark
			world.show_ring(position + Vector3.UP * 0.05, radius, Color(0.86, 0.66, 0.34))
		Style.BASH:
			world.fx_gore(position + Vector3.UP * 0.6, Color(0.62, 0.5, 0.3))
			world.show_ring(position + Vector3.UP * 0.05, radius, Color(0.95, 0.75, 0.35))
		Style.CHANGE:
			# The ground changes: violet light bursts up out of it, and green.
			world.fx_ring(position + Vector3.UP * 0.1, radius, Color(0.8, 0.5, 1.0))
			world.fx_mist(position + Vector3.UP * 0.6, radius * 0.5)
			world.fx_gore(position + Vector3.UP * 0.5, Color(0.5, 1.0, 0.45))
		Style.NOVA:
			world.fx_ring(position + Vector3.UP * 0.2, radius, Color(0.75, 1.0, 0.6))
			world.show_ring(position + Vector3.UP * 0.1, radius * 0.6, Color(1.0, 0.95, 0.7))
			world.fx_fire_patch(position, radius * 0.25)
		Style.PIPS:
			world.fx_gore(position + Vector3.UP * 0.72, Color("da3c66"))
			world.fx_water(position, radius * 0.69, Color("c64473"))
		Style.OVEN:
			world.fx_fire_patch(position, radius * 0.76)
			world.fx_gore(position + Vector3.UP * 0.35, Color("d58a44"))
		Style.PEPPER:
			world.fx_fire_patch(position, radius * 0.65)
			world.fx_mist(position + Vector3.UP * 0.55, radius * 0.32)
			if _boulder:
				_boulder.visible = false
		Style.FEAST:
			world.fx_ring(position + Vector3.UP * 0.12, radius, Color("fbd375"))
			world.show_ring(position + Vector3.UP * 0.08, radius * 0.65, Color("e25d52"))
			world.fx_fire_patch(position, radius * 0.46)
		Style.WARDWAVE:
			world.fx_gore(position + Vector3.UP * 0.5, Color(1.0, 0.7, 0.7))
			world.show_ring(position + Vector3.UP * 0.05, radius, Color(1.0, 0.75, 0.65))
		Style.BOMB, Style.SHELL:
			world.fx_blast(position + Vector3.UP * 0.5, radius, Color(1.0, 0.62, 0.26, 0.8))
			world.fx_dust(position, radius * 0.7)
			if _boulder:
				_boulder.visible = false
		Style.STEAM:
			world.fx_mist(position + Vector3.UP * 0.6, radius * 0.7)
			world.show_ring(position + Vector3.UP * 0.1, radius, Color(0.95, 0.95, 0.97))
		Style.STARFALL:
			world.fx_gore(position + Vector3.UP * 0.8, Color(1.0, 0.85, 0.6))
			world.fx_ring(position + Vector3.UP * 0.1, radius, Color(1.0, 0.9, 0.7))
			if _boulder:
				_boulder.visible = false
		Style.MUD:
			world.fx_water(position, radius * 0.7, Color(0.42, 0.36, 0.2))
			world.fx_gore(position + Vector3.UP * 0.3, Color(0.3, 0.25, 0.14))
			if _boulder:
				_boulder.visible = false
		Style.GUST:
			world.fx_dust(position, radius * 0.6)
		Style.SHARD:
			world.fx_gore(position + Vector3.UP * 0.8, Color(0.8, 0.6, 1.0))
			world.show_ring(position + Vector3.UP * 0.05, radius, Color(0.85, 0.7, 1.0))
		Style.SWEEP:
			# The spear's sweep: dust thrown up along the arc, a bronze ring where the blade passed.
			world.show_ring(position + Vector3.UP * 0.05, radius, Color(1.0, 0.8, 0.4))
			for k in 3:
				var a := -0.8 + k * 0.8
				world.fx_gore(position + Vector3(sin(a + rotation.y), 0.3, cos(a + rotation.y)) * radius * 0.7, Color(0.62, 0.52, 0.4))
		Style.INK:
			world.fx_gore(position + Vector3.UP * 0.6, Color(0.1, 0.03, 0.12))
			world.fx_gore(position + Vector3(radius * 0.4, 0.4, 0), Color(0.16, 0.05, 0.18))
			world.fx_gore(position + Vector3(-radius * 0.4, 0.4, 0), Color(0.16, 0.05, 0.18))
			if _boulder:
				_boulder.visible = false
	if world.map_id == "thalys" and not Net.is_client():
		if style == Style.PIPS:
			_feast_patch(FeastPips.Change.DROP, position)
		elif style == Style.OVEN:
			for patch: FeastPips in world.feast_pips:
				if not patch.baked and absf(position.y - patch.position.y) < 0.85 and Vector2(position.x - patch.position.x, position.z - patch.position.z).length() < radius + FeastPips.RADIUS and world.has_line_of_sight(position + Vector3.UP * 0.45, patch.position + Vector3.UP * 0.45):
					_feast_patch(FeastPips.Change.BAKE, patch.position)
	var strike_sound: String = STRIKE_SOUNDS.get(style, "")
	if world.player and strike_sound != "":
		Sfx.play_at(strike_sound, position, world.player.global_position, 0.0)
	var source := world.zombie_by_id(source_id)
	# This phone's own players: its player, and on the host its bots, whose bodies are not in
	# world.players (their Avatars are, and an Avatar is hurt on its own phone) (LL-042).
	var targets: Array = []
	targets.append_array(world.local_players())
	if not Net.active() or Net.is_host():
		targets.append_array(world.allies)
	for target: Target in targets:
		if target.dead or target is Avatar or not contains(target.global_position):
			continue
		if style in LINE_STYLES:
			var key := "line_hit_%d" % source_id
			if target.has_meta(key) and world.now - float(target.get_meta(key)) < LINE_ONCE:
				continue
			target.set_meta(key, world.now)
		if style == Style.LASH and target is Player and (target as Player).hoisted_left > 0.0:
			continue # the lash is for whoever comes to cut the snared one down
		if style in BoarSpear.CHARGES and target is Player and BoarSpear.meets(target as Player, source):
			continue # run onto a braced Boar Spear: stopped, and nothing more to the one holding it
		if style == Style.SPORE:
			# Coated: you glow, and the dead see you for it (Player.is_lit).
			if target is Player:
				(target as Player).spore_coat(SelvaMind.SPORE_TIME)
			if damage > 0.0:
				target.hurt(damage, position, source)
			continue
		if style == Style.HOIST:
			# Caught in the noose: hung by an ankle under the sprung tree (SelvaMind).
			if target is Player:
				var caster := world.zombie_by_id(source_id)
				var hang := caster.position + caster.global_basis.z * SelvaMind.HANG_AHEAD if caster else position
				hang.y = world.ground_at(hang) + SelvaMind.HANG_HIGH
				(target as Player).hoist(hang, SelvaMind.HOIST_TIME)
			continue
		if style == Style.FLASH:
			# Only whoever is looking at the lamp as it blazes.
			if target is Player and looking_at(target as Player, position + Vector3.UP * 2.5):
				(target as Player).stun_by_creature(FLASH_STUN)
				(target as Player).say("Dazzled!")
			continue
		target.hurt(damage, position, source)
		if target is Player:
			var p := target as Player
			match style:
				Style.SALT: p.slow_by_creature(1.5)
				Style.MUD: p.slow_by_creature(2.2)
				Style.GUST: p.velocity += Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z).normalized() * 9.0 + Vector3.UP * 3.0
				Style.WARDWAVE: p.velocity += Vector3(sin(sweep_yaw), 0, cos(sweep_yaw)) * 5.0 + Vector3.UP * 4.0
				Style.HOUR:
					p.slow_by_creature(AlhoraMind.HOUR_SLOW)
					p.say("Held back in time!")
				Style.CUT: p.velocity += Vector3(sin(sweep_yaw), 0, cos(sweep_yaw)) * 4.0 + Vector3.UP * 3.0
				Style.BRINE_BOLT: p.stun_by_creature(0.35)
				Style.KNELL: p.slow_by_creature(2.0)
				Style.NET: p.root_by_creature(NET_HOLD)
				Style.WAVE, Style.KRAKEN_SWEEP:
					var away := Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z)
					if source:
						away = Vector3(p.global_position.x - source.position.x, 0, p.global_position.z - source.position.z)
					p.velocity += away.normalized() * WAVE_KNOCK + Vector3.UP * 3.0
					p.slow_by_creature(WAVE_SLOW)
				Style.HOOK:
					if source and source.is_alive():
						p.drag_to(source.position, HOOK_STOP, HOOK_STUN)
					else:
						p.stun_by_creature(HOOK_STUN)
				Style.LAMP: p.ignite(LAMP_BURN)
				Style.SLAM:
					p.stun_by_creature(SLAM_STUN)
					p.velocity += Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z).normalized() * 6.0 + Vector3.UP * 4.0
				Style.CROWN: p.stun_by_creature(JUDGEMENT_STUN)
				Style.INK:
					# Ink in your eyes: the dark closes in round the edges for a while, and you stumble.
					p.night_blind_left = maxf(p.night_blind_left, INK_BLIND)
					p.slow_by_creature(INK_SLOW)
					p.say("Ink in your eyes!")
				Style.STINGER: p.poison_by_creature(STING_POISON)
				Style.WEB:
					p.root_by_creature(WEB_ROOT)
					p.poison_by_creature(WEB_POISON)
					p.say("Caught in a web!")
				Style.KICK:
					var away := Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z)
					if source:
						away = Vector3(p.global_position.x - source.position.x, 0, p.global_position.z - source.position.z)
					p.velocity += away.normalized() * KICK_KNOCK + Vector3.UP * 3.5
				Style.DUST:
					p.night_blind_left = maxf(p.night_blind_left, DUST_BLIND)
					p.ignite(DUST_BURN)
					p.say("Burning dust in your eyes!")
				Style.ELIXIR:
					p.poison_by_creature(ELIXIR_POISON)
					p.slow_by_creature(ELIXIR_SLOW)
				Style.CHARGE:
					# Thrown aside off her line, the way you stood.
					var line := Vector3(sin(sweep_yaw), 0, cos(sweep_yaw))
					var side := line.cross(Vector3.UP)
					var off := (p.global_position - position).dot(side)
					p.velocity += side * signf(off if absf(off) > 0.05 else 1.0) * VenaMind.ANTLER_KNOCK + line * 3.0 + Vector3.UP * 4.0
				Style.SNARE:
					p.root_by_creature(VenaMind.SNARE_ROOT)
					p.say("Snared by roots!")
				Style.POUNCE:
					p.stun_by_creature(VenaMind.POUNCE_STUN)
				Style.LUNGE:
					p.slow_by_creature(SelvaWildMind.LEAP_SLOW) # dragged at by the hound
				Style.TUSK:
					# Tossed on along her line, off your feet.
					var line := Vector3(sin(sweep_yaw), 0, cos(sweep_yaw))
					p.velocity += line * SelvaWildMind.SOW_TOSS + Vector3.UP * 6.0
					p.say("Tossed by the sow!")
				Style.BOLAS:
					p.root_by_creature(SelvaMind.BOLAS_ROOT)
					p.say("Caught by the bolas!")
				Style.HORN:
					# Blown back from the horn, off your feet for a moment.
					var blown := Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z)
					p.velocity += (blown.normalized() if blown.length() > 0.1 else Vector3(sin(sweep_yaw), 0, cos(sweep_yaw))) * SelvaMind.HORN_KNOCK + Vector3.UP * 4.5
				Style.LASH:
					var whipped := Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z)
					p.velocity += (whipped.normalized() if whipped.length() > 0.1 else Vector3.FORWARD) * SelvaMind.LASH_KNOCK + Vector3.UP * 2.0
				Style.DRIVE:
					# Driven on ahead of the line, and out of whatever cover you were in.
					var driven := Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z)
					if source:
						driven = Vector3(p.global_position.x - source.position.x, 0, p.global_position.z - source.position.z)
					p.velocity += driven.normalized() * SelvaMind.SHOVE_KNOCK + Vector3.UP * 2.0
					if world.selva_hunt:
						p.cover_broken_left = maxf(p.cover_broken_left, SelvaHunt.COVER_BREAK)
					p.say("Driven out!")
				Style.BASH:
					var shoved := Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z)
					if source:
						shoved = Vector3(p.global_position.x - source.position.x, 0, p.global_position.z - source.position.z)
					p.velocity += shoved.normalized() * BASH_KNOCK + Vector3.UP * 2.5
					p.stun_by_creature(BASH_STUN)
				Style.CHANGE:
					p.poison_by_creature(CHANGE_POISON)
					p.root_by_creature(CHANGE_ROOT)
					p.say("The ground changes under you!")
				Style.NOVA:
					var thrown := Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z)
					p.velocity += (thrown.normalized() if thrown.length() > 0.1 else Vector3.FORWARD) * NOVA_KNOCK + Vector3.UP * 4.0
					p.ignite(NOVA_BURN)
				Style.SHARD:
					p.slow_by_creature(SHARD_SLOW)
				Style.SWEEP:
					var flung := Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z)
					if source:
						flung = Vector3(p.global_position.x - source.position.x, 0, p.global_position.z - source.position.z)
					p.velocity += flung.normalized() * SPEAR_KNOCK + Vector3.UP * 3.0
					p.stun_by_creature(SPEAR_STUN)
				Style.MIST: p.apply_status(Net.Status.SLOW, 2.0)
				Style.QUAKE, Style.BOULDER:
					p.apply_status(Net.Status.STUN, 0.8)
					p.velocity += Vector3(p.global_position.x - position.x, 0, p.global_position.z - position.z).normalized() * 6.0 + Vector3.UP * 4.0
				Style.STORM: p.apply_status(Net.Status.STUN, 0.5)
				Style.STING: p.stun_by_creature(STING_STUN)
				Style.FIRE: p.ignite(3.0)
				Style.FEAST, Style.PEPPER, Style.OVEN: p.ignite(2.0)
				Style.PIPS: p.slow_by_creature(1.4)
				Style.FROST:
					p.apply_status(Net.Status.FREEZE, FROST_FREEZE)
					p.apply_status(Net.Status.SLOW, FROST_SLOW)
		elif style == Style.FIRE or style == Style.LAMP:
			target.ignite(3.0)
	# What falls on a stronghold's portal hurts it, as surely as claws do. The host decides.
	if style not in [Style.FEAST, Style.PIPS, Style.PEPPER, Style.OVEN] and world.fort and (not Net.active() or Net.is_host()) and Vector2(world.fort.heart_at.x - position.x, world.fort.heart_at.z - position.z).length() <= radius + 1.0:
		world.fort.hit_heart(damage * PORTAL_SHARE)

func _feast_patch(event: int, at: Vector3) -> void:
	if Net.is_host():
		Net.feast_pips(event, at)
	else:
		FeastPips.change(world, event, at)


## Whether someone is facing a point: within VaelMind.FLASH_CONE degrees of looking straight at it.
static func looking_at(p: Player, at: Vector3) -> bool:
	var look := -p.global_basis.z
	if p.camera:
		look = -p.camera.global_basis.z
	look.y = 0.0
	var to := at - p.global_position
	to.y = 0.0
	if to.length_squared() < 0.01 or look.length_squared() < 0.001:
		return true
	return look.normalized().dot(to.normalized()) >= cos(deg_to_rad(VaelMind.FLASH_CONE))


func contains(at: Vector3) -> bool:
	var offset := Vector2(at.x - position.x, at.z - position.z)
	var distance := offset.length()
	if sector_of(style) > 0.0 and distance > 0.3 and offset.normalized().dot(Vector2(sin(sweep_yaw), cos(sweep_yaw))) < cos(sector_of(style)):
		return false
	return distance <= radius and distance >= inner and absf(at.y - position.y) <= 3.5 and world.terrain.is_walkable(at.x, at.z)
