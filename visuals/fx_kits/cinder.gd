extends FxKit
## Cinder's effects: white-hot streaks. Her blades leave burning cuts, her
## dashes come in like a re-entry and the ground behind her stays on fire.

## Edge, body and heart: hotter than a furnace, so more of it is white.
const FIRE := ["CC4408", "FF9420", "FFF3C4"]
const WHITE := ["F07A12", "FFD070", "FFFFFF"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/cinder.gdshader")
	grounds = ["afterburn", "slash", "flashover", "reentry_bow", "burnout"]
	shapes = ["bow_shock"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"slash":
			FlameFx.light(root, FIRE, FlameFx.ring(4, 0.45 * sc, 0.6, 0.7 * sc), 0.4)
		"flashover":
			# Every seam lets go at once: a white flash, a hoop of fire thrown
			# off at the knees and a column straight up.
			FlameFx.light(root, WHITE, FlameFx.ring(4, 0.3 * sc, 1.1 * sc, 2.2 * sc), 0.45)
			FlameFx.light(root, FIRE, FlameFx.ring(12, 0.95 * sc, 0.8, 1.2 * sc, 0.05), 0.65)
			var hoop := RibbonFx.slash(root, FIRE, 1.5 * sc, 0.6 * sc, 0.0, TAU * 1.05, 0.14, 0.02, 0.22)
			hoop.position.y = 0.55 * sc
			AbilityFx.flash(root, Vector3(0, 1.0 * sc, 0), Color(WHITE[1]), 1.6 * sc, 0.2)
		"reentry_bow":
			FlameFx.light(root, FIRE, FlameFx.ring(6, 0.5 * sc, 0.75, 1.0 * sc), 0.5)
		"burnout":
			# Her heels light and throw her: a blast straight down that rolls out.
			FlameFx.light(root, WHITE, FlameFx.ring(5, 0.35 * sc, 1.2 * sc, 2.4 * sc), 0.48)
			FlameFx.light(root, FIRE, FlameFx.ring(14, 1.05 * sc, 0.95, 1.3 * sc, 0.04), 0.75)
			PuffFx.burst(root, Color("3A2A26"), Color("8A6E60"), PuffFx.ring(12, 0.7 * sc, 0.8, 3.4, 0.5), 0.8, 0.5)
		_:
			FlameFx.light(root, FIRE, FlameFx.ring(9, 0.62 * sc, 0.75, 1.15 * sc, 0.03), 0.6)
			PuffFx.burst(root, Color("3A2A26"), Color("8A6E60"), PuffFx.ring(5, 0.5 * sc, 0.45, 0.9, 0.8, 0.1), 0.6, 0.35)


func acted(_ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "burnout":
		AbilityFx.dash_trail(u, rec)


## Ember Slash: the blades' cut hangs in the air and the deck under it burns.
func cone(strike, root: Node3D, _rec: Dictionary) -> bool:
	var reach: float = strike.length
	var half := deg_to_rad(float(strike.angle) * 0.5)
	var hang := Node3D.new()
	root.add_child(hang)
	hang.position.y = 0.95
	# The far end of the swing dips, like an arm coming across the body.
	hang.rotation = Vector3(0.12, 0, 0.10)
	RibbonFx.slash(hang, FIRE, reach * 0.95, reach * 0.62, half, -half, 0.11, 0.06, 0.26)
	RibbonFx.slash(hang, WHITE, reach * 0.97, reach * 0.16, half, -half, 0.11, 0.05, 0.20).position.y = 0.02
	RibbonFx.slash(hang, FIRE, reach * 0.80, reach * 0.55, half * 0.95, -half * 0.95, 0.13, 0.10, 0.34).position.y = -0.22
	var tongues := []
	for i in 13:
		var u := (i + 0.5) / 13.0
		var a := lerpf(half, -half, u) * 0.93
		var way := Vector3(sin(a), 0, cos(a))
		var far := reach * (0.86 if i % 3 != 1 else 0.55)
		tongues.append([way * far, 0.75, 0.9 + 0.5 * RiseFx.odd(i), 0.03 + 0.10 * u, (Vector3.UP + way * 0.55).normalized()])
	FlameFx.light(root, FIRE, tongues, 0.6, Vector2(sin(half) * reach * 0.7, reach * 0.5))
	return true


## The bow shock: air piled up white-hot in front and torn back at the sides.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var bow := []
	for i in 4:
		var turn := Basis(Vector3.BACK, PI * i / 4.0)
		var pts := []
		for k in 13:
			var x := (k - 6) / 6.0
			pts.append(turn * Vector3(x * w, 0, 0) + Vector3(0, 0, 0.95 - 1.5 * x * x))
		bow.append(pts)
	RibbonFx.strands(node, WHITE, bow, 0.42 * w, 0.03, 9.0, 0.1)
	node.add_child(AbilityFx.sprite(Color(WHITE[1]), 1.5 * w, "dot", Vector3(0, 0, 0.7)))


func dash(u, rec: Dictionary) -> bool:
	var big: bool = rec.ground == "burnout"
	var c := BlazeFx.comet(u, FIRE, 4.2 if big else 2.6, 1.15 if big else 0.85)
	if c == null:
		return true
	c.size = 1.5 if big else 1.0
	head(c, rec, 1.0 if big else 0.72)
	if big:
		# Burnout: fire streams off both blades like wings.
		var wings := []
		for s in [-1.0, 1.0]:
			for i in 3:
				wings.append([Vector3(s * 0.45, 0.1 * i, 0.2 - 0.35 * i), 1.1, 2.2 - 0.4 * i, 0.0, Vector3(s * 0.75, 0.25, -0.8).normalized()])
		FlameFx.light(c, WHITE, wings, 60.0)
	return true


## Afterburn: a bed of fire as long and wide as the trail that burns it.
func trail(zone, root: Node3D, _rec: Dictionary) -> bool:
	var length: float = zone.a.distance_to(zone.b) + 0.4
	var half: float = zone.width * 0.5
	# Burnout's trail lasts longer and burns higher.
	var tall := 1.35 if zone.duration > 5.0 else 1.05
	var count := clampi(roundi(length * 4.0), 6, 40)
	var tongues := []
	# A flame's foot sits a little behind where it stands, seen from +Z.
	var near: Vector3 = (zone.b - zone.a).normalized()
	near = Vector3(near.z, 0, 0) * 0.18
	for i in count:
		var along := (i + 0.5) / count - 0.5
		var odd := RiseFx.odd(i * 3 + 5)
		tongues.append([near + Vector3((RiseFx.odd(i * 7 + 1) - 0.5) * half * 1.6, 0, along * length), 0.65 + 0.35 * odd,
			tall * (0.6 + 0.6 * odd), 0.10 * (along + 0.5)])
	var bed := Vector2(half * 0.95, length * 0.5)
	# The deck chars under it.
	var char_ := AbilityFx.sprite(Color.BLACK, 1.0, "smoke", Vector3(0, 0.025, 0))
	(char_.mesh as QuadMesh).size = bed * 2.3
	char_.rotation.x = -PI / 2.0
	var burnt: StandardMaterial3D = char_.material_override
	burnt.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	burnt.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	burnt.albedo_color = Color(0.05, 0.03, 0.03, 0.75)
	root.add_child(char_)
	var watch := Bed.new()
	watch.zone = zone
	watch.fire = FlameFx.light(root, FIRE, tongues, 60.0, bed)
	watch.fire.power = 0.02
	watch.tongues = tongues
	watch.bed = bed
	watch.burnt = burnt
	root.add_child(watch)
	return true


## Keeps a trail's fire in step with the trail: it dies down as the trail runs
## out, and Flashover sends it up white.
class Bed extends Node3D:
	var zone
	var fire: FlameFx.Fire
	var tongues: Array
	var bed: Vector2
	var burnt: StandardMaterial3D
	var _t := 0.0
	var _was := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var left: float = zone.time_left()
		var flare: float = zone.flare()
		var on := smoothstep(0.0, 0.15, _t) * smoothstep(0.0, 0.5, left)
		fire.power = maxf(on * (1.0 + 0.8 * flare), 0.02)
		burnt.albedo_color.a = 0.75 * on
		if flare > _was + 0.2:
			var up := []
			for i in tongues.size():
				if i % 2 == 0:
					up.append([tongues[i][0], 1.15, 2.4 * tongues[i][2], 0.10 * RiseFx.odd(i)])
			var blast := FlameFx.light(self, WHITE, up, 0.65, bed)
			blast.get_tree().create_timer(1.6, false).timeout.connect(blast.queue_free)
		_was = flare
