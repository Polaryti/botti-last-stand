class_name CapstoneFlight
extends Node3D

var source: Player
var kind := ""
var from := Vector3.ZERO
var to := Vector3.ZERO
var duration := 0.0
var age := 0.0
var power := 0.0
var path := PackedVector3Array()
var tile := 0
var prop: MeshInstance3D

static func launch(p: Player, action: String, start: Vector3, end: Vector3, seconds: float, amount := 0.0, route := PackedVector3Array()) -> void:
	var sequence := CapstoneFlight.new()
	sequence.source = p
	sequence.kind = action
	sequence.from = start
	sequence.to = end
	sequence.duration = seconds
	sequence.power = amount
	sequence.path = route
	p.world.add_child(sequence)

func _ready() -> void:
	var look: String = {"wheel": "wheel", "ranging": "ranging", "standard": "standard", "carry_standard": "standard", "trident": "trident", "pin": "pin", "star": "marker"}.get(kind, "")
	if look != "":
		prop = CapstoneLook.model(look)
		prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(prop)
	global_position = from
	# Peers get the travelling prop or its cue. Damage is always applied by the owner.
	var effect: String = {"wheel": "wheel", "ranging": "ranging", "standard": "standard", "carry_standard": "standard", "trident": "trident", "pin": "pin", "star": "marker", "debt": "lightning"}.get(kind, "")
	if effect != "":
		CapstoneLook.emit(source, effect, from, to)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(source) or source.dead:
		queue_free()
		return
	age += delta
	var t := minf(1.0, age / duration)
	match kind:
		"wheel":
			global_position = from.lerp(to, sin(t * PI))
			prop.rotation.x = age * 23.0
			if tile == 0 and t >= 0.5:
				tile = 1
				ProfessionCapstone.line_hit(source, from, to, 1.25, ProfessionCapstone.tune(source, "damage"))
			if t >= 0.90 and source.global_position.distance_to(global_position) <= 1.85:
				source.heal(ProfessionCapstone.tune(source, "heal"))
				CapstoneLook.emit(source, "wheel", global_position, source.eye_position())
				queue_free()
		"rift":
			var end := mini(path.size() - 1, floori(t * path.size()))
			while tile < end:
				var start := path[tile] + Vector3.UP * 0.8
				tile += 1
				var next := path[tile]
				ProfessionCapstone.line_hit(source, start, next + Vector3.UP * 0.8, 1.75, ProfessionCapstone.tune(source, "damage"))
				if source.world.has_line_of_sight(start, next + Vector3.UP) and source.world.grid.is_free(source.world.grid.to_cell(next)):
					source.global_position = next
					source.velocity = Vector3.ZERO
				CapstoneLook.emit(source, "tether", start, next + Vector3.UP)
		"trident":
			prop.rotation.z = 0.15 * sin(age * 5.0)
			if source.spec_id == "tidewarden" and not source.capstone.get("left_trident", false):
				queue_free()
			elif source.spec_id == "stormcaller" and not ProfessionCapstone.armed(source, "rod"):
				queue_free()
		"ranging":
			global_position = from.lerp(to, t * t)
			if t >= 1.0:
				CapstoneLook.emit(source, "stone", to, to + Vector3.UP * 0.45)
		"debt":
			if t >= 1.0 and ProfessionCapstone.line_hit(source, from, to, 1.8, 60.0 + power * 2.0) > 0:
				source.heal(power)
		"standard":
			if source.spec_id == "warlord" and (not ProfessionCapstone.armed(source, "standard") or not source.capstone["standard_at"].is_equal_approx(from)):
				queue_free()
		"carry_standard":
			global_position = source.global_position + source.global_basis.x * 0.9
			rotation.y = source.yaw - 0.5 + sin(age * 7.0) * 0.2
		"star":
			prop.rotation.y += delta * 0.7
	if t >= 1.0:
		queue_free()
