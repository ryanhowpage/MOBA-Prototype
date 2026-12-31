extends "res://visuals/fx_kits/crucible.gd"
## Forge God: poured gold, dark iron plates and hammer rings. Every ability is
## struck: rings roll out from the blow, gold runs in the cracks, and with each
## form more iron comes up out of the ground.

const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const GOLD := ["C07A10", "FFBE3C", "FFF4C8"]
const SPARK := Color(1.9, 1.25, 0.45)
const DARK := Color("33302F")
const TRIM := Color("FFBE3C")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/crucible_forge_god.gdshader")


static func _hammer() -> ArrayMesh:
	return E.hammer("forge", "3C393A", "FFBE3C", "5A3E28")


## Gold runs yellower and cleaner than her usual slag.
static func _wave(root: Node3D, from: float, to: float, tall: float, life: float) -> void:
	var w := MoltenFx.wave(root, from, to, tall, life)
	w.mat.set_shader_parameter("body", Color("FFA824"))
	w.mat.set_shader_parameter("hot", Color("FFE896"))


static func _plates(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.plate(), DARK, TRIM, pieces, life, 1.1, 0.84)


## Blocks of iron like the foot of an anvil.
static func _blocks(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.slab(), DARK, TRIM, pieces, life, 0.9, 0.86)


static func _drops(root: Node3D, count: int, at: Vector3, out: float, up: float) -> void:
	MoltenFx.drops(root, count, at, 0.25, out, up, 0.12, 0.85)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := E.form(rec)
	match rec.ground:
		"ladle":
			E.sparks(root, SPARK, Vector3(0, 1.0, 0) * sc, 8 + 4 * f, 3.6)
			FlameFx.light(root, GOLD, FlameFx.ring(3 + f, 0.6 * sc, 0.55, 0.75 * sc), 0.4)
		"forge_ward":
			E.ring_out(root, GOLD, 1.5 * sc, f, 0.5)
			_drops(root, 8 + 2 * f, Vector3(0, 1.6 * sc, 0), 1.6, 2.6)
		"quench":
			E.ring_out(root, GOLD, 1.2 * sc, f, 0.4, 1.0 * sc)
			E.sparks(root, SPARK, Vector3(0, 1.0, 0) * sc, 10 + 4 * f, 4.2)
		"mold":
			# The hammer that made her comes down behind her, once.
			E.strike(root, _hammer(), Vector3(0, 0, -1.25) * sc, (1.5 + 0.35 * f) * sc, 2.6, 0.95)
			MomentKit.later(root, 0.1, func() -> void:
				E.ring_out(root, GOLD, (2.2 + 0.5 * f) * sc, 1 + f, 0.7)
				E.sparks(root, SPARK, Vector3(0, 0.3, -1.1) * sc, 20 + 6 * f, 6.0)
				FireRock.crack(root, E.star(6 + 2 * f, 0.4 * sc, (1.7 + 0.3 * f) * sc), 0.9, 0.2, GOLD)
				_wave(root, 0.4 * sc, 1.6 * sc, 0.6 * sc, 0.7))
		_:
			# Heat Sink: plates snap up around her and drink the heat.
			_plates(root, RiseFx.ring(5 + f, 0.98 * sc, Vector3(0.62, 0.85, 0.6) * sc, 0.1, 0.0, 0.0), 1.1)
			E.ring_out(root, GOLD, 1.6 * sc, f, 0.55, 0.15)
			_drops(root, 6, Vector3(0, 1.0 * sc, 0), 1.4, 2.4)


func metal() -> Array:
	return GOLD


## Ladle Sweep: iron blocks hold the gold in, more of them with each form, and
## later on the deck cracks along the middle.
func strip_dress(z: CrucibleKit.Strip, rec: Dictionary, life: float) -> void:
	var f := E.form(rec)
	_blocks(z, strip_row(z, 2 + f, Vector3(0.55, 0.3 + 0.1 * f, 0.3)), maxf(life - 0.1, 0.2))
	E.sparks(z, SPARK, z.dir * z.length() * 0.5 + Vector3(0, 0.3, 0), 10 + 5 * f, 5.0)
	if f > 1:
		var side := Vector3(z.dir.z, 0, -z.dir.x)
		var lines := []
		for i in 2 * f:
			var from := z.dir * z.length() * (i + 0.5) / (2.0 * f)
			lines.append([from, from + side * (1.0 if i % 2 == 0 else -1.0) * z.radius * 1.5, 0.04 * i])
		FireRock.crack(z, lines, maxf(life - 0.2, 0.3), 0.14, GOLD)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super.moment(what, ev, u, target, root, rec)
	E.ring_out(root, GOLD, 1.4, E.form(rec), 0.5, 0.3)
	E.sparks(root, SPARK, Vector3(0, 0.6, 0), 12, 4.5)


## An iron plate slams out at them.
func burst_pieces(root: Node3D, way: Vector3) -> void:
	_plates(root, [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3(1.3, 1.4, 1.0)), -way * 0.7), 0.0]], 0.5)


## Forge Ward: gold arcs over to the ally and sets around them as iron plates,
## one row, then two, then with a river of gold at their feet.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground != "forge_ward":
		return true
	var f := E.form(rec)
	if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
		var pour := AbilityFx.spawn_root(src.global_position, 1.3)
		if pour != null:
			var to: Vector3 = u.global_position - src.global_position
			var from := Vector3(0, 1.6, 0)
			var path := RibbonFx.arch(from, to + Vector3(0, 1.7 * sc, 0), 0.9 + 0.12 * to.length())
			var lines := []
			for i in f:
				lines.append(path.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0.12, 0.1) * i))
			RibbonFx.strands(pour, GOLD, lines, 0.7, 0.18, 0.08, 0.3)
	var life := 3.0
	if AbilityFx._ok(src) and src.get("abilities") is Dictionary and src.abilities.get("W") != null:
		life = maxf(src.abilities.W.duration, 0.6)
	_drops(root, 10 + 2 * f, Vector3(0, 1.7 * sc, 0), 1.6, 1.4)
	var ward := OrbitFx.wear(u, "ForgeWard", life, true)
	_plates(ward, RiseFx.ring(6, 1.0 * sc, Vector3(0.66, 0.78, 0.6) * sc, 0.16, 0.12, 0.0), life)
	if f > 1:
		OrbitFx.hang(ward, RiseFx.plate(), DARK, TRIM, OrbitFx.ring(5, 1.02 * sc, 1.15 * sc, Vector3(0.48, 0.5, 0.45) * sc, 0.25, 0.0), life,
			{"spin": -0.7, "enter": 0.2, "leave": 0.2, "from_r": 1.6, "from_y": 0.6, "to_r": 1.3, "to_y": -0.5, "bob": 0.0, "glow": 0.9, "trim": 0.8, "near": 0.6})
	if f > 2:
		MoltenFx.pour(ward, null, life, {"r_from": 0.5 * sc, "r_to": 1.25 * sc, "roll": 0.2, "tall": 0.14, "wide": 0.26, "curl": 0.0, "body": Color("FFA824"), "hot": Color("FFE896"),
			"crusty": 0.2, "crusted": 0.35, "glow": 1.6, "sink": 0.93})
	StrandFx.up(ward, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(1.08, 1, 1.08) * sc), Vector3(0, 0.1, 0)), 0.15, 0.14]], life - 0.15, {"taper": 0.0, "beads": 6.0, "bead_speed": 1.2})
	ward.add_child(Turn.new())
	return true


## Quench: an ingot straight from the mold, white hot, trailing gold.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := E.form(rec)
	PropFx.play(node, _ingot(), 1, 60.0, 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, t * 9.0) * Basis.from_scale(Vector3.ONE * w * 1.5), Vector3.ZERO), {"rough": 0.3, "metal": 0.4, "glow": 1.5})
	var back := Vector3.BACK
	FlameFx.light(node, GOLD, [[Vector3.ZERO, w * 1.2, w * 2.4, 0.0, back], [Vector3(w * 0.2, 0, 0), w * 0.8, w * 1.9, 0.0, back], [Vector3(-w * 0.2, 0, 0), w * 0.8, w * 1.8, 0.0, back]], 60.0)
	if f > 1:
		StrandFx.up(node, StrandFx.helix(2.0, 0.4), GOLD, [[Transform3D(RiftFx.turned(Vector3.FORWARD) * Basis.from_scale(Vector3(w * 0.8, 2.0, w * 0.8)), Vector3(0, 0, w * 0.3)), 0.0, w * 0.16]], 60.0)
	WakeFx.after(node, 1.0, func(root: Node3D, way: Vector3, _n: int) -> void:
		MoltenFx.drops(root, 3 + f, Vector3(0, 0.7, 0), 0.12, 0.8, 0.8, 0.15, 0.85, 0.0, way.normalized() * 1.8)
		if f == 3:
			FireRock.crack(root, [[-way * 0.6, way * 0.6, 0.0]], 0.6, 0.18, GOLD))


## The hammer meets it on the anvil: one blow, a ring, and iron shuts on their
## feet.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "quench":
		return
	var f := E.form(rec)
	var floor_ := Node3D.new()
	root.add_child(floor_)
	floor_.position.y = -1.0 * sc
	E.strike(floor_, _hammer(), Vector3(0, 0, -0.95) * sc, (0.9 + 0.25 * f) * sc, 1.8, 0.7, 0.0, 0.5)
	E.ring_out(floor_, GOLD, (1.3 + 0.2 * f) * sc, 1 + f, 0.55, 0.15, 0.08)
	E.sparks(floor_, SPARK, Vector3(0, 0.7, 0) * sc, 12 + 5 * f, 5.0)
	_plates(floor_, RiseFx.ring(5 + f, 0.78 * sc, Vector3(0.5, 0.5, 0.5) * sc, 0.2, 0.08, 0.0), 0.95)
	PuffFx.burst(floor_, STEAM, STEAM_LIT, PuffFx.ring(6, 0.5 * sc, 0.6, 1.4, 1.2), 0.7, 0.4)


## Crucible: the mold itself. Gold runs in the channel all the way round,
## blocks of iron hold it in, and the anvil in the middle keeps ringing.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var f := E.form(rec)
	var r: float = field.ability.radius
	var last := maxf(field.ability.duration, 0.4)
	var from: float = maxf(field.ability.delay, 0.0)
	var edge := r * 0.80
	MoltenFx.pour(zone, null, last, {"r_from": 0.8, "r_to": edge, "roll": 0.28, "tall": 0.22, "wide": 0.40 + 0.04 * f, "curl": 0.0, "body": Color("FFA824"), "hot": Color("FFE896"),
		"crusty": 0.30, "crusted": 0.45, "glow": 1.6, "sink": 0.93})
	_blocks(zone, RiseFx.ring(8 + 2 * f, edge, Vector3(0.8, 0.55 + 0.12 * f, 0.55), 0.10, from + 0.12, 0.25), maxf(last - 0.2, 0.3))
	if f > 1:
		FireRock.crack(zone, E.star(5 + 2 * f, 0.5, edge * 0.95, from + 0.2), last - 0.3, 0.16, GOLD)
	var rings := []
	for i in maxi(floori((last - from) / 0.8), 1):
		rings.append([Transform3D(Basis.from_scale(Vector3(edge, 1, edge)), Vector3(0, 0.12, 0)), from + 0.25 + 0.8 * i, 0.18])
	StrandFx.up(zone, StrandFx.hoop(), GOLD, rings, 0.75, {"swell": Vector2(0.1, 1.0), "taper": 0.0, "strength": 0.8})
	if f > 2:
		# Three small hammers work the rim in turn.
		PropFx.play(zone, _hammer(), 3, last, r + 3.0, func(i: int, t: float) -> Transform3D:
			var beat := fposmod(t * 0.9 - i / 3.0, 1.0)
			var a := TAU * (i + 0.5) / 3.0 + PI
			var up := 0.9 * smoothstep(0.15, 0.75, beat) * (1.0 - smoothstep(0.92, 1.0, beat))
			return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * PropFx.pop(t - from, last - from, 0.16)), Vector3(sin(a), 0, cos(a)) * edge + Vector3(0, 0.3 + up, 0)), {"rough": 0.4, "metal": 0.4})
	var spit := Spit.new()
	spit.left = last - 0.4
	spit.r = edge
	zone.add_child(spit)


## Now and then the channel spits gold.
class Spit extends Bubbles:
	func _process(delta: float) -> void:
		left -= delta
		_wait -= delta
		if left <= 0.0 or _wait > 0.0 or not is_visible_in_tree():
			return
		_wait = 0.42
		_n += 1
		var a := _n * 2.4
		var at := AbilityFx.spawn_root(global_position + Vector3(cos(a), 0, sin(a)) * r, 1.0)
		if at != null:
			E.sparks(at, SPARK, Vector3(0, 0.2, 0), 7, 3.6, Vector3.UP, 35.0)


## Basic attack: the hammer's face pushed into them, and one ring of the blow.
func swung(root: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := E.form(rec)
	var reach := clampf(gap - 0.4, 0.8, 1.8)
	var face := RiftFx.turned(Vector3.BACK)
	var rings := []
	for i in f:
		rings.append([Transform3D(face * Basis.from_scale(Vector3.ONE * (0.62 + 0.14 * i)), Vector3(0, 0, reach - 0.12 * i)), 0.04 * i, 0.17 - 0.03 * i])
	StrandFx.up(root, StrandFx.hoop(), GOLD, rings, 0.3, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	E.sparks(root, SPARK, Vector3(0, 0, reach), 8 + 4 * f, 4.2, Vector3(0, 0.6, 1), 60.0)
	if f > 1:
		MoltenFx.drops(root, 2 * f, Vector3(0, 0, reach), 0.1, 1.4, 1.6, 0.09, 0.6)
	return true


## A bar of gold one unit long toward +Z, its faces still white in the middle.
static func _ingot() -> ArrayMesh:
	return PropFx.made("fg_ingot", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3.ZERO, Vector3(0.52, 0.36, 1.0), PropFx.paint("FFB42E", 0.6), 0.72)
		PropFx.box(st, Vector3(0, 0.02, 0), Vector3(0.30, 0.37, 0.72), PropFx.paint("FFF0B4", 1.0), 0.8)
		for z: float in [-0.44, 0.44]:
			PropFx.box(st, Vector3(0, -0.02, z), Vector3(0.56, 0.36, 0.06), PropFx.paint("3C393A"), 0.72))


## The mold has been lifted away (the model's own recall): sand and drops fall
## from it, and the gold she stood in sets on the deck.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := E.form(rec)
	FireRock.crack(root, E.star(4 + f, 0.2, 1.3 * sc), 1.3, 0.2, GOLD)
	MoltenFx.drops(root, 12, Vector3(0, 1.8 * sc, 0), 0.4, 0.5, 0.2, 0.12, 1.0)
	PuffFx.burst(root, Color("3A3634"), Color("9A8C78"), PuffFx.ring(9, 0.8 * sc, 0.6 * sc, 0.9, 0.4), 0.9, 0.4)
	return true


## The floor cracks under the hammer she can't lift, dust goes up as she
## kneels, and when the handle has tipped over the gold in the cracks goes out.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := E.form(rec)
	MomentKit.later(root, 0.44, func() -> void:
		FireRock.crack(root, E.star(3 + f, 0.3 * sc, 1.0 * sc), 1.5, 0.14, GOLD)
		E.sparks(root, SPARK, Vector3(0, 0.15, 0), 8 + 2 * f, 2.6))
	MomentKit.later(root, 0.84, func() -> void:
		PuffFx.burst(root, STEAM, STEAM_LIT, PuffFx.ring(7, 0.7 * sc, 0.45 * sc, 0.5, 0.3), 0.7, 0.3))
	MomentKit.later(root, E.AFTER, func() -> void:
		FireRock.crack(root, E.star(5 + 2 * f, 0.4 * sc, 1.5 * sc), 1.1, 0.17, GOLD)
		MoltenFx.drops(root, 6 + 2 * f, Vector3(0, 0.4 * sc, 0), 0.4, 0.8, 0.8, 0.12, 0.9)
		PuffFx.burst(root, STEAM, STEAM_LIT, PuffFx.ring(9, 0.6 * sc, 0.7 * sc, 1.1, 0.7), 0.9, 0.4)
		E.ring_out(root, GOLD, 1.3 * sc, 1, 0.7, 0.12))
	return true
