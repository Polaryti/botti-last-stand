class_name Projectile
extends MeshInstance3D
## Pooled moving shot: player arrows, enemy arrows and fireballs. Steps with a ray each tick.

enum Kind { ARROW, ENEMY_ARROW, FIREBALL, BOLT, AXE }

const FLAME := Color(1.0, 0.5, 0.14)
const HIT_PAD := 0.24 # how close to a body a shot has to pass to count as a hit

static var _graze_shape: SphereShape3D
static var _graze_query: PhysicsShapeQueryParameters3D

var world: World
var active := false
var kind: int = Kind.ARROW
var damage := 0.0
var knock := 0.0
var fire := false
var bounces := 0
var pierce := 0
var frost := false
var blast_radius := 0.0
var sharp := false
var from_player := false
var loaded_element := -1
var source := "" # who fired it, for the end screen
var visual := false # someone else's shot: it flies here too, but only their phone decides what it hits
var on_burst := Callable() # thrown things: what happens where it lands
var chaos_left := 0 # bomblets: how many more times it bounces off and goes on
var sparks := 0 # darts: how many others the spark jumps to
var poison_trail := false
var _streak: MeshInstance3D # the light a spell or an enemy's arrow draws behind it
var _streak_long := 0.0
var _range := 0.0
static var _streaks := {} # colour -> Mesh
static var _streak_look: StandardMaterial3D
var spins := false # a thrown ring turns flat as it flies
var spin_axis := Vector3.UP # ...and a thrown knife tumbles end over end
var hit_sound := ""
var is_flare := false
var bleed := Vector2.ZERO # damage per second and seconds of bleeding, for a Highwayman's knives
var slow_secs := 0.0
var close_from := Vector3.INF # Point Blank: half as strong again within 6 m of here
var poison := Vector2.ZERO # damage per second, and seconds
var stagger := 0.0
var pins := 0.0 # a Whaler's Harpoon: seconds it holds what it strikes to the spot
var tether := false # ...and where it ends up, it lies until its owner takes it back
var vs_flyers := 1.0 # the Resin Repeater's bolts: how much harder they strike what flies
var roots := 0.0 # the Hunter's Bolas: seconds the first enemy hit is rooted (BoarSpear.tangle)
var marks := Vector2.ZERO # Venadora's Recurve: what it strikes takes x times the damage from everyone, for y seconds
var harpoon_mark := false # a Harpooner's harpoon: what it strikes is marked and torn (HarpoonerKit)
## A Highwayman's Toll knife (CrownUpgrades): it gleams gold, and what it pins pays when it dies.
var toll := false:
	set(on):
		toll = on
		material_override = _toll_glow() if on else null
static var _toll_mat: StandardMaterial3D
var glow := Color.TRANSPARENT: # a Flare: burns bright as it flies, its light on what it passes
	set(c):
		glow = c
		if c.a > 0.0 and _glow_light == null:
			_glow_light = OmniLight3D.new()
			_glow_light.omni_range = 5.0
			_glow_light.shadow_enabled = false
			add_child(_glow_light)
		if _glow_light:
			_glow_light.visible = c.a > 0.0
			_glow_light.light_color = c
			_glow_light.light_energy = 2.4
		if c.a > 0.0:
			_flame.visible = true
			_flame.material_override = halo(c.lightened(0.2))
var _glow_light: OmniLight3D
var owner_player: Player # who shot it: this phone's player, or one of the host's bots
var garrison := false
var _through_wall := false # a returning axe that has passed through a wall # shot by a Mist Soldier: nobody's, and nobody is credited with what it kills
var _owner_assigned := false
var _returning := false
var _spin := 0.0
var _vel := Vector3.ZERO
var _gravity := 0.0
var _left := 0.0
var _speed := 0.0
var _exclude: Array[RID] = []
var _arrow_aura: MeshInstance3D
static var _fire_tip: Mesh
static var _poison_tip: Mesh
var _flame: MeshInstance3D # the glow round a fireball or a flare
static var _halo_quad: QuadMesh
static var _halos := {} # colour -> StandardMaterial3D


func _init(owner_world: World) -> void:
	world = owner_world
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	if _halo_quad == null:
		_halo_quad = QuadMesh.new()
		_halo_quad.size = Vector2(1.5, 1.5)
	_flame = MeshInstance3D.new()
	_flame.mesh = _halo_quad
	_flame.material_override = halo(FLAME)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.visible = false
	add_child(_flame)
	# Arrows carry a narrow flame or venom trail, never the fireball sprite.
	if _fire_tip == null:
		_fire_tip = LowPoly.new().prism(Vector3(0, 0, -0.40), Vector3(0, 0, -0.08), 0.055, 0.0, 5, Color("ff9e32")).prism(Vector3(0.025, 0, -0.30), Vector3(0.05, 0, 0.15), 0.025, 0.0, 4, Color("ffe6a0")).commit()
		_poison_tip = LowPoly.new().prism(Vector3(0, 0, -0.38), Vector3(0, 0, 0.05), 0.035, 0.0, 5, Color("80e349")).commit()
	_arrow_aura = MeshInstance3D.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	_arrow_aura.material_override = glow
	_arrow_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow_aura.visible = false
	add_child(_arrow_aura)
	_streak = MeshInstance3D.new()
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streak.visible = false
	add_child(_streak)


func _ready() -> void:
	set_physics_process(active)


func launch(k: int, m: Mesh, pos: Vector3, vel: Vector3, grav: float, max_range: float, dmg: float, knock_force := 0.0, on_fire := false, bounce_count := 0) -> void:
	kind = k
	scale = Vector3.ONE
	rotation = Vector3.ZERO
	_spin = 0.0
	spins = false
	spin_axis = Vector3.UP
	hit_sound = ""
	is_flare = false
	bleed = Vector2.ZERO
	slow_secs = 0.0
	close_from = Vector3.INF
	_owner_assigned = false
	poison = Vector2.ZERO
	poison_trail = false
	stagger = 0.0
	pins = 0.0
	harpoon_mark = false
	vs_flyers = 1.0
	marks = Vector2.ZERO
	roots = 0.0
	tether = false
	toll = false
	glow = Color.TRANSPARENT
	mesh = m
	position = pos
	_vel = vel
	_speed = vel.length()
	_gravity = grav
	_left = max_range
	damage = dmg
	knock = knock_force
	fire = on_fire
	bounces = bounce_count
	_exclude.clear()
	active = true
	visible = true
	pierce = 0
	frost = false
	blast_radius = 0.0
	sharp = false
	from_player = false
	loaded_element = -1
	visual = false
	on_burst = Callable()
	chaos_left = 0
	sparks = 0
	source = ""
	owner_player = null
	garrison = false
	_returning = false
	_through_wall = false
	_flame.scale = Vector3.ONE * (0.3 if k in [Kind.ARROW, Kind.ENEMY_ARROW] else 1.0)
	_flame.visible = k == Kind.FIREBALL or (on_fire and k not in [Kind.ARROW, Kind.ENEMY_ARROW])
	_update_arrow_aura()
	_flame.material_override = halo(FLAME)
	_range = max_range
	_draw_streak()
	_orient()
	set_physics_process(true)


## A bot's shot never hits its own body, and can hit this phone's player if they are on the other side.
func set_owner_player(p: Player) -> void:
	owner_player = p
	_owner_assigned = p != null
	if p and p.is_bot() and p.bot and is_instance_valid(p.bot.body):
		_exclude.append(p.bot.body.get_rid())


func _owner() -> Player:
	if garrison:
		return null
	if _owner_assigned:
		return owner_player if is_instance_valid(owner_player) else null
	return world.player


func _orient() -> void:
	if _vel.length_squared() > 0.01:
		look_at(position + _vel, Vector3.UP if absf(_vel.normalized().y) < 0.98 else Vector3.RIGHT)


func stop() -> void:
	if kind == Kind.AXE and active and not visual and _owner():
		_owner().axe_returned()
	active = false
	visible = false
	set_physics_process(false)


func _is_friendly() -> bool:
	return kind == Kind.ARROW or kind == Kind.BOLT or kind == Kind.AXE


## A streak behind what flies: you see where a spell or an arrow came from. It is one still mesh, stretched: the shots
## fly straight, and Godot 4.8's own Trail3D writes three buffers a frame for each trail (DEC-053).
func _draw_streak() -> void:
	var col := Color.TRANSPARENT
	if kind == Kind.FIREBALL or fire and kind != Kind.AXE:
		col = Color(1.0, 0.5, 0.12, 0.7)
	elif kind == Kind.BOLT and mesh is SphereMesh:
		col = Color(((mesh as SphereMesh).material as StandardMaterial3D).albedo_color, 0.6)
	elif kind == Kind.ENEMY_ARROW:
		col = Color(0.95, 0.85, 0.7, 0.28)
	_streak.visible = col.a > 0.0
	if not _streak.visible:
		return
	_streak.mesh = streak_mesh(col)
	_streak_long = clampf(_speed * 0.11, 0.8, 3.2)
	var wide := 1.9 if kind == Kind.FIREBALL else 1.0 if kind == Kind.BOLT else 0.4
	_streak.scale = Vector3(wide, wide, 0.01)


static func halo(col: Color) -> StandardMaterial3D:
	col.a = 1.0
	if not _halos.has(col):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = load("res://assets/sprites/glow.png")
		m.albedo_color = col
		m.disable_fog = true
		_halos[col] = m
	return _halos[col]


static func streak_mesh(col: Color) -> Mesh:
	if _streaks.has(col):
		return _streaks[col]
	if _streak_look == null:
		_streak_look = StandardMaterial3D.new()
		_streak_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_streak_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_streak_look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_streak_look.cull_mode = BaseMaterial3D.CULL_DISABLED
		_streak_look.vertex_color_use_as_albedo = true
		_streak_look.disable_fog = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gone := Color(col, 0.0)
	for k in 3:
		var side := Vector3(cos(PI * k / 3.0), sin(PI * k / 3.0), 0) * 0.11
		for s: float in [1.0, -1.0]: # bright along the middle, nothing at the edge
			for corner: Array in [[Vector3.ZERO, col], [side * s, gone], [Vector3.BACK, gone]]:
				st.set_color(corner[1])
				st.add_vertex(corner[0])
	st.set_material(_streak_look)
	var out := st.commit()
	_streaks[col] = out
	return out


func _update_arrow_aura() -> void:
	var arrow := kind in [Kind.ARROW, Kind.ENEMY_ARROW]
	_arrow_aura.visible = arrow and (fire or poison.y > 0.0 or poison_trail)
	_arrow_aura.mesh = _fire_tip if fire else _poison_tip
	if arrow: _flame.visible = false


func _physics_process(delta: float) -> void:
	_update_arrow_aura()
	if _is_friendly() and not visual and _owner_assigned and not is_instance_valid(owner_player):
		stop()
		return
	if _is_friendly() and not visual:
		var was := world.begin_act(_owner())
		_fly(delta)
		world.end_act(was)
	else:
		_fly(delta)


func _fly(delta: float) -> void:
	if kind == Kind.AXE and _returning:
		var thrower := _owner()
		if thrower == null or thrower.dead or position.distance_to(thrower.eye_position()) < 1.0:
			stop()
			return
		var home := thrower.eye_position()
		_vel = (home - position).normalized() * _speed
	_vel.y -= _gravity * delta
	var step := _vel * delta
	_left -= step.length()
	if _left <= 0.0:
		if tether and not visual:
			_lay_tether(Vector3(position.x, world.ground_at(position), position.z))
			return
		if kind == Kind.AXE and not _returning:
			_turn_back()
		elif kind == Kind.BOLT and blast_radius > 0.0:
			_explode(position)
		else:
			stop()
		return
	if _streak.visible:
		_streak.visible = not spins
		_streak.scale.z = clampf(_range - _left, 0.01, _streak_long)
	var next := position + step
	var mask := (Zombie.LAYER if _is_friendly() else Target.LAYER) | (0 if _returning else (1 | Terrain.LAYER))
	if visual:
		mask = 1 | Terrain.LAYER
	elif _is_friendly() and Net.pvp():
		mask |= Avatar.LAYER_AVATAR
		# A bot's shot can find this phone's own player.
		if _owner() != world.player:
			mask |= Target.LAYER
	elif not _is_friendly() and Net.is_host() and not Net.bot_players().is_empty():
		# The host's enemies shoot at its bots too. Nobody else's phone fires these.
		mask |= Avatar.LAYER_AVATAR
	if _returning and not _through_wall and _walled(position, next):
		_through_wall = true
	var q := PhysicsRayQueryParameters3D.create(position, next, mask, _exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if _is_friendly() and not visual:
		var grazed := _grazed_body(position, step, hit)
		if not grazed.is_empty():
			hit = grazed
		if from_player:
			var p := _owner()
			if p and ProfessionCapstone.owns(p, "worlds_traveler"):
				var survey := world.survey_of(p.net_id())
				if survey and survey.gate_shot(p, position, hit.get("position", next)):
					stop()
					return
	if from_player and not visual and not world.feast_pips.is_empty() and _hit_crust(hit.get("position", next)):
		stop()
		return
	if hit.is_empty():
		position = next
		_orient()
		if kind == Kind.AXE:
			_spin += delta * 18.0
			rotate_object_local(Vector3.RIGHT, _spin)
		elif spins:
			_spin += delta * 22.0
			rotate_object_local(spin_axis, _spin)
		return
	var c: Object = hit["collider"]
	var at: Vector3 = hit["position"]
	# A returning axe flies back through walls to its thrower, but once through one it strikes nothing.
	if _returning and c is CollisionObject3D and (_through_wall or _walled(position, at)):
		_exclude.append((c as CollisionObject3D).get_rid())
		return
	if _is_friendly() and c is Zombie:
		_hit_zombie(c as Zombie, at)
		return
	if c is Ally and _is_friendly():
		_exclude.append((c as Ally).get_rid())
		return
	if not _is_friendly() and c is Avatar:
		var victim := c as Avatar
		_exclude.append(victim.get_rid())
		if Net.is_bot(victim.peer):
			victim.hurt(damage, position)
			if kind == Kind.FIREBALL or fire:
				victim.ignite(ZombieDefs.BURN_SECONDS)
			stop()
		return
	if _is_friendly() and (c is Avatar or (c is Player and c != _owner())):
		var t := c as Target
		_exclude.append(t.get_rid())
		var shooter := _owner()
		var peer := world.peer_of(t)
		if shooter and shooter.is_foe_peer(peer):
			if on_burst.is_valid():
				_explode(at)
				return
			world.hit_rival(t, damage, position)
			world.fx_gore(at, Color(0.6, 0.1, 0.08))
			shooter.on_hit(false)
			shooter.on_shot_rival(peer, fire, frost)
			if poison.y > 0.0:
				world.status_rival(t, Net.Status.POISON, poison.y)
			if slow_secs > 0.0:
				world.status_rival(t, Net.Status.SLOW, slow_secs)
			if bleed.y > 0.0:
				world.status_rival(t, Net.Status.BLEED, bleed.y)
			if sparks > 0:
				world.status_rival(t, Net.Status.STUN, 0.5)
			if kind != Kind.AXE:
				stop()
		return
	if not _is_friendly() and c is Target:
		var t := c as Target
		if t is Player and source != "":
			(t as Player).hit_by = str(ZombieDefs.ALL[source]["name"]) if ZombieDefs.ALL.has(source) else source
		t.hurt(damage, position)
		if kind == Kind.FIREBALL or fire:
			t.ignite(ZombieDefs.BURN_SECONDS)
		if source == "mutant_wasp" and t is Player:
			(t as Player).poison_by_creature(FontaMind.WASP_POISON)
		stop()
		return
	world.fx_impact(at)
	if world.astra_war and not visual:
		if world.astra_war.hazards:
			world.astra_war.hazards.struck_at(at)
	world.sfx_at(hit_sound if tether else "thunk", at, -6.0)
	if _is_friendly() and not visual:
		world.make_noise(at, 8.0)
	if tether and not visual:
		_lay_tether(at)
		return
	if kind == Kind.AXE:
		_turn_back()
	elif blast_radius > 0.0:
		_explode(at)
	else:
		stop()


func _hit_crust(end: Vector3) -> bool:
	var shooter := _owner()
	if not shooter or _through_wall:
		return false
	var nearest: FeastPips
	var best := INF
	for patch: FeastPips in world.feast_pips:
		if not patch.baked:
			continue
		var centre := patch.position + Vector3.UP * 0.3
		var point := Geometry3D.get_closest_point_to_segment(centre, position, end)
		var offset := point - centre
		var distance := position.distance_squared_to(point)
		if distance < best and absf(offset.y) < 0.48 and Vector2(offset.x, offset.z).length_squared() < FeastPips.RADIUS * FeastPips.RADIUS and not _walled(point, centre):
			best = distance
			nearest = patch
	if nearest == null:
		return false
	nearest.request_shatter(shooter, true)
	return true


## Bodies look wider than the capsules they collide with, so a shot that passes close enough to
## touch what you see still lands. Whatever the shot reaches first still stops it: a wall protects.
func _grazed_body(from: Vector3, step: Vector3, ray_hit: Dictionary) -> Dictionary:
	if _graze_shape == null:
		_graze_shape = SphereShape3D.new()
		_graze_shape.radius = HIT_PAD
		_graze_query = PhysicsShapeQueryParameters3D.new()
		_graze_query.shape = _graze_shape
	_graze_query.collision_mask = Zombie.LAYER | (Avatar.LAYER_AVATAR if Net.pvp() else 0) | (Target.LAYER if Net.pvp() and _owner() != world.player else 0)
	_graze_query.exclude = _exclude
	_graze_query.transform = Transform3D(Basis.IDENTITY, from)
	_graze_query.motion = step
	var space := get_world_3d().direct_space_state
	var fractions := space.cast_motion(_graze_query)
	if fractions[1] >= 1.0:
		return {}
	var at := from + step * fractions[1]
	if not ray_hit.is_empty() and from.distance_squared_to(ray_hit["position"]) <= from.distance_squared_to(at):
		return {}
	_graze_query.transform = Transform3D(Basis.IDENTITY, at)
	_graze_query.motion = Vector3.ZERO
	var touching := space.intersect_shape(_graze_query, 1)
	if touching.is_empty():
		return {}
	# Only a body the shot could actually touch: not one on the far side of a wall it flies along.
	var body := touching[0]["collider"] as Node3D
	if body and _walled(at, body.global_position + Vector3.UP * 0.9):
		return {}
	return {"collider": touching[0]["collider"], "position": at}


## Whether a wall or the ground stands between two points.
func _walled(a: Vector3, b: Vector3) -> bool:
	return world.walled(a, b, 1 | Terrain.LAYER)


## A thrown harpoon comes to rest here, and lies until its owner walks over it.
func _lay_tether(at: Vector3) -> void:
	var shooter := _owner()
	if shooter:
		world.lay_harpoon(shooter.net_id(), at, _vel)
	stop()


func _turn_back() -> void:
	_returning = true
	_gravity = 0.0
	_left = 60.0
	_exclude.clear()


func _explode(at: Vector3) -> void:
	var was := world.begin_act(_owner())
	_burst_here(at)
	world.end_act(was)


func _burst_here(at: Vector3) -> void:
	if on_burst.is_valid():
		var burst := on_burst
		if chaos_left > 0:
			chaos_left -= 1
			burst.call(at)
			# Off again, in any direction.
			var a := randf() * TAU
			position = at + Vector3.UP * 0.3
			_vel = Vector3(cos(a), randf_range(0.9, 1.5), sin(a)).normalized() * randf_range(6.0, 10.0)
			_left = 40.0
			_exclude.clear()
			return
		on_burst = Callable()
		stop()
		burst.call(at)
		return
	world.blast(at, blast_radius, WeaponDefs.DAMAGE * 2.0)
	stop()


func _hit_zombie(z: Zombie, at: Vector3) -> void:
	var head := z.headshot_at(at.y)
	var amount := damage * (2.0 if head and sharp else 1.0)
	if close_from != Vector3.INF and close_from.distance_to(at) <= AbilityNumbers.FAN_CLOSE_REACH:
		amount *= AbilityNumbers.FAN_CLOSE
	var shooter := _owner()
	if from_player and shooter:
		amount = shooter.modify_damage(z, amount)
	if fire and z.phases:
		amount *= 1.5
	if z.flies:
		amount *= vs_flyers
	if amount > 0.0 and garrison:
		z.next_hitter = -1
		z.take_damage(amount, _vel.normalized(), knock, at)
	elif amount > 0.0:
		world.damage_zombie(z, amount, _vel.normalized(), knock, at, head)
	if sparks > 0 and shooter:
		shooter.spark_from(z, sparks, amount)
	if roots > 0.0:
		BoarSpear.tangle(z, roots)
	if marks.y > 0.0 and z.is_alive():
		QuarryMark.lay(z, marks.x, marks.y)
	if from_player and shooter:
		shooter.on_shot_connect(z)
		ProfessionCapstone.shot(shooter, z, head, amount, at, _vel.normalized(), loaded_element)
		if harpoon_mark:
			HarpoonerKit.on_harpoon_hit(shooter, z)
	if fire:
		z.ignite(ZombieDefs.BURN_SECONDS)
	if frost:
		z.slow(ZombieDefs.BURN_SECONDS)
	if poison.y > 0.0:
		z.add_dot(poison.x, poison.y)
		if from_player and shooter == world.player:
			Game.note_poison(poison.x * poison.y)
	if stagger > 0.0:
		z.stun(stagger)
	if bleed.y > 0.0:
		z.add_dot(bleed.x, bleed.y, true)
	if slow_secs > 0.0:
		z.slow(slow_secs)
	if pins > 0.0:
		z.root(pins, true)
		if toll:
			z.toll_until = world.now + pins + 0.25
	if is_flare:
		stop()
		world.flare(at, shooter, false, z if z.is_alive() else null)
		return
	world.sfx_at(hit_sound if hit_sound != "" else "thunk", at, -3.0)
	if tether:
		# The harpoon stays in it, then drops at its feet when it pulls free.
		_lay_tether(Vector3(z.position.x, world.ground_at(z.position), z.position.z) + _vel.normalized() * 0.3)
		return
	_exclude.append(z.get_rid())
	if blast_radius > 0.0:
		_explode(at)
		return
	if kind == Kind.AXE:
		position = at
		return
	if pierce > 0:
		pierce -= 1
		position = at
		return
	if bounces > 0:
		var next := world.nearest_zombie_excluding(at, 12.0, _exclude)
		if next:
			bounces -= 1
			position = at
			_vel = (next.centre() - at).normalized() * _speed
			_gravity = 0.0
			_left = 14.0
			_orient()
			return
	stop()


static func _toll_glow() -> StandardMaterial3D:
	if _toll_mat == null:
		# Gilded steel that catches the light, and gleams a little of itself in the dark.
		_toll_mat = StandardMaterial3D.new()
		_toll_mat.albedo_color = CrownUpgrades.COIN
		_toll_mat.metallic = 0.8
		_toll_mat.roughness = 0.25
		_toll_mat.emission_enabled = true
		_toll_mat.emission = CrownUpgrades.COIN
		_toll_mat.emission_energy_multiplier = 0.6
	return _toll_mat
