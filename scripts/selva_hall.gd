class_name SelvaHall
extends Node3D
## Selvaria's Trophy Hall (docs/SELVARIA.md, DEC-025): a sunken hunting palace, shut by a timber gate.
## Over the gate a crossbeam has PEGS empty pegs, each painted with the hunt's ochre mark. Some Trophy
## Thralls leave a trophy when they fall (TROPHY_SHARE of them, SelvaWildMind, Pickup.Kind.TROPHY); whoever
## carries one to the gate hangs it on a peg (within HANG_REACH, one every HANG_EVERY seconds). When all hang, the
## gate swings open and the Hall's reward lies on its dais: Venadora's Recurve and the Mantle of Leaves.
## The host (or a phone alone) counts what hangs and opens the gate, and tells every phone
## (Net.selva_hall); a guest's phone hangs its own player's trophies by telling the host (Net.selva_hang).

const PEGS := 7 # (three, until Mario found it too quick, 14 Dec 2026)
const TROPHY_SHARE := 0.3 # of the Thralls that fall, how many leave a trophy (steadily: SelvaWildMind)
const TROPHY_MAX := 3 # trophies one player carries at most
const HANG_REACH := 4.5
const HANG_EVERY := 0.6
const OPEN_TIME := 2.6 # seconds for the leaves to swing open
const OPEN_ANGLE := 1.75 # how far each leaf swings (radians), inwards
const WIDE := 5.0 # the gap in the wall the gate fills
const LEAF_HIGH := 3.4
const BEAM_Y := 3.85 # the pegs' crossbeam
const LINTEL_Y := 4.75
const OPENING_TOP := 6.8 # the top of the opening in the wall the gate stands in (make_selvaria_map.py)
const TROPHY_SCALE := 0.5
const PEG_GAP := 0.72
const DAIS_IN := 12.5 # how far in from the gate the dais stands
const SEND_EVERY := 2.0
const TIMBER := Color(0.3, 0.2, 0.13)
const TIMBER_DARK := Color(0.18, 0.12, 0.08)
const IRON := Color(0.22, 0.22, 0.24)
const OCHRE := Color(0.62, 0.2, 0.12)
const STONE := Color(0.46, 0.44, 0.4)

var world: World
var gate_at := Transform3D() # on the ground in the gap, +Z out of the Hall
var hung := 0
var trophy_tally := 0.0 # (the deciding phone: TROPHY_SHARE more each Thrall that falls; at 1, one leaves a trophy)
var open := false
var _hang_wait := {} # player instance id -> seconds until its next trophy can hang
var _hung_shown := 0
var _swing := 0.0 # seconds left of the leaves swinging open
var _leaves: Array[Node3D] = []
var _trophies: Array[MeshInstance3D] = []
var _body: StaticBody3D
var _send := 0.0
var _rewarded := false


static func build(w: World, at: Transform3D) -> SelvaHall:
	var h := SelvaHall.new()
	h.name = "SelvaHall"
	h.world = w
	h.gate_at = at
	w.add_child(h)
	return h


func _ready() -> void:
	gate_at.origin.y = world.ground_at(gate_at.origin)
	global_transform = gate_at
	_build_gate()
	_build_dais()


func _deciding() -> bool:
	return not Net.active() or Net.is_host()


## Where the reward lies: on the dais at the Hall's far end.
func dais_at() -> Vector3:
	var at := gate_at * Vector3(0, 0, -DAIS_IN)
	at.y = world.ground_at(at)
	return at


## Where a player stands to hang a trophy: in front of the gate.
func hang_spot() -> Vector3:
	return gate_at * Vector3(0, 0, 1.5)


func near_gate(at: Vector3) -> bool:
	var spot := hang_spot()
	return Vector2(at.x - spot.x, at.z - spot.z).length() < HANG_REACH and absf(at.y - spot.y) < 3.0


# --- The gate ------------------------------------------------------------------------------------

func _build_gate() -> void:
	var frame := MeshInstance3D.new()
	frame.mesh = frame_mesh()
	add_child(frame)
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * WIDE * 0.5, 0, 0)
		add_child(hinge)
		var leaf := MeshInstance3D.new()
		leaf.mesh = leaf_mesh(side)
		hinge.add_child(leaf)
		_leaves.append(hinge)
	for k in PEGS:
		var x := peg_x(k)
		var t := MeshInstance3D.new()
		t.mesh = SelvaGear.trophy_mesh()
		# The board flat against the beam, the skull looking out and down the trench.
		t.scale = Vector3.ONE * TROPHY_SCALE
		t.position = Vector3(x, BEAM_Y + 0.05, 0.42) - SelvaGear.TROPHY_MIDDLE * TROPHY_SCALE
		t.visible = false
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(t)
		_trophies.append(t)
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# Shut, it fills the opening to the top: nobody climbs over the leaves or squeezes under the stone.
	box.size = Vector3(WIDE + 0.6, OPENING_TOP, 0.5)
	shape.shape = box
	shape.position = Vector3(0, OPENING_TOP * 0.5, 0)
	_body.add_child(shape)
	add_child(_body)
	world.grid.block_turned(gate_at, Vector3(WIDE + 0.6, 2.0, 1.0))


## Where along the crossbeam peg `k` is.
static func peg_x(k: int) -> float:
	return (k - (PEGS - 1) * 0.5) * PEG_GAP


static var _frame: Mesh
## The gate's frame: two great posts of dark timber, a crossbeam with its iron pegs (each with the
## hunt's ochre mark painted round it, where a trophy is to hang), and over it a lintel crowned with
## a stag's antlers, bleached and bound with iron.
static func frame_mesh() -> Mesh:
	if _frame:
		return _frame
	var l := LowPoly.new()
	for sx: float in [-1.0, 1.0]:
		var x := sx * (WIDE * 0.5 + 0.22)
		l.prism(Vector3(x, -0.6, 0), Vector3(x, LINTEL_Y + 0.35, 0), 0.3, 0.27, 7, TIMBER)
		for y: float in [0.6, 2.2, 3.6]:
			l.prism(Vector3(x, y, 0), Vector3(x, y + 0.12, 0), 0.32, 0.32, 7, IRON) # iron bands
		l.prism(Vector3(x, LINTEL_Y + 0.35, 0), Vector3(x, LINTEL_Y + 0.55, 0), 0.24, 0.08, 7, TIMBER_DARK)
	# The crossbeam the trophies hang from, and the lintel above it.
	l.box(Vector3(0, BEAM_Y, 0.22), Vector3(WIDE + 0.5, 0.26, 0.3), TIMBER)
	l.box(Vector3(0, LINTEL_Y, 0.05), Vector3(WIDE + 1.3, 0.42, 0.55), TIMBER_DARK)
	l.box(Vector3(0, LINTEL_Y - 0.24, 0.32), Vector3(WIDE + 1.1, 0.05, 0.03), TIMBER) # its carved edge
	for k in PEGS:
		var x := peg_x(k)
		# The hunt's mark: an ochre slash on the beam either side of the peg, so an empty peg shows.
		l.turned_box(Vector3(x - 0.24, BEAM_Y, 0.38), Vector3(0.3, 0.07, 0.02), OCHRE, Basis(Vector3.BACK, 0.6))
		l.turned_box(Vector3(x + 0.24, BEAM_Y, 0.38), Vector3(0.3, 0.07, 0.02), OCHRE, Basis(Vector3.BACK, -0.6))
		l.prism(Vector3(x, BEAM_Y + 0.02, 0.36), Vector3(x, BEAM_Y + 0.1, 0.62), 0.04, 0.025, 5, IRON) # the peg
	# The crown over the lintel: a skull-plate and a great rack of antlers.
	var bone := Color(0.86, 0.82, 0.7)
	var bone_dark := Color(0.62, 0.57, 0.46)
	var top := LINTEL_Y + 0.21
	l.ovoid(Vector3(0, top + 0.12, 0.25), Vector3(0.3, 0.2, 0.16), bone, bone_dark, 3, 10)
	for sx: float in [-1.0, 1.0]:
		var burr := Vector3(sx * 0.18, top + 0.2, 0.22)
		var bend := Vector3(sx * 0.9, top + 0.75, 0.15)
		var tip := Vector3(sx * 1.6, top + 1.45, 0.05)
		l.prism(burr, bend, 0.1, 0.08, 6, bone)
		l.prism(bend, tip, 0.08, 0.03, 6, bone)
		for k in 3:
			var on := burr.lerp(tip, 0.25 + k * 0.25)
			l.prism(on, on + Vector3(sx * 0.05, 0.5 - k * 0.08, 0.12), 0.05, 0.015, 5, bone)
		l.prism(burr + Vector3(0, -0.05, 0), burr + Vector3(sx * 0.25, -0.05, 0), 0.06, 0.06, 5, IRON) # bound on
	_frame = l.commit()
	return _frame


static var _leaf := {}
## One leaf of the gate: upright planks, two battens and a brace, iron straps and studs. `side` is the
## hinge's side (-1 the left as you face the gate from outside); the leaf runs from its hinge to the middle.
static func leaf_mesh(side: float) -> Mesh:
	if _leaf.has(side):
		return _leaf[side]
	var l := LowPoly.new()
	var half := WIDE * 0.5
	var planks := 5
	# The planks run right up to the middle, the right leaf's a touch in front, so the two close tight.
	var front := 0.02 if side > 0.0 else 0.0
	for k in planks:
		var x := -side * (k + 0.5) * half / planks
		var shade := TIMBER.darkened(0.06 * (k % 2))
		l.box(Vector3(x, LEAF_HIGH * 0.5 + 0.02 * (k % 2), front), Vector3(half / planks + (0.06 if k == planks - 1 else 0.01), LEAF_HIGH + 0.04 * (k % 2), 0.14), shade)
	for y: float in [0.7, LEAF_HIGH - 0.6]:
		l.box(Vector3(-side * half * 0.5, y, 0.1), Vector3(half - 0.1, 0.22, 0.08), TIMBER_DARK)
		l.box(Vector3(-side * half * 0.5, y, 0.15), Vector3(half - 0.2, 0.06, 0.03), IRON)
		for k in 4:
			l.ovoid(Vector3(-side * (0.3 + k * (half - 0.5) / 3.0), y, 0.17), Vector3(0.035, 0.035, 0.025), IRON, IRON.darkened(0.3), 2, 5)
	var a := Vector3(-side * 0.25, 0.85, 0.1)
	var b := Vector3(-side * (half - 0.25), LEAF_HIGH - 0.75, 0.1)
	l.prism(a, b, 0.07, 0.07, 4, TIMBER_DARK) # the brace
	_leaf[side] = l.commit()
	return _leaf[side]


# --- Hanging, every tick -------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	for p: Player in world.local_players(): # (its bots' bodies are not in world.players, LL-042)
		if _mine(p):
			_tick_hang(p, delta)
	if _deciding():
		if hung >= PEGS and not open:
			_open()
		_send -= delta
		if Net.active() and _send <= 0.0:
			_send = SEND_EVERY
			Net.selva_hall(hung, open)
	_show_hung()
	_tick_swing(delta)


## This phone's own players: its player, and on the deciding phone its bots.
func _mine(p: Target) -> bool:
	return p == world.player or (p is Player and (p as Player).is_bot() and _deciding())


func _tick_hang(p: Player, delta: float) -> void:
	var key := p.get_instance_id()
	var wait := float(_hang_wait.get(key, 0.0)) - delta
	_hang_wait[key] = wait
	if p.dead or p.trophies <= 0 or open or hung >= PEGS or not near_gate(p.global_position) or wait > 0.0:
		return
	_hang_wait[key] = HANG_EVERY
	p.trophies -= 1
	if _deciding():
		hang(world.peer_of(p))
	else:
		hung = mini(PEGS, hung + 1) # shown at once here; the host's count follows
		Net.selva_hang()
	if p == world.player:
		p.say("Trophy hung (%d of %d)" % [mini(hung, PEGS), PEGS] if hung < PEGS else "The Trophy Hall opens")


## A trophy hung (on the deciding phone), by `by`'s player.
func hang(_by: int) -> void:
	if open or hung >= PEGS:
		return
	hung += 1
	if Net.active():
		_send = SEND_EVERY
		Net.selva_hall(hung, open)
	if hung >= PEGS:
		_open()


## A fallen Thrall's trophy, left to take up (SelvaWildMind), while the gate is still shut.
func leave_trophy(at: Vector3) -> void:
	if not open:
		world.spawn_pickup_at(at, Pickup.Kind.TROPHY, "trophy")


## What the host says (a guest's phone).
func follow(new_hung: int, new_open: bool) -> void:
	hung = maxi(hung, new_hung) if not new_open else PEGS
	if new_open and not open:
		_open()


func _show_hung() -> void:
	var count := mini(hung, PEGS)
	if count == _hung_shown:
		return
	for i in PEGS:
		var t := _trophies[i]
		var show := i < count
		if show and not t.visible:
			t.visible = true
			world.sfx_at("trophy_hang", t.global_position, 2.0)
			world.fx_rise(t.global_position + Vector3.UP * 0.2, Color(0.95, 0.75, 0.45))
		t.visible = show
	_hung_shown = count


func _open() -> void:
	if open:
		return
	open = true
	hung = PEGS
	_swing = OPEN_TIME
	world.sfx_at("hall_open", global_position + Vector3.UP * 2.0, 6.0)
	world.grid.block_turned(gate_at, Vector3(WIDE + 0.6, 2.0, 1.0), false)
	if _body:
		_body.queue_free()
		_body = null
	# Open, it wants no more trophies (Mario, 14 Dec 2026): none carried, none left lying, none to come
	# (SelvaWildMind._leave_trophy, leave_trophy, Player's fall and World's pickups all ask `open`).
	for p: Player in world.local_players():
		p.trophies = 0
	if _deciding():
		for item: Pickup in world.pickups.duplicate():
			if item.kind == Pickup.Kind.TROPHY:
				world.remove_pickup(item)
	if world.director:
		world.director.local_banner("The Trophy Hall's gate swings open. Venadora's own bow and a mantle of leaves lie on its dais.", 5.0)
	if _deciding() and not _rewarded:
		_rewarded = true
		var at := dais_at()
		var across := gate_at.basis.x
		# (A pickup floats 0.8 m up: just over the dais, which stands DAIS_HIGH.)
		world.spawn_pickup_at(at - across * 0.9, Pickup.Kind.WEAPON, WeaponDefs.RECURVE)
		world.spawn_pickup_at(at + across * 0.9, Pickup.Kind.POWER, PowerDefs.MANTLE)


func _tick_swing(delta: float) -> void:
	if _swing <= 0.0:
		return
	_swing = maxf(0.0, _swing - delta)
	var k := 1.0 - _swing / OPEN_TIME
	var eased := k * k * (3.0 - 2.0 * k) # slow to start, heavy at the end
	for i in _leaves.size():
		var side := -1.0 if i == 0 else 1.0
		# Inwards (towards -Z): the left leaf turns one way, the right the other.
		_leaves[i].rotation.y = -side * OPEN_ANGLE * eased


# --- The dais ------------------------------------------------------------------------------------

const DAIS_HIGH := 0.5

func _build_dais() -> void:
	var at := dais_at()
	var stand := MeshInstance3D.new()
	stand.mesh = dais_mesh()
	add_child(stand)
	stand.global_transform = Transform3D(gate_at.basis, at)
	var glow := world.add_glow(at + Vector3.UP * 1.7 - gate_at.basis.z * 0.9, Color(0.75, 0.95, 0.55), 1.2, 0.0, true)
	glow.visible = true
	var light := OmniLight3D.new()
	light.light_color = Color(0.75, 0.95, 0.6)
	light.light_energy = 0.9
	light.omni_range = 9.0
	add_child(light)
	light.global_position = at + Vector3.UP * 2.2


static var _dais: Mesh
## A low dais of old stone, a pale antler crown on its back edge.
static func dais_mesh() -> Mesh:
	if _dais:
		return _dais
	var l := LowPoly.new()
	l.box(Vector3(0, DAIS_HIGH * 0.5 - 0.2, 0), Vector3(3.6, DAIS_HIGH + 0.4, 1.8), STONE)
	l.box(Vector3(0, DAIS_HIGH * 0.5 - 0.4, 0), Vector3(4.2, 0.3, 2.4), STONE.darkened(0.15))
	l.box(Vector3(0, DAIS_HIGH + 0.02, 0), Vector3(3.3, 0.05, 1.5), Color(0.26, 0.38, 0.2)) # moss
	var bone := Color(0.86, 0.82, 0.7)
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(sx * 0.15, DAIS_HIGH, -0.75)
		var tip := Vector3(sx * 1.3, DAIS_HIGH + 1.5, -0.85)
		l.prism(foot, tip, 0.08, 0.025, 6, bone)
		for k in 2:
			var on := foot.lerp(tip, 0.35 + k * 0.3)
			l.prism(on, on + Vector3(0, 0.4, 0.12), 0.045, 0.012, 5, bone)
	_dais = l.commit()
	return _dais
