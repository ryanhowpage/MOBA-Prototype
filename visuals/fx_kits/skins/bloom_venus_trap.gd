extends "res://visuals/fx_kits/bloom.gd"
## Venus Trap (Bloom): a garden that bites. Pink leaf mouths spring up wherever
## Bloom works, glowing sap runs up whoever is healed, and Verdant Ring brings
## up a whole bed of traps that open and snap in a wave.

const Wild := preload("res://visuals/wild_shapes.gd")
const SAP := ["7A7A10", "E2F25A", "FFFFE4"]
const MOUTH := ["A02070", "FF86CC", "FFF0FA"]
const SOIL := [Color("4E3A28"), Color("A88A62")]
const HAZE := [Color("8A4A78"), Color("FFC4E4")]


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


static func _drops(root: Node3D, at: Vector3, count: int, out := 2.4, up := 3.0) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.35, 1.45, 0.5), "pos": at, "sphere": 0.15, "amount": count, "life": 0.7, "speed": (out + up) * 0.5,
		"dir": Vector3.UP, "spread": 65.0, "gravity": Vector3(0, -9, 0), "size": 0.12, "once": true})


## Sap climbing in a spiral, drop after drop.
static func _sap(root: Node3D, r: float, tall: float, life: float, delay := 0.0) -> void:
	StrandFx.up(root, StrandFx.helix(1.4, 0.7), SAP, [[Transform3D(Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.05, 0)), delay, 0.16], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.05, 0)), delay + 0.06, 0.16]],
		life, {"beads": 5.0, "bead_speed": 1.6, "draw_time": 0.3})


static func _soil(root: Node3D, count: int, r: float, size: float) -> void:
	PuffFx.burst(root, SOIL[0], SOIL[1], PuffFx.ring(count, r, size, 1.3, 0.4), 0.55, 0.4)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"graft":
			Wild.bite(root, Wild.ring(4, 0.72 * sc, Vector3.ONE * 0.46 * sc, 0.45), 0.75, 0.3)
			_drops(root, Vector3(0, 0.5, 0), 12)
			_soil(root, 6, 0.6 * sc, 0.45)
		"spores":
			Wild.bite(root, Wild.ring(3, 0.65 * sc, Vector3.ONE * 0.4 * sc, 0.5), 0.65, 0.22)
			PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(7, 0.5 * sc, 0.6 * sc, 1.4, 0.7), 0.7, 0.45, {"glow": 0.3})
		"heartwood":
			Wild.stand(root, Wild.leaf_mesh(), Wild.ring(9, 0.6 * sc, Vector3.ONE * 0.85 * sc, 0.75), 0.75)
			_soil(root, 8, 0.7 * sc, 0.5)
		"verdant":
			# Two great lobes open behind Bloom like the ones on the backpack.
			Wild.bite(root, [[Transform3D(Basis.from_scale(Vector3.ONE * 2.1 * sc), Vector3(0, 0, -0.7) * sc), 0.0]], 1.3, 9.0, 0.0, false)
			Wild.stand(root, Wild.leaf_mesh(), Wild.ring(11, 0.95 * sc, Vector3.ONE * 1.05 * sc, 1.0), 1.3)
			_sap(root, 0.9 * sc, 2.4 * sc, 1.0)
			_drops(root, Vector3(0, 1.0, 0), 26, 3.0, 5.0)
			_soil(root, 11, 0.9 * sc, 0.8)
		_:
			Wild.bite(root, Wild.ring(3, 0.55 * sc, Vector3.ONE * 0.3 * sc, 0.5), 0.6, 0.24)


## Verdant Ring: traps come up in a wave as far out as it heals, and snap in
## the order they came.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_own()
	if rec.ground != "verdant":
		return
	var a = AbilityFx._ability_of(u, "R")
	var r := float(ev.get("ally_radius", a.ally_radius if a != null and a.ally_radius > 0.0 else 8.0))
	var traps := []
	var leaves := []
	for i in 20:
		var far := sqrt((i + 3.5) / 23.0) * r * 0.93
		var turn := i * 2.39996
		var at := Vector3(sin(turn), 0, cos(turn)) * far
		var wait := 0.05 + 0.4 * far / r
		traps.append([Transform3D(Basis(Vector3.UP, 0.7 * sin(turn * 3.0)) * Basis.from_scale(Vector3.ONE * (0.5 + 0.3 * RiseFx.odd(i))), at + Vector3(0, 0.05, 0)), wait])
		for k in 3:
			leaves.append([Transform3D(Basis(Vector3.UP, turn + 2.1 * k) * Basis(Vector3.RIGHT, 1.1) * Basis.from_scale(Vector3.ONE * (0.5 + 0.2 * RiseFx.odd(i + k * 9))), at), wait])
	Wild.bite(root, traps, 1.25, 0.34)
	Wild.stand(root, Wild.leaf_mesh(), leaves, 1.2)
	for k in 2:
		var ring := StrandFx.up(root, StrandFx.hoop(), [SAP, MOUTH][k],
			[[Transform3D(Basis.from_scale(Vector3(r, 1, r) * (1.0 - 0.12 * k)), Vector3(0, 0.2 + 0.1 * k, 0)), 0.07 * k, 0.28]], 0.7, {"swell": Vector2(0.1, 1.0), "wisp": 0.5, "taper": 0.0})
		ring.tall = 0.3


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	_own()
	match rec.ground:
		"graft":
			Wild.bite(root, Wild.ring(5, 0.85 * sc, Vector3.ONE * 0.5 * sc, 0.55, 0.08), 1.1, 0.4)
			_sap(root, 0.6 * sc, 1.9 * sc, 1.0, 0.1)
			_drops(root, Vector3(0, 1.2, 0) * sc, 14, 2.0, 2.0)
			GrowFx.shine(root, Color(SAP[1]), 1.3 * sc, 1.1)
			_tie(src, u, 0.7, [Color("3A5A22"), Color("8CB440"), Color("FF9AD4")])
		"verdant":
			Wild.bite(root, Wild.ring(4, 0.8 * sc, Vector3.ONE * 0.6 * sc, 0.5, 0.12), 1.2, 0.45)
			_sap(root, 0.7 * sc, 2.0 * sc, 1.1, 0.1)
			GrowFx.shine(root, Color(SAP[1]), 1.2 * sc, 1.2, 0.4)
		"spores":
			pass
		_:
			Wild.stand(root, Wild.leaf_mesh("pink"), Wild.ring(5, 0.5 * sc, Vector3.ONE * 0.34 * sc, 0.95), 0.7)
			_drops(root, Vector3(0, 0.6, 0) * sc, 7, 1.4, 2.0)
	return true


## The bud is a small trap that waits with its jaws shut.
func _shut_bud(root: Node3D, size: float, life: float, _rec: Dictionary) -> void:
	_own()
	Wild.bite(root, [[Transform3D(Basis.from_scale(Vector3.ONE * size * 1.1), Vector3.ZERO), 0.0]], life, 0.2)
	Wild.stand(root, Wild.leaf_mesh(), Wild.ring(5, 0.12, Vector3.ONE * size * 0.6, 0.9), life)


## A hedge of traps on thorny stems, chewing at whatever flies in.
func _hedge_body(root: Node3D, half: float, life: float, _rec: Dictionary) -> void:
	_own()
	var rows := _hedge_rows(half)
	GrowFx.up(root, GrowFx.vine(), Color("3A5A22"), Color("8CB440"), rows[0], life, {"glow": 0.3, "rough": 0.9})
	GrowFx.up(root, GrowFx.leaf(), Color("2F6A24"), Color("A8D848"), rows[1], life, {"veins": 0.8, "glow": 0.3, "sway": 0.05})
	var traps := []
	for i in 7:
		traps.append([Transform3D(Basis(Vector3.UP, PI * (i % 2)) * Basis.from_scale(Vector3.ONE * (0.5 + 0.12 * RiseFx.odd(i))), Vector3(lerpf(-half + 0.3, half - 0.3, i / 6.0), 0.62 + 0.2 * RiseFx.odd(i * 3), 0.12 * (i % 2 * 2 - 1))), 0.05 * i])
	Wild.bite(root, traps, life, 0.35, 0.6)


## A bed of traps, opening and shutting for as long as it stands.
func _bed(root: Node3D, r: float, heart: float, life: float, _rec: Dictionary) -> void:
	_own()
	var traps := []
	var leaves := []
	for i in 18:
		var far := lerpf(heart + 0.5, r * 0.93, sqrt((i + 0.5) / 18.0))
		var turn := i * 2.39996
		var at := Vector3(sin(turn), 0, cos(turn)) * far
		traps.append([Transform3D(Basis(Vector3.UP, 0.7 * sin(turn * 3.0)) * Basis.from_scale(Vector3.ONE * (0.42 + 0.2 * RiseFx.odd(i))), at + Vector3(0, 0.05, 0)), 0.35 * far / r])
		for k in 3:
			leaves.append([Transform3D(Basis(Vector3.UP, turn + 2.1 * k) * Basis(Vector3.RIGHT, 1.1) * Basis.from_scale(Vector3.ONE * (0.42 + 0.2 * RiseFx.odd(i + k * 9))), at), 0.35 * far / r])
	Wild.bite(root, traps, life, 0.4, 0.75)
	Wild.stand(root, Wild.leaf_mesh(), leaves, life)


func pollinate(root: Node3D, r: float) -> void:
	_own()
	Wild.bite(root, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.55), Vector3(0, 0.05, 0.1)), 0.0]], 0.7, 0.2)
	PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(7, 0.35, 0.6, 1.6, 0.9), 0.7, 0.36, {"glow": 0.35, "dense": 0.1})
	_drops(root, Vector3(0, 0.6, 0), 18, r * 0.7, 3.2)
	StrandFx.up(root, StrandFx.hoop(), SAP, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), 0.0, 0.16]], 0.7,
		{"swell": Vector2(0.1, 1.0), "wisp": 0.8, "taper": 0.0, "strength": 0.6})


## Spore Cloud: a ring of traps that keep chewing, breathing pink haze.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	_own()
	if field.ability == null:
		return
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	Wild.bite(zone, Wild.ring(8, r * 0.8, Vector3.ONE * 0.62, 0.35, 0.0, 0.2, 0.2), from + last, maxf(from, 0.3), 0.75)
	Wild.stand(zone, Wild.leaf_mesh(), Wild.ring(14, r * 0.84, Vector3.ONE * 0.5, 1.15), from + last)
	var puffs := []
	var waves := maxi(1, ceili(last / 0.75))
	for w in waves:
		for p: Array in PuffFx.disc(9, r * 0.72, 1.3, 0.35, from + w * last / waves):
			p[0] += Vector3(0, 0.12, 0)
			puffs.append(p)
	PuffFx.burst(zone, HAZE[0], HAZE[1], puffs, minf(1.7, last), 0.5, {"rise": 0.22, "drag": 0.8, "grow": 1.35, "glow": 0.35, "dense": 0.12})
	AbilityFx.particles(zone, {"tex": "dot", "col": Color(1.3, 1.4, 0.5), "ring": [0.1, r * 0.85], "pos": Vector3(0, 0.3, 0), "amount": 22, "life": 1.4,
		"speed": 0.8, "dir": Vector3.UP, "spread": 25.0, "size": 0.09})


## Basic attack: a little trap that flies jaws first, biting as it goes.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	_own()
	var face := Node3D.new()
	face.basis = HandShots.FORE
	node.add_child(face)
	Wild.bite(face, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.42), Vector3(0, -0.1, 0)), -0.2]], HandShots.FLIGHT, 0.2, 0.22)
	HandShots.threads(node, [Color("3A5A22").to_html(), "8CB440", "E2F25A"], 2, 0.04, 1.0, 0.13, {"wriggle": 0.09, "wriggle_size": 2.0})
	AbilityFx.particles(node, {"tex": "dot", "col": Color(1.3, 1.4, 0.5), "sphere": 0.06, "amount": 10, "life": 0.45, "speed": 0.4, "spread": 180.0, "size": 0.09, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	_own()
	HandShots.hoop(f, MOUTH, 0.28)
	_drops(f, Vector3.ZERO, 6, 1.5, 1.5)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_own()
	Wild.bite(root, [[Transform3D(Basis(Vector3.RIGHT, -0.3) * Basis.from_scale(Vector3.ONE * 0.62), Vector3(0, -0.3, 0)), 0.0]], 0.45, 0.1)
	_drops(root, Vector3.ZERO, 12)
	HandShots.burst(root, MOUTH, 5, 0.5, 0.12, 0.2, -1.0)


# --------------------------------------------------------- leaving and dying

## The great trap has shut over Bloom and lifted off (the model's own recall):
## its leaves, pink petals and sap come down from where it was.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	_soil(root, 14, 0.7 * sc, 0.9)
	Wild.scatter(root, Wild.leaf_mesh(), 12, Vector3(0, 1.2, 0) * sc, 1.8, 2.4, 0.34 * sc, 1.1)
	Wild.fall(root, Wild.leaf_mesh("pink"), 8, 0.7 * sc, 2.0 * sc, 1.3, 0.26 * sc, 0.4)
	_drops(root, Vector3(0, 1.0, 0) * sc, 18, 2.0, 3.0)
	StrandFx.up(root, StrandFx.hoop(), SAP, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.15 * sc), Vector3(0, 0.08, 0)), 0.0, 0.24]], 1.1, {"swell": Vector2(1.2, 0.5), "taper": 0.0, "wisp": 0.4})
	return true


## The wilted leaves let go. Once Bloom is gone the new shoot (the model's own)
## stays, settles on the deck with its jaws open, tastes the air and shuts.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	var body := Wild.body(root)
	Wild.fall(root, Wild.leaf_mesh("amber"), 9, 0.7 * sc, 1.7 * sc, 1.5, 0.28 * sc, 0.35)
	MomentKit.later(root, Wild.SETTLED, func() -> void:
		_own()
		_soil(root, 8, 0.4 * sc, 0.5))
	MomentKit.later(root, Wild.GONE, func() -> void:
		_own()
		var from := Wild.lies(root, body, func(m) -> Node3D: return m.props["shoot"], Transform3D(Basis.from_scale(Vector3.ONE * 1.42 * sc), Vector3(0, 0.24, 0.2) * sc))
		var life := 1.1
		var at := func(t: float) -> Transform3D:
			var x := from
			x.origin.y = lerpf(from.origin.y, 0.02, smoothstep(0.0, 0.25, t))
			return x.scaled_local(Vector3.ONE * clampf((life - t) / 0.25, 0.001, 1.0))
		var stalk := PropFx.made("wild_shoot_foot", func(st: SurfaceTool) -> void: preload("res://visuals/skin_props/bloom_venus_trap.gd")._foot(st, false))
		PropFx.play(root, stalk, 1, life, 1.5, func(_i: int, t: float) -> Transform3D: return at.call(t))
		for side: float in [1.0, -1.0]:
			var jaw := PropFx.made("wild_shoot_%d" % side, func(st: SurfaceTool) -> void: Wild.trap_half(st, side, 0.13, 0.1625))
			PropFx.play(root, jaw, 1, life, 1.5, func(_i: int, t: float) -> Transform3D:
				return at.call(t) * Transform3D(Basis(Vector3.BACK, -side * 0.97 * (1.0 - smoothstep(0.55, 0.63, t))), Vector3(0, 0.17, 0)))
		_drops(root, Vector3(0, 0.2, 0), 10, 1.2, 2.0)
		StrandFx.up(root, StrandFx.hoop(), SAP, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3(0, 0.08, 0)), 0.0, 0.16]], 0.9, {"swell": Vector2(0.2, 1.0), "taper": 0.0}))
	return true
