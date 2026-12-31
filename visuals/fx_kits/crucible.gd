extends FxKit
## Crucible's effects: molten metal out of her ladles, and the violet glass
## that came back from the nebula with her. What her kit leaves on the deck
## (abilities/kits/crucible_kit.gd) is drawn by strip_look() and ward_look(); a
## skin overrides metal() and strip_dress().

const METAL := ["C84A08", "FF9A22", "FFE9A8"]
const GLASS := Color("6A30D0")
const GLASS_LIT := Color("B482FF")
const VIOLET := ["7A46D8", "BE92FF", "F6ECFF"]
const IRON := Color("4B4644")
const STEAM := Color("9A98A6")
const STEAM_LIT := Color("F0EEF6")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/crucible.gdshader")
	grounds = ["heat_sink", "ladle", "forge_ward", "quench", "mold"]
	shapes = ["ladleful"]


func _glass(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.crystal(), GLASS, GLASS_LIT, pieces, life, 0.7)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"ladle":
			FlameFx.light(root, METAL, FlameFx.ring(5, 0.6 * sc, 0.7, 0.9 * sc), 0.5)
		"forge_ward":
			MoltenFx.drops(root, 14, Vector3(0, 1.7 * sc, 0), 0.25, 1.6, 2.6, 0.13, 0.9)
			FlameFx.light(root, METAL, FlameFx.ring(4, 0.5 * sc, 0.6, 0.8 * sc), 0.45)
		"quench":
			MoltenFx.drops(root, 12, Vector3(0, 0.8 * sc, 0), 0.3, 2.2, 3.4, 0.12, 0.8)
			PuffFx.burst(root, STEAM, STEAM_LIT, PuffFx.ring(6, 0.5 * sc, 0.5, 1.2, 0.8), 0.6, 0.4)
		"mold":
			# Both ladles slam down: metal leaps up and the glass flies out.
			MoltenFx.wave(root, 0.5 * sc, 1.7 * sc, 0.95 * sc, 0.75)
			_glass(root, RiseFx.ring(7, 1.0 * sc, Vector3(0.34, 1.3, 0.34) * sc, 0.5), 0.6)
		_:
			# Heat Sink: her ring of glass snaps up around her and drinks the heat.
			_glass(root, RiseFx.ring(8, 0.95 * sc, Vector3(0.40, 1.35, 0.36) * sc, -0.14), 1.25)
			PuffFx.burst(root, STEAM, STEAM_LIT, PuffFx.ring(8, 0.8 * sc, 0.6, 1.0, 1.0), 0.8, 0.4)


## Outer glow, body and heart of the metal she pours.
func metal() -> Array:
	return METAL


## Ladle Sweep: its outline while the metal is still in the air, then a strip
## that burns bright and crusts over as its time runs out.
func strip_look(z: CrucibleKit.Strip, rec: Dictionary, _delta: float) -> void:
	if not z.has_meta("strip"):
		var strip := StripFx.lay(z, StripFx.METAL, metal(), z.team, 2)
		strip.fit(z.dir, z.radius * 2.0, z.length())
		z.set_meta("strip", strip)
		if not z.down():
			var from := Vector3(0, 1.0, 0) + z.dir * 0.5
			var paths := []
			for x: float in [-0.5, 0.0, 0.5]:
				paths.append(RibbonFx.arch(from, z.dir * z.length() * (0.55 + 0.35 * absf(x)) + Vector3(z.dir.z, 0, -z.dir.x) * x * 1.4, 0.9))
			RibbonFx.strands(z, metal(), paths, 0.5, 0.2, 0.05, 0.25)
	var strip: StripFx = z.get_meta("strip")
	if not z.down():
		strip.fade(0.35)
		return
	if not z.has_meta("down"):
		z.set_meta("down", true)
		if z.total - z.left < 0.6:
			var root := AbilityFx.spawn_root(z.global_position + z.dir * z.length() * 0.5, 1.2)
			if root != null:
				var spots := []
				for i in 8:
					var side := 1.0 if i % 2 == 0 else -1.0
					spots.append([z.dir * z.length() * ((i + 0.5) / 8.0 - 0.5) + Vector3(z.dir.z, 0, -z.dir.x) * side * z.radius * 0.6, 0.55, 0.8, 0.0])
				FlameFx.light(root, metal(), spots, 0.6)
				for i in 3:
					MoltenFx.drops(root, 7, z.dir * z.length() * (i - 1) * 0.33 + Vector3(0, 0.2, 0), 0.5, 1.2, 3.4, 0.11, 0.8)
				PuffFx.burst(root, STEAM, STEAM_LIT, spots.map(func(q: Array) -> Array: return [q[0], Vector3(0, 0.9, 0), 0.7, 0.05]), 0.8, 0.35)
		strip_dress(z, rec, z.left)
		_strip_fire(z, z.left)
	strip.fade(clampf(z.left / 0.35, 0.0, 1.0))
	strip.mat.set_shader_parameter("heat", clampf(0.25 + 0.75 * z.left / z.total, 0.0, 1.0))


## The metal burns as long as it lies there: low flames that go out one by one
## as its crust closes, and steam off the middle.
func _strip_fire(z: CrucibleKit.Strip, life: float) -> void:
	var mid := Node3D.new()
	mid.transform = Transform3D(Basis.looking_at(-z.dir), z.dir * z.length() * 0.5)
	z.add_child(mid)
	for part in 3:
		var tongues := []
		for i in 4:
			var n := part * 4 + i
			var k := fposmod(n * 0.618, 1.0) * 0.9 - 0.45
			tongues.append([Vector3(z.radius * (1.2 * RiseFx.odd(n * 3) - 0.6), 0, k * z.length()), 0.6 + 0.2 * RiseFx.odd(n), 0.95 + 0.5 * RiseFx.odd(n * 7), 0.05 * i])
		FlameFx.light(mid, metal(), tongues, maxf(life * (1.35 - 0.35 * part), 0.3), Vector2(z.radius, z.length() * 0.5), part == 0)
	var steam := []
	for i in 5:
		steam.append([z.dir * z.length() * (i + 0.5) / 5.0 + Vector3(0, 0.15, 0), Vector3(0, 0.7, 0), 0.55, maxf(life - 1.0, 0.0) * i / 5.0])
	PuffFx.burst(z, STEAM, STEAM_LIT, steam, 1.1, 0.22)


## What stands along the strip for `life` seconds: glass here, in the metal's
## two long edges.
func strip_dress(z: CrucibleKit.Strip, _rec: Dictionary, life: float) -> void:
	_glass(z, strip_row(z, 5, Vector3(0.24, 0.6, 0.24)), maxf(life - 0.1, 0.2))


## Pieces for RiseFx.up: `count` along each long edge of the strip.
func strip_row(z: CrucibleKit.Strip, count: int, size: Vector3) -> Array:
	var out := []
	var side := Vector3(z.dir.z, 0, -z.dir.x)
	for i in count * 2:
		var s := 1.0 if i % 2 == 0 else -1.0
		var k := (floorf(i / 2.0) + 0.5) / count
		var way := Basis(Vector3.UP, atan2(z.dir.x, z.dir.z) + PI * 0.5) * Basis(Vector3.RIGHT, 0.12 * s)
		out.append([Transform3D(way * Basis.from_scale(size * (0.8 + 0.35 * fposmod(i * 0.37, 1.0))), z.dir * z.length() * k + side * s * (z.radius - 0.12)), 0.03 * floorf(i / 2.0)])
	return out


## Forge Ward: how close is too close, on the deck under whoever wears it.
func ward_look(z: CrucibleKit.Guard, rec: Dictionary, _delta: float) -> void:
	if not z.has_meta("floor"):
		var throws := AbilityData.new()
		throws.stun_duration = 1.0
		var floor_ := AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.radius, Color(metal()[1]), "forge_ward")
		AbilityFx.mark_zone(floor_, z.team, throws)
		floor_.set_shader_parameter("intensity", 0.3)
		z.set_meta("floor", floor_)
	z.get_meta("floor").set_shader_parameter("fade", clampf(z.left / 0.3, 0.0, 1.0))


func moment(what: String, ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> void:
	match what:
		"stopped":
			# The metal leaps up in their face.
			FlameFx.light(root, metal(), FlameFx.ring(5, 0.35, 0.6, 1.1), 0.4)
			MoltenFx.drops(root, 12, Vector3(0, 0.3, 0), 0.3, 1.4, 4.0, 0.12, 0.8)
			PuffFx.burst(root, STEAM, STEAM_LIT, PuffFx.ring(6, 0.4, 0.7, 1.0, 1.3), 0.7, 0.45)
		"thrown":
			# The plates go off like a sprung trap, the way they are thrown.
			var way := Vector3(float(ev.get("dx", 1.0)), 0.0, float(ev.get("dz", 0.0)))
			StrandFx.up(root, StrandFx.hoop(), metal(), [[Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3.ONE * 0.9), Vector3(0, 0.9, 0)), 0.0, 0.26]], 0.35, {"taper": 0.0, "swell": Vector2(0.2, 1.3)})
			MoltenFx.drops(root, 16, Vector3(0, 0.9, 0), 0.3, 1.2, 2.2, 0.14, 0.8, 0.0, way * 4.0)
			burst_pieces(root, way)
			PuffFx.burst(root, STEAM, STEAM_LIT, PuffFx.ring(6, 0.4, 0.6, 1.4, 0.8), 0.6, 0.35)


## What flies off the ward along `way` as it throws somebody.
func burst_pieces(root: Node3D, way: Vector3) -> void:
	var side := way.cross(Vector3.UP)
	var row := []
	for i in 5:
		var out := (way + side * 0.45 * (i - 2)).normalized()
		row.append([Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, 0.7) * Basis.from_scale(Vector3(0.3, 1.0 - 0.15 * absf(i - 2), 0.3)), out * 0.5 - way * 0.7), 0.0])
	_glass(root, row, 0.5)


## Forge Ward: metal arcs over to the ally and sets around them as plate,
## which stands for as long as the shield can.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground != "forge_ward":
		return true
	if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
		var pour := AbilityFx.spawn_root(src.global_position, 1.3)
		if pour != null:
			var to: Vector3 = u.global_position - src.global_position
			var from := Vector3(0, 1.6, 0)
			var path := RibbonFx.arch(from, to + Vector3(0, 1.7 * sc, 0), 0.9 + 0.12 * to.length())
			RibbonFx.strands(pour, METAL, [path, path.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0.12, 0.1))], 0.7, 0.18, 0.08, 0.3)
			# Beads of it follow, thrown so that they come down on the ally.
			var secs := 0.5
			MoltenFx.drops(pour, 12, from, 0.15, 0.5, 0.6, 0.15, 0.62, 0.0, Vector3(to.x, 0, to.z) / secs + Vector3(0, 6.0 * secs - 0.4, 0))
	var life := 3.0
	if AbilityFx._ok(src) and src.get("abilities") is Dictionary and src.abilities.get("W") != null:
		life = maxf(src.abilities.W.duration, 0.6)
	MoltenFx.drops(root, 14, Vector3(0, 1.7 * sc, 0), 0.4, 1.8, 1.2, 0.13, 0.8, 0.14)
	var ward := OrbitFx.wear(u, "ForgeWard", life, true)
	RiseFx.up(ward, RiseFx.plate(), IRON, Color(METAL[1]), RiseFx.ring(6, 0.98 * sc, Vector3(0.66, 0.8, 0.6) * sc, 0.16, 0.12, 0.0), life, 1.7, 0.8)
	ward.add_child(Turn.new())
	return true


## Plates that walk slowly around whoever they guard.
class Turn extends Node:
	func _process(delta: float) -> void:
		get_parent().rotation.y += delta * 0.5


## Quench: a ladleful of metal with her glass spinning around it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var blob := SphereMesh.new()
	blob.radius = w * 0.46
	blob.height = w * 0.82
	blob.radial_segments = 16
	blob.rings = 8
	MoltenFx.pour(node, blob, 60.0, {"crusty": 0.30, "crusted": 0.30, "glow": 2.0})
	var spin := AbilityFx.Spin.new()
	spin.axis = Vector3.BACK
	spin.rate = 9.0
	node.add_child(spin)
	var shards := []
	for i in 4:
		var a := TAU * i / 4.0
		var out := Vector3(cos(a), sin(a), 0)
		var way := Basis(out.cross(Vector3.FORWARD), 0.35) * Basis(Vector3.RIGHT, -PI / 2.0)
		shards.append([Transform3D(way * Basis.from_scale(Vector3(w * 0.26, w * 1.15, w * 0.26)), out * w * 0.62 + Vector3(0, 0, w * 0.3)), 0.0])
	_glass(spin, shards, 60.0)
	var back := Vector3.BACK
	FlameFx.light(node, METAL, [[Vector3.ZERO, w * 1.4, w * 2.8, 0.0, back], [Vector3(w * 0.2, 0, 0), w * 0.9, w * 2.0, 0.0, back],
		[Vector3(-w * 0.2, 0, 0), w * 0.9, w * 2.2, 0.0, back]], 60.0)
	node.add_child(Spill.new())


## Drops of metal the shot spills on its way, each going out in a puff.
class Spill extends SkinKit.Trail:
	const STEP := 0.95
	var _last := Vector3.INF
	var _team := -1

	func _ready() -> void:
		var n := get_parent()
		while n != null and not "team" in n:
			n = n.get_parent()
		if n != null:
			_team = n.team

	func _advance(_delta: float) -> void:
		var here := Vector3(global_position.x, 0, global_position.z)
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() < STEP:
			return
		_last = here
		if not is_visible_in_tree() or (_team >= 0 and not Game.viewer_sees_landing(_team, here - way * 0.5)):
			return
		var root := AbilityFx.spawn_root(here - way * 0.5, 1.0)
		if root == null:
			return
		MoltenFx.drops(root, 5, Vector3(0, 0.7, 0), 0.12, 0.8, 0.8, 0.17, 0.85, 0.0, way.normalized() * 2.0)
		PuffFx.burst(root, STEAM, STEAM_LIT, PuffFx.ring(3, 0.2, 0.45, 0.3, 0.9, 0.25), 0.55, 0.35)


## Metal meets cold: it hisses, and glass closes on their feet.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "quench":
		return
	var floor_ := Node3D.new()
	root.add_child(floor_)
	floor_.position.y = -1.0 * sc
	PuffFx.burst(floor_, STEAM, STEAM_LIT, PuffFx.ring(10, 0.5 * sc, 0.85, 1.6, 1.4), 0.9, 0.55)
	MoltenFx.drops(floor_, 14, Vector3(0, 0.9 * sc, 0), 0.25, 3.0, 3.0, 0.13, 0.9)
	_glass(floor_, RiseFx.ring(8, 0.72 * sc, Vector3(0.28, 0.62, 0.28) * sc, 0.35, 0.04), 0.95)


## Crucible: a mold no one can dash out of. Metal runs in a channel around it
## and her glass stands guard in the metal for as long as the field holds.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var last := maxf(field.ability.duration, 0.4)
	var from: float = maxf(field.ability.delay, 0.0)
	var edge := r * 0.80
	MoltenFx.pour(zone, null, last, {"r_from": 0.8, "r_to": edge, "roll": 0.28, "tall": 0.24, "wide": 0.46, "curl": 0.0,
		"crusty": 0.34, "crusted": 0.5, "glow": 1.7, "sink": 0.93})
	_glass(zone, RiseFx.ring(12, edge, Vector3(0.42, 1.25, 0.42), 0.16, from + 0.18, 0.4), maxf(last - 0.2, 0.3))
	StrandFx.up(zone, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3(edge, 1, edge)), Vector3(0, 0.62, 0)), from + 0.3, 0.16]],
			last - 0.3, {"beads": 9.0, "bead_speed": 0.8, "wriggle": 0.03})
	var bubble := Bubbles.new()
	bubble.left = last - 0.5
	bubble.r = edge
	zone.add_child(bubble)


## Now and then the channel spits.
class Bubbles extends Node3D:
	var left := 3.0
	var r := 3.0
	var _wait := 0.6
	var _n := 0

	func _process(delta: float) -> void:
		left -= delta
		_wait -= delta
		if left <= 0.0 or _wait > 0.0:
			return
		_wait = 0.38
		if not is_visible_in_tree():
			return
		_n += 1
		var a := _n * 2.4
		var at := AbilityFx.spawn_root(global_position + Vector3(cos(a), 0, sin(a)) * r, 1.0)
		if at == null:
			return
		MoltenFx.drops(at, 6, Vector3(0, 0.15, 0), 0.08, 0.7, 4.0, 0.11, 0.9)
		FlameFx.light(at, METAL, [[Vector3.ZERO, 0.6, 0.85, 0.0]], 0.5)
