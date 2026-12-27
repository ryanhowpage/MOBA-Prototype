extends FxKit
## Bloom's effects: a garden that comes up through the deck. Flowers open
## around whoever is healed, bark closes over whoever is shielded, puffballs
## smoke out a lane, and Verdant Ring brings up the whole bed.

const STEM := Color("3E5A1C")
const LEAF := Color("B4E04E")
const PINK := Color("B5307A")
const BLUSH := Color("FFA8D6")
const POLLEN := Color("FFF08A")
const WOOD := Color("4B3423")
const SAPWOOD := Color("B8915C")
const CAP := Color("E07AC0")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/bloom.gdshader")
	grounds = ["pollen", "graft", "spores", "heartwood", "verdant"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"graft":
			_leaves(root, 7, 0.55 * sc, 0.8 * sc, 0.7)
			_pollen(root, 0.5 * sc, 10)
		"spores":
			_leaves(root, 6, 0.55 * sc, 0.6 * sc, 0.6)
			_gas(root, PuffFx.ring(6, 0.5 * sc, 0.7 * sc, 1.2, 0.6), 0.7, 0.5)
		"heartwood":
			GrowFx.up(root, GrowFx.vine(), WOOD, LEAF, GrowFx.ring(7, 0.6 * sc, Vector3.ONE * 0.95 * sc, 0.2), 0.7, {"glow": 0.4})
			_leaves(root, 5, 0.7 * sc, 0.5 * sc, 0.6)
		"verdant":
			# Bloom stands in the heart of a lotus as tall as they are.
			_leaves(root, 8, 1.15 * sc, 1.25 * sc, 1.35, 1.25)
			_petals(root, GrowFx.ring(9, 0.85 * sc, Vector3.ONE * 1.5 * sc, 1.05, 0.05, 0.08)
				+ GrowFx.ring(7, 0.6 * sc, Vector3.ONE * 1.25 * sc, 0.62, 0.12, 0.08, 0.3), 1.3)
			_pollen(root, 1.0 * sc, 26, 2.6)
			GrowFx.shine(root, POLLEN, 2.0 * sc, 1.3, 0.55)
		_:
			_petals(root, GrowFx.ring(6, 0.5 * sc, Vector3.ONE * 0.6 * sc, 1.0, 0.0, 0.1), 0.7)


## Verdant Ring: beds of flowers come up in a wave, out to as far as it heals.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "verdant":
		return
	var a = AbilityFx._ability_of(u, "R")
	var r := float(ev.get("ally_radius", a.ally_radius if a != null and a.ally_radius > 0.0 else 8.0))
	var beds := []
	var grass := []
	for i in 22:
		var far := sqrt((i + 3.5) / 25.0) * r * 0.94
		var turn := i * 2.39996
		var at := Vector3(sin(turn), 0, cos(turn)) * far
		var wait := 0.05 + 0.4 * far / r
		beds += GrowFx.flower(at, 0.34 + 0.2 * RiseFx.odd(i), 5, 0.95, wait, turn)
		for k in 2:
			var way := Basis(Vector3.UP, turn + 2.2 * k + 0.8)
			grass.append([Transform3D(way * Basis.from_scale(Vector3.ONE * (0.4 + 0.25 * RiseFx.odd(i + k * 9))), at + way.z * 0.12), wait, 0.7])
	_petals(root, beds, 1.0)
	GrowFx.up(root, GrowFx.leaf(), STEM, LEAF, grass, 1.0, {"soft": true, "veins": 0.6, "glow": 0.6})
	var ring := StrandFx.up(root, StrandFx.hoop(), ["5C8A1E", LEAF, POLLEN],
		[[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.25, 0)), 0.0, 0.3]], 0.7, {"swell": Vector2(0.1, 1.0), "wisp": 0.6, "taper": 0.0})
	ring.tall = 0.3


## What reaches an ally: a graft with a flower, a coat of bark, or the bed.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match rec.ground:
		"heartwood":
			_weave(root, sc)
			_tie(src, u, 0.55, [WOOD, SAPWOOD, LEAF])
		"graft":
			_petals(root, GrowFx.ring(8, 0.72 * sc, Vector3.ONE * 0.95 * sc, 1.0, 0.1, 0.1), 1.15)
			_leaves(root, 6, 0.9 * sc, 0.8 * sc, 1.2, 1.2)
			_pollen(root, 0.7 * sc, 18, 2.0)
			GrowFx.shine(root, BLUSH, 1.3 * sc, 1.1)
			_tie(src, u, 0.7, [STEM, Color("8DB83A"), POLLEN])
		"verdant":
			_petals(root, GrowFx.ring(7, 0.7 * sc, Vector3.ONE * 0.8 * sc, 1.0, 0.15, 0.1), 1.3)
			_pollen(root, 0.6 * sc, 18, 2.2)
			GrowFx.shine(root, BLUSH, 1.1 * sc, 1.2, 0.4)
		"spores":
			pass
		_:
			# Pollinate reaching one ally: small, it goes off all the time.
			_petals(root, GrowFx.ring(5, 0.62 * sc, Vector3.ONE * 0.42 * sc, 1.05, 0.0, 0.1), 0.8)
			_pollen(root, 0.5 * sc, 8, 1.4)
	return true


## Pollinate going off where it touched someone: a puff of pollen, and seeds
## drifting out as far as it heals.
func pollinate(root: Node3D, r: float) -> void:
	PuffFx.burst(root, Color("A8963A"), Color("FFF6B8"), PuffFx.ring(7, 0.35, 0.65, 1.6, 0.9), 0.75, 0.4, {"glow": 0.35, "dense": 0.1})
	AbilityFx.particles(root, {"tex": "petal", "col": BLUSH, "pos": Vector3(0, 0.7, 0), "amount": 12, "life": 1.1, "speed": r * 0.9,
		"dir": Vector3.UP, "spread": 80.0, "damping": r * 0.7, "gravity": Vector3(0, -0.8, 0), "size": 0.17, "spin": true, "once": true})
	_pollen(root, 0.6, 14, 1.6)
	StrandFx.up(root, StrandFx.hoop(), ["6B7A1E", "D8E86A", "FFF8C8"],
		[[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), 0.0, 0.16]], 0.7,
		{"swell": Vector2(0.1, 1.0), "wisp": 0.8, "taper": 0.0, "strength": 0.6})


## Spore Cloud: puffballs swell up around the rim and smoke out the middle.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	if field.ability == null:
		return
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	GrowFx.up(zone, GrowFx.mushroom(), Color("EFE6CF"), CAP, GrowFx.ring(9, r * 0.8, Vector3.ONE * 0.62, 0.12, 0.0, 0.7)
		+ GrowFx.ring(4, r * 0.42, Vector3.ONE * 0.42, 0.1, 0.1, 0.7, 0.5), from + last, {"glow": 0.7, "sprout": maxf(from, 0.15), "sway": 0.06, "heart": Color(LEAF, 0.8)})
	# New puffs keep coming for as long as it stands; each hangs and thins.
	var puffs := []
	var waves := maxi(1, ceili(last / 0.75))
	for w in waves:
		for p: Array in PuffFx.disc(9, r * 0.74, 1.35, 0.35, from + w * last / waves):
			p[0] += Vector3(0, 0.12, 0)
			puffs.append(p)
	_gas(zone, puffs, minf(1.7, last), 0.62, {"rise": 0.22, "drag": 0.8, "grow": 1.35})
	var motes := {"tex": "dot", "col": Color(LEAF, 0.9), "ring": [0.1, r * 0.85], "pos": Vector3(0, 0.3, 0), "amount": 22, "life": 1.4,
		"speed": 0.8, "dir": Vector3.UP, "spread": 25.0, "size": 0.09}
	AbilityFx.particles(zone, motes)


# ----------------------------------------------------------------- pieces

func _petals(root: Node3D, pieces: Array, life: float) -> void:
	GrowFx.up(root, GrowFx.petal(), PINK, BLUSH, pieces, life, {"soft": true, "glow": 0.9, "veins": 0.4, "shut": -0.12, "open_time": 0.4, "heart": Color(POLLEN, 0.9)})


func _leaves(root: Node3D, count: int, r: float, tall: float, life: float, open := 1.0) -> void:
	GrowFx.up(root, GrowFx.leaf(), STEM, LEAF, GrowFx.ring(count, r, Vector3.ONE * tall, open), life, {"soft": true, "veins": 0.8, "glow": 0.6})


func _gas(root: Node3D, puffs: Array, life: float, thick: float, look := {}) -> void:
	look["glow"] = 0.4
	look["dense"] = 0.12
	PuffFx.burst(root, Color("5E7A22"), Color("DDF07A"), puffs, life, thick, look)


## Strips of bark come up wide open and close around the body, a second layer
## over the gaps of the first, tied by a vine.
func _weave(root: Node3D, sc: float) -> void:
	var look := {"glow": 0.3, "veins": 0.7, "rough": 0.9, "shut": 0.95, "open_time": 0.28, "sway": 0.0, "bands": 0.0}
	GrowFx.up(root, GrowFx.bark(), WOOD, SAPWOOD, GrowFx.ring(6, 0.82 * sc, Vector3(1.5, 1.45, 1.1) * sc, -0.10, 0.0, 0.12), 1.35, look)
	GrowFx.up(root, GrowFx.bark(), WOOD.lightened(0.08), LEAF.lerp(SAPWOOD, 0.45), GrowFx.ring(6, 0.92 * sc, Vector3(1.2, 0.95, 1.1) * sc, 0.0, 0.1, 0.12, PI / 6.0), 1.3, look)
	_leaves(root, 7, 0.95 * sc, 0.5 * sc, 1.3, 1.1)
	GrowFx.shine(root, LEAF, 1.2 * sc, 1.3, 0.4)
	StrandFx.up(root, StrandFx.helix(1.6, 0.85), ["2E4214", "86AE38", "E2F59A"],
		[[Transform3D(Basis.from_scale(Vector3(1.0, 1.5, 1.0) * sc), Vector3(0, 0.1, 0)), 0.12, 0.12 * sc]], 1.2, {"braid": 30.0, "draw_time": 0.35})


func _pollen(root: Node3D, r: float, amount: int, speed := 1.4) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.3, 1.2, 0.6, 1.0), "ring": [0.0, r], "pos": Vector3(0, 0.25, 0), "amount": amount, "life": 1.0,
		"speed": speed, "dir": Vector3.UP, "spread": 28.0, "damping": 1.2, "size": 0.1, "once": true}).explosiveness = 0.7


## A living vine from Bloom to the ally.
func _tie(src, u, life: float, rope: Array) -> void:
	if AbilityFx._ok(src) and src != u:
		var c := StrandFx.cord(src, u, life, ["55701A", "C8E860", "FFFBD0"], rope, 0.32)
		if c != null:
			c.sag = 0.35


## Basic attack: a blossom that spins off her fingers and sheds petals.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	var spin := HandShots.spinner(node, 10.0)
	var face := Node3D.new()
	face.basis = HandShots.FORE
	spin.add_child(face)
	_petals(face, GrowFx.flower(Vector3(0, -0.02, 0), 0.44, 6, 1.3), HandShots.FLIGHT)
	node.add_child(AbilityFx.sprite(Color(1.4, 1.3, 0.7), 0.2, "dot", Vector3(0, 0, 0.12)))
	HandShots.threads(node, [STEM.to_html(), LEAF.to_html(), "F4FFD0"], 2, 0.05, 1.0, 0.13, {"wriggle": 0.09, "wriggle_size": 2.0})
	AbilityFx.particles(node, {"tex": "petal", "col": Color(BLUSH, 0.95), "sphere": 0.1, "amount": 9, "life": 0.5, "speed": 0.5, "spread": 180.0, "size": 0.13,
		"spin": true, "add": false, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, [PINK.to_html(), BLUSH.to_html(), "FFFFFF"], 0.28)
	AbilityFx.particles(f, {"tex": "petal", "col": Color(BLUSH, 0.95), "sphere": 0.06, "amount": 7, "life": 0.45, "speed": 2.0, "dir": Vector3.BACK, "spread": 60.0,
		"size": 0.13, "spin": true, "add": false, "once": true})


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	var face := Node3D.new()
	face.basis = Basis(Vector3.RIGHT, -0.9)
	root.add_child(face)
	_petals(face, GrowFx.flower(Vector3.ZERO, 0.42, 7, 1.25), 0.45)
	AbilityFx.particles(root, {"tex": "petal", "col": Color(BLUSH, 0.95), "sphere": 0.15, "amount": 9, "life": 0.6, "speed": 2.4, "spread": 180.0, "gravity": Vector3(0, -3, 0),
		"size": 0.15, "spin": true, "add": false, "once": true})
	_pollen(root, 0.25, 12, 1.8)
