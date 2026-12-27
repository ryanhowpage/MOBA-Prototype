extends FxKit
## Capcom's effects: radio waves off the antenna, signs drawn in light, signal
## smoke, and crates that brake on their own jets.

const JET := ["B8480C", "FFC040", "FFF8DC"]
## Lit smoke from a signal flare, before the crate's own color goes in.
const SMOKE := Color("F4EFD8")
const DUST := [Color("5C5A5E"), Color("C9C4B4")]
const PLUS := [Vector2(-0.16, 0.5), Vector2(0.16, 0.5), Vector2(0.16, 0.16), Vector2(0.5, 0.16), Vector2(0.5, -0.16),
	Vector2(0.16, -0.16), Vector2(0.16, -0.5), Vector2(-0.16, -0.5), Vector2(-0.16, -0.16), Vector2(-0.5, -0.16),
	Vector2(-0.5, 0.16), Vector2(-0.16, 0.16)]
const HEX := [Vector2(0, 0.5), Vector2(0.43, 0.25), Vector2(0.43, -0.25), Vector2(0, -0.5), Vector2(-0.43, -0.25), Vector2(-0.43, 0.25)]
const ARROW := [Vector2(-0.45, -0.3), Vector2(0, 0.2), Vector2(0.45, -0.3)]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/capcom.gdshader")
	grounds = ["manifest", "airdrop", "comms", "beacon", "resupply"]
	shapes = ["radio"]


static func _sign(kind: String) -> ArrayMesh:
	match kind:
		"crate_heal":
			return StrandFx.sign_of("plus", PLUS)
		"crate_shield":
			return StrandFx.sign_of("hex", HEX)
	return StrandFx.sign_of("arrow", ARROW, false)


## Radio waves leaving `at`, one after another, up and to both sides.
func _waves(root: Node3D, rec: Dictionary, at: Vector3, size: float, count := 4, life := 0.75) -> void:
	var up := []
	for side in [0.0, 1.0, -1.0]:
		for i in count:
			var r := size * (0.3 + 0.7 * (i + 1.0) / count)
			up.append([Transform3D(Basis(Vector3.BACK, -side * 1.75) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * r), at),
				0.07 * i, 0.24 * size])
	StrandFx.up(root, StrandFx.arc(0.95), StrandFx.tint(rec.color), up, life, {"swell": Vector2(0.55, 1.1)})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var ear := Vector3(0.25, 2.0, -0.1) * sc
	match rec.ground:
		"manifest":
			# The next three crates of the manifest, written in the air.
			# Crate colors tell both teams what the pickup does.
			var previous := SkinKit.painting
			SkinKit.painting = null
			var kinds := ["crate_heal", "crate_shield", "crate_speed"]
			# Side by side on the screen, whichever way Capcom faces.
			var turned := Transform3D(root.global_basis.orthonormalized().inverse())
			for i in 3:
				var at := Vector3((i - 1) * 1.3, 2.75 - 1.1 * absf(i - 1.0), 0.1) * sc
				StrandFx.up(root, _sign(kinds[i]), StrandFx.tint(Pickup.kind_color(kinds[i], rec.color)),
					[[turned * StrandFx.facing(at, 0.95 * sc), 0.08 * i, 0.26 * sc]], 1.0, {"taper": 0.0, "draw_time": 0.22, "climb": 0.35})
			SkinKit.painting = previous
		"comms":
			_waves(root, rec, ear, 1.0 * sc, 3, 0.45)
			_static(root, rec, ear, 0.5 * sc, 5)
		"resupply":
			_sky_call(root, rec, sc)
		_:
			_waves(root, rec, ear, 1.25 * sc)
			AbilityFx.flash(root, ear, rec.color, 0.9 * sc, 0.25)


## Resupply: the call goes all the way up. Three shafts of light, hoops
## climbing them and signal smoke rolling out from the feet.
func _sky_call(root: Node3D, rec: Dictionary, sc: float) -> void:
	var glow := StrandFx.tint(rec.color)
	var shafts := []
	for i in 3:
		var a := TAU * i / 3.0 - PI / 2.0
		shafts.append([Transform3D(Basis.from_scale(Vector3(1, 7.0, 1)), Vector3(cos(a), 0, sin(a)) * 1.15 * sc), 0.06 * i, 0.75])
	StrandFx.up(root, StrandFx.line(), glow, shafts, 0.85, {"draw_time": 0.25, "beads": 4.0, "bead_speed": 2.5})
	var hoops := []
	for i in 6:
		hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * (1.25 - 0.1 * i) * sc), Vector3(0, 0.25 + 0.42 * i, 0) * sc), 0.07 * i, 0.3])
	StrandFx.up(root, StrandFx.hoop(), glow, hoops, 0.8, {"taper": 0.0, "climb": 1.4, "beads": 3.0, "swell": Vector2(0.6, 1.0)})
	_waves(root, rec, Vector3(0, 2.3, 0) * sc, 2.0 * sc, 5, 0.9)
	PuffFx.burst(root, rec.color.darkened(0.45), SMOKE.lerp(rec.color, 0.35), PuffFx.ring(16, 0.5 * sc, 0.8 * sc, 3.6, 0.7), 0.95, 0.75, {"glow": 0.15})
	AbilityFx.flash(root, Vector3(0, 1.2, 0) * sc, rec.color, 2.0 * sc, 0.3)


## Crackles of static around `at`.
func _static(root: Node3D, rec: Dictionary, at: Vector3, size: float, count: int, life := 0.35) -> void:
	var bolts := []
	for i in count:
		var way := Basis(Vector3.UP, TAU * i / count) * Basis(Vector3.RIGHT, 0.5 + 1.6 * RiseFx.odd(i * 3))
		bolts.append([Transform3D(way * Basis.from_scale(Vector3.ONE * size * (0.8 + 0.5 * RiseFx.odd(i))), at), 0.02 * i, size * 0.22])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(rec.accent), bolts, life, {"wriggle": size * 0.28, "wriggle_size": 6.0})


## What came out of the crate: crosses rise off a heal, plates of light close
## around a shield, and arrows stream up past a speed boost.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	var kind: String = {"healed": "crate_heal", "shielded": "crate_shield", "guarded": "crate_shield"}.get(rec.get("cue", ""), "crate_speed")
	var previous := SkinKit.painting
	SkinKit.painting = null
	var c := Pickup.kind_color(kind, rec.color)
	var signs := []
	match kind:
		"crate_shield":
			for i in 6:
				var a := TAU * i / 6.0
				var out := Vector3(sin(a), 0, cos(a))
				signs.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 0.95 * sc), out * 0.95 * sc + Vector3(0, 1.0 * sc, 0)), 0.03 * i, 0.2 * sc])
			StrandFx.up(root, _sign(kind), StrandFx.tint(c), signs, 0.9, {"taper": 0.0, "draw_time": 0.25, "swell": Vector2(1.35, 1.0)})
		"crate_heal":
			for i in 7:
				var a := TAU * i / 7.0
				var at := Vector3(cos(a) * 0.8, 0.35 + 0.7 * RiseFx.odd(i * 3), sin(a) * 0.55 - 0.1)
				signs.append([StrandFx.facing(at * sc, (0.3 + 0.16 * RiseFx.odd(i)) * sc), 0.06 * i, 0.15 * sc])
			StrandFx.up(root, _sign(kind), StrandFx.tint(c), signs, 0.8, {"taper": 0.0, "climb": 1.5})
			PuffFx.burst(root, c.darkened(0.3), c.lerp(Color.WHITE, 0.5), PuffFx.ring(8, 0.5 * sc, 0.55 * sc, 0.5, 1.4), 0.8, 0.35, {"glow": 0.5, "rise": 0.8})
		_:
			for i in 9:
				var a := TAU * i / 9.0
				var out := Vector3(sin(a), 0, cos(a))
				signs.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.45, 0.6, 0.45) * sc), out * 0.75 * sc + Vector3(0, 0.3 * sc, 0)), 0.045 * i, 0.17 * sc])
			StrandFx.up(root, _sign(kind), StrandFx.tint(c), signs, 0.65, {"climb": 2.6, "spin": 2.0})
	SkinKit.painting = previous
	return true


## Comms Burst: rings of radio waves flying open like a loudhailer, with
## static crawling over a hot core.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var glow := StrandFx.tint(rec.color)
	var rings := []
	for i in 4:
		var size := w * (0.34 + 0.2 * i)
		rings.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * size), Vector3(0, 0, w * (-0.7 + 0.45 * i))), 0.0, 0.2 * w])
	StrandFx.up(node, StrandFx.hoop(), glow, rings, 60.0, {"taper": 0.0, "beads": 2.0, "bead_speed": 3.0})
	_static(node, rec, Vector3.ZERO, 0.55 * w, 6, 60.0)
	node.add_child(AbilityFx.sprite(rec.color, 0.75 * w, "dot", Vector3.ZERO))


## The jammed one's own radio screams static.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "comms":
		return
	_static(root, rec, Vector3(0, 0.6 * sc, 0), 0.75 * sc, 9, 0.5)
	_waves(root, rec, Vector3(0, 0.8 * sc, 0), 0.9 * sc, 3, 0.45)


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if thing is Pickup:
		_crate(thing, root, rec)
	elif thing is Construct:
		_beacon(thing, root, rec)
	return false


## A crate on its way down: signal smoke in its color marks the spot, jets
## brake its fall, and it lands in a ring of dust.
func _crate(crate: Pickup, body: Node3D, rec: Dictionary) -> void:
	var previous := SkinKit.painting
	SkinKit.painting = null
	var c := Pickup.kind_color(crate.kind, rec.color)
	var spot := body.get_parent() as Node3D
	var air: float = crate.delay
	if air > 0.0:
		var smoke := []
		var puffs := 9
		for i in puffs:
			var a := i * 2.4
			smoke.append([Vector3(cos(a) * 0.12, 0.15, sin(a) * 0.12 - 0.1), Vector3(cos(a) * 0.5, 2.6 + RiseFx.odd(i), sin(a) * 0.4),
				0.42 + 0.2 * RiseFx.odd(i * 3), air * 0.75 * i / puffs])
		PuffFx.burst(spot, c.darkened(0.35), c.lerp(SMOKE, 0.45), smoke, 0.8, 0.7, {"rise": 0.7, "glow": 0.25, "drag": 2.0})
		StrandFx.up(spot, StrandFx.hoop(), StrandFx.tint(c), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, 0.1, 0)), 0.0, 0.2],
			[Transform3D(Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, 0.1, 0)), air * 0.4, 0.2]], air * 0.75, {"taper": 0.0, "swell": Vector2(1.0, 0.35)})
		SkinKit.painting = previous
		var jets := []
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			var out := Vector3(cos(a), 0, sin(a)) * 0.34
			jets.append([out + Vector3(0, 0.15, 0), 0.7, 1.9, 0.0, (Vector3.DOWN + out * 0.5).normalized()])
		FlameFx.light(body, JET, jets, air + 0.25)
		PuffFx.burst(spot, DUST[0], DUST[1], PuffFx.ring(14, 0.45, 0.62, 3.4, 0.8, maxf(air - 0.06, 0.0)), 0.75, 0.7)
	SkinKit.painting = null
	# Its sign stands over it, breathing, until someone picks it up.
	var signs := []
	var stay: float = crate.duration + air
	var beat := 0.9
	for i in mini(ceili(stay / beat), 12):
		signs.append([StrandFx.facing(Vector3(0, 0.95, 0), 0.5), air + 0.1 + beat * i, 0.17])
	StrandFx.up(spot, _sign(crate.kind), StrandFx.tint(c), signs, beat * 1.5, {"taper": 0.0, "climb": 0.5})
	SkinKit.painting = previous


## Homing Beacon: a line to the tagged ally, a shaft of light from orbit, then
## brackets that turn around them while the tag holds.
func _beacon(tag: Construct, root: Node3D, rec: Dictionary) -> void:
	var glow := StrandFx.tint(rec.color)
	var cool := StrandFx.tint(rec.accent)
	StrandFx.up(root, StrandFx.line(), glow, [[Transform3D(Basis.from_scale(Vector3(1, 8.0, 1))), 0.0, 0.8]], 0.55, {"beads": 5.0, "bead_speed": -3.0})
	if AbilityFx._ok(tag.caster) and AbilityFx._ok(tag.target) and tag.caster != tag.target:
		var link := StrandFx.cord(tag.caster, tag.target, 0.5, cool, [], 0.26)
		if link != null:
			link.from_up = 1.9
	var life: float = tag.time_left()
	var brackets := []
	for i in 4:
		brackets.append([Transform3D(Basis(Vector3.UP, TAU * i / 4.0) * Basis.from_scale(Vector3.ONE * 1.02), Vector3(0, 0.95, 0)), 0.0, 0.26])
	StrandFx.up(root, StrandFx.arc(0.8), cool, brackets, life, {"spin": 1.6, "swell": Vector2(1.9, 1.0), "taper": 0.6})
	# A ping climbs off them every half second.
	var pings := []
	for i in mini(ceili(life / 0.55), 16):
		pings.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.8), Vector3(0, 0.25, 0)), 0.55 * i, 0.22])
	StrandFx.up(root, StrandFx.hoop(), glow, pings, 0.85, {"taper": 0.0, "climb": 2.3, "swell": Vector2(1.0, 0.55)})


## Basic attack: a packet sent from her tablet, waves opening behind it.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var glow := StrandFx.tint(rec.color)
	var bows := []
	for i in 4:
		bows.append([Transform3D(Basis.from_scale(Vector3.ONE * (0.16 + 0.13 * i)), Vector3(0, 0, 0.1 - 0.3 * i)), 0.0, 0.13 - 0.015 * i])
	StrandFx.up(node, StrandFx.arc(1.9), glow, bows, HandShots.FLIGHT, {"taper": 0.5})
	StrandFx.up(HandShots.spinner(node, 7.0), _sign("crate_shield"), glow, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.24), Vector3(0, 0, 0.16)), 0.0, 0.08]], HandShots.FLIGHT, {"taper": 0.0})
	node.add_child(AbilityFx.sprite(Color(1.5, 1.45, 1.1), 0.2, "dot", Vector3(0, 0, 0.16)))
	HandShots.streak(node, glow, 0.8, 0.13, Vector3(0, 0, 0.1), 10.0)


func loose(f: Node3D, rec: Dictionary, _u) -> void:
	for i in 2:
		HandShots.hoop(f, StrandFx.tint(rec.color), 0.22 + 0.12 * i, 0.26, 0.05 + 0.15 * i, 0.1, 0.05 * i)
	_static(f, rec, Vector3.ZERO, 0.24, 3, 0.18)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	StrandFx.up(root, _sign("crate_shield"), StrandFx.tint(rec.color), [[StrandFx.facing(Vector3.ZERO, 0.7), 0.0, 0.13]], 0.3, {"taper": 0.0, "swell": Vector2(0.4, 1.1)})
	_static(root, rec, Vector3.ZERO, 0.42, 6, 0.28)
	HandShots.burst(root, StrandFx.tint(rec.color), 5, 0.45, 0.1, 0.26, -0.6)
