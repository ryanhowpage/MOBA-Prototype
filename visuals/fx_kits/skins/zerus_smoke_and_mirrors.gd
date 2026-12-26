extends "res://visuals/fx_kits/zerus.gd"
## Smoke And Mirrors: violet smoke, white doves and playing cards. In
## Condensed Form the smoke is gone and the cards are what cuts. Every width,
## range and time is Zerus's own.

const Midnight := preload("res://visuals/fx_kits/skins/midnight.gd")
## Halo, body and heart of the stage light.
const LIGHTS := ["5A2CB4", "C08CFF", "FFF6FF"]
const SMOKE := [Color("2C1450"), Color("C49AF4")]
## Body, second paint and light of a dove.
const WHITE := ["E8E2F4", "FFFFFF", "D9B8FF"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/zerus_smoke_and_mirrors.gdshader")


static func _form(rec: Dictionary) -> int:
	return rec.get("skin_form", 1)


static func _hot(rec: Dictionary) -> bool:
	return rec.get("ground", "") in ["wick", "seep", "black_glass"]


## Cards stand up where the black glass did.
func glass(root: Node3D, pieces: Array, life: float) -> RiseFx.Pieces:
	var reach := 1.0
	for p: Array in pieces:
		reach = maxf(reach, (p[0] as Transform3D).origin.length() + (p[0] as Transform3D).basis.y.length() + float(p[1]))
	var last := 0.0
	for p: Array in pieces:
		last = maxf(last, p[1])
	PropFx.play(root, Midnight.card(), pieces.size(), life + last, reach, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - float(pieces[i][1]), life, 0.10, 0.16)
		if k <= 0.0:
			return PropFx.GONE
		var at: Transform3D = pieces[i][0]
		var up := at.basis.y
		var tall := up.length()
		var turn := at.basis.orthonormalized()
		# It flips over once on the way up.
		var flip := Basis(Vector3.UP, TAU * smoothstep(0.0, 0.25, t - float(pieces[i][1])))
		return Transform3D(turn * flip * Basis.from_scale(Vector3(1, 1, 1) * tall * 0.50 * k), at.origin + up * 0.40 * k), {"glow": 1.2})
	return null


func splinters(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, opts := {}) -> void:
	Midnight.throw(root, Midnight.card(), count, at, out, up, size * 1.1, opts.get("life", 0.9))


func dust(root: Node3D, puffs: Array, life: float, thick := 0.5, look := {}) -> void:
	PuffFx.burst(root, SMOKE[0], SMOKE[1], puffs, life, thick, {"glow": 0.15}.merged(look, true))


func wind(root: Node3D, r: float, at: Array, life: float, look := {}, width := 0.3, wait := 0.0) -> void:
	var rings := []
	for i in at.size():
		rings.append([Transform3D(Basis(Vector3.UP, 2.1 * i) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, at[i], 0)), wait * i, width * 0.8])
	StrandFx.up(root, StrandFx.hoop(), LIGHTS, rings, life, {"spin": 2.5, "wisp": 1.0, "taper": 0.0}.merged(look, true))


func _doves(root: Node3D, count: int, sc: float, low := 0.8) -> void:
	var runs := []
	for i in count:
		var a := TAU * (i + 0.4 * RiseFx.odd(i * 3)) / count + 0.5
		var way := Vector3(sin(a), 0, cos(a))
		runs.append([Vector3(0, low, 0) * sc, (way * 1.2 + Vector3(0, low + 0.7, 0)) * sc, (way.rotated(Vector3.UP, 0.8) * 2.0 + Vector3(0, 4.6, -0.8)) * sc, 0.05 * i, 0.9 + 0.3 * RiseFx.odd(i)])
	FlockFx.fly(root, Midnight.dove(), WHITE, runs, 0.6 * sc, {"flap": 1.4, "tail": 0.0, "strength": 0.2})


## A hand of cards that turns round him.
func _deck(root: Node3D, count: int, r: float, y: float, size: float, life: float, turn := 5.0) -> void:
	Midnight.ring(root, Midnight.card(), count, r, y, size, life, 0.015, turn)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	var f := _form(rec)
	if _hot(rec):
		_deck(root, 3 + 2 * f, 0.9 * sc, 1.1 * sc, 0.34 * sc, 0.45, 9.0)
		return
	match rec.ground:
		"shroud_mote", "dots", "cracks", "":
			return
		"phase":
			Midnight.one(root, Midnight.hat(), Vector3(0, 2.2, -0.1) * sc, Basis(Vector3.RIGHT, 0.12), 0.55 * sc, 0.8)
			_doves(root, 2 + 2 * f, sc)
		"dust_bank":
			_doves(root, f, sc, 1.2)
		_:
			_deck(root, 4 + 2 * f, 0.95 * sc, 1.0 * sc, 0.36 * sc, 0.6)
			if f >= 2:
				_doves(root, f - 1, sc, 1.2)


## The hat lands upside down where the smoke will be, and that is where it
## comes out of.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	if rec.ground != "dust_bank":
		return
	var from := Vector3(u.global_position.x, 0, u.global_position.z)
	var to := Vector3(ev.get("px", from.x), 0, ev.get("pz", from.z)) - from
	var spot := from + to.limit_length(float(ev.get("rng", 8.0)))
	if not Game.viewer_sees_landing(u.team, spot):
		return
	var there := AbilityFx.spawn_root(spot, 1.4)
	if there != null:
		Midnight.one(there, Midnight.hat(), Vector3(0, 0.62, 0), Basis(Vector3.RIGHT, PI), 0.6, 0.75, 0.0, 0.2)


## Dust Bank and Veil Ring stay Zerus's own fields of smoke. Cards stand in
## the ring, and doves cross the bank as it opens.
func field(root: Node3D, a: AbilityData, life: float, fresh: bool) -> void:
	super(root, a, life, fresh)
	if fresh and a.kind != "veil_ring":
		_doves(root, 4, 1.0, 0.4)


func drained(root: Node3D, r: float) -> void:
	Midnight.one(root, Midnight.hat(), Vector3(0, 0.05, 0), Basis.IDENTITY, clampf(r * 0.3, 0.5, 0.9), 0.7, 0.1)
	_doves(root, 3, 1.0, 0.8)


func changed(_u, root: Node3D, sc: float, into: String) -> void:
	if into == "shroud":
		_doves(root, 5, sc)
	else:
		_deck(root, 12, 1.0 * sc, 1.1 * sc, 0.4 * sc, 0.55, 10.0)


## A card in flight, spinning flat, with a rag of smoke behind it.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := _form(rec)
	PropFx.play(node, Midnight.card(), f, HandShots.FLIGHT, 1.5, func(i: int, t: float) -> Transform3D:
		var side := (i - (f - 1) * 0.5) * 0.24
		return Transform3D(Basis(Vector3.BACK, 0.5 * side) * Basis(Vector3.UP, t * 16.0 + i) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.4), Vector3(side, 0.0, -0.12 * absf(side))), {"glow": 1.4})
	HandShots.streak(node, LIGHTS, 1.0, 0.3, Vector3(0, 0, 0.1))
	AbilityFx.particles(node, {"tex": "smoke", "col": Color(SMOKE[1], 0.4), "sphere": 0.12, "amount": 12, "life": 0.5, "speed": 0.4, "spread": 180.0, "size": 0.28, "grow": 1.7, "add": false, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	PuffFx.burst(f, SMOKE[0], SMOKE[1], HandShots.puffs(6, 0.28, 1.0, 1.6), 0.4, 0.5)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	PuffFx.burst(root, SMOKE[0], SMOKE[1], HandShots.puffs(7, 0.36, 1.6, 0.7), 0.5, 0.5)
	Midnight.throw(root, Midnight.card(), 1 + _form(rec), Vector3.ZERO, 1.8, 2.2, 0.26, 0.55)
	HandShots.burst(root, LIGHTS, 5, 0.4, 0.12, 0.24, -0.6)


## The hat has gone too. A puff, a few cards, and the doves know the way.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	# The hat has shrunk to nothing 1.6 m up.
	dust(root, [[Vector3(0, 1.6, 0) * sc, Vector3(0, 0.5, 0), 0.7 * sc, 0.0], [Vector3(0.1, 1.5, 0) * sc, Vector3(0.9, 0.2, 0.3), 0.5 * sc, 0.0], [Vector3(-0.1, 1.5, 0) * sc, Vector3(-0.9, 0.3, 0.2), 0.5 * sc, 0.03], [Vector3(0, 1.5, -0.1) * sc, Vector3(0.1, 0.6, -0.9), 0.5 * sc, 0.05]], 0.9, 0.5)
	Midnight.throw(root, Midnight.card(), 4 + 2 * _form(rec), Vector3(0, 1.5, 0) * sc, 1.6, 3.6, 0.32 * sc, 1.0)
	_doves(root, 1 + _form(rec), sc, 1.4)
	return true


## The smoke clears. One spotlight finds the empty stage, and the last card
## falls into it.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	dust(root, PuffFx.ring(10, 0.5 * sc, 0.9 * sc, 1.2, 0.6), 1.3, 0.5)
	MomentKit.later(root, 1.57, func() -> void:
		dust(root, PuffFx.ring(8, 0.4 * sc, 0.7 * sc, 2.4, 0.4), 0.9, 0.4)
		RayFx.light(root, ["8A6AC0", "EBDCFF", "FFFFFF"], [RayFx.column(Vector3.ZERO, 1.0 * sc, 5.0)], 1.1, {"flow": 0.0, "tip": 0.7, "taper": -0.5, "boil": 0.0, "floor": 0.8 * sc}).power = 0.45
		Midnight.throw(root, Midnight.card(), 3 + 2 * _form(rec), Vector3(0, 0.9, 0) * sc, 1.2, 2.6, 0.3 * sc, 1.1))
	return true
