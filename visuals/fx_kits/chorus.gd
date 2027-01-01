class_name ChorusFx
extends FxKit
## Chorus's effects: sound you can see. Curtains of light whose top edge is the
## note being sung, signal hoops climbing the mast, staves and notes that wind
## around whoever Chorus sings to. Feedback is the same sound, torn.

const SOUR := ["7A1F8C", "FF73D5", "F2FFFD"]


## Patch Note's harsh note on an ally (abilities/kits/chorus_kit.gd), drawn each
## frame in the effects of the skin its Chorus wears.
static func note(z: ChorusKit.Harsh, _delta: float) -> void:
	if not z.has_meta("rec"):
		z.set_meta("rec", FxCatalog.recipe("chorus:W", "", z))
	FxKit.script_for(z.get_meta("rec")).note_look(z)
	SkinKit.painting = null


## What a harsh sound is drawn in.
func sour() -> Array:
	return SOUR


## Torn notes circling the ally, one for each hit it still answers, over a ragged
## ring of sound at their feet.
func note_look(z: ChorusKit.Harsh) -> void:
	if z.host == null:
		return
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		var sc := AbilityFx._scale(z.host)
		look.spin = Node3D.new()
		look.spin.position.y = 1.15 * sc
		z.add_child(look.spin)
		look.signs = []
		var n := maxi(int(z.info.get("n", 3)), 1)
		for i in n:
			var at := Node3D.new()
			var a := TAU * i / n
			at.position = Vector3(sin(a), 0, cos(a)) * 1.05 * sc
			look.spin.add_child(at)
			StrandFx.up(at, _note(), sour(), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.75 * sc), Vector3(0, -0.4 * sc, 0)), 0.05 * i, 0.2 * sc]], z.total * 2.0, {"taper": 0.0, "wriggle": 0.07, "wriggle_size": 6.0, "strength": 1.4})
			look.signs.append(at)
		WaveFx.roll(z, sour(), [[0.95 * sc, 0.35 * sc, 0.0]], z.total * 2.0, {"harsh": 1.0, "waves": 14.0, "swell": Vector2(1.0, 1.0), "veil": 0.35, "strength": 0.8})
		z.set_meta("look", look)
	look.spin.rotation.y = (z.total - z.left) * 2.2
	var left := int(z.info.get("n", 0))
	for i in look.signs.size():
		look.signs[i].visible = i < left
		# The notes keep facing the camera while they circle.
		look.signs[i].rotation = Vector3(-0.6, 0, 0)
		look.signs[i].global_rotation.y = 0.0


func moment(what: String, _ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> void:
	match what:
		"harsh":
			WaveFx.roll(root, sour(), [[1.3, 1.1, 0.0], [1.0, 1.6, 0.06]], 0.5, {"harsh": 1.0, "waves": 11.0, "swell": Vector2(0.4, 1.0)})
		"echo":
			WaveFx.roll(root, sour(), [[1.2, 1.2, 0.0]], 0.4, {"harsh": 1.0, "waves": 10.0, "swell": Vector2(0.4, 1.0)})
			_notes(root, sour(), 2, 0.6, 1.4, 0.55, 0.5)


func _init() -> void:
	shader = preload("res://visuals/fx_kits/chorus.gdshader")
	grounds = ["harmonics", "choir_link", "stave", "howlround", "broadcast"]
	shapes = ["howl"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var glow := StrandFx.tint(rec.color)
	match rec.ground:
		"choir_link":
			WaveFx.roll(root, glow, [[1.35 * sc, 1.35 * sc, 0.0]], 0.7, {"bars": 28.0, "waves": 5.0, "run": 4.0, "swell": Vector2(0.55, 1.0), "depth": 0.8})
			_climb(root, glow, 4, 0.55 * sc, 1.9 * sc, 0.6)
		"stave":
			WaveFx.roll(root, glow, [[1.4 * sc, 0.55 * sc, 0.0]], 0.7, {"waves": 9.0, "swell": Vector2(0.4, 1.0)})
			_notes(root, glow, 3, 0.75 * sc, 1.2 * sc, 0.42 * sc, 0.85)
		"howlround":
			WaveFx.roll(root, SOUR, [[1.5 * sc, 0.9 * sc, 0.0], [1.1 * sc, 0.6 * sc, 0.07]], 0.45, {"harsh": 1.0, "waves": 12.0, "swell": Vector2(0.35, 1.0)})
		"broadcast":
			# The whole array sings: a wall of sound around the mast, rings
			# climbing off the dishes and every note at once.
			WaveFx.roll(root, glow, [[2.3 * sc, 2.4 * sc, 0.0]], 1.15, {"bars": 32.0, "waves": 7.0, "run": 3.0, "swell": Vector2(0.45, 1.0), "depth": 0.75})
			WaveFx.roll(root, StrandFx.tint(rec.accent), [[4.6 * sc, 0.8 * sc, 0.1], [4.6 * sc, 0.6 * sc, 0.3]], 0.95, {"waves": 18.0, "swell": Vector2(0.2, 1.0)})
			_send(root, StrandFx.tint(rec.accent), sc)
			_notes(root, glow, 6, 1.5 * sc, 1.5 * sc, 0.55 * sc, 1.15)
		_:
			var reach: float = rec.get("reach", 7.0)
			if rec.key.ends_with("damage_enemies"):
				# Dissonance: a torn wave tears out as far as it hurts.
				WaveFx.roll(root, SOUR, [[reach, 1.25, 0.0], [reach * 0.8, 0.8, 0.08]], 0.6, {"harsh": 1.0, "waves": 24.0, "swell": Vector2(0.1, 1.0), "veil": 0.6})
				WaveFx.roll(root, SOUR, [[1.0 * sc, 1.5 * sc, 0.0]], 0.4, {"harsh": 1.0, "waves": 9.0, "swell": Vector2(0.7, 1.0)})
			else:
				# Resonance: one clean tone rolls out as far as it shields.
				WaveFx.roll(root, glow, [[reach, 0.95, 0.0], [reach * 0.72, 0.6, 0.12]], 0.85, {"waves": 20.0, "swell": Vector2(0.1, 1.0), "veil": 0.6})
				_climb(root, glow, 2, 0.8 * sc, 1.6 * sc, 0.7)


## Hoops of signal that climb the body one after another.
func _climb(root: Node3D, glow: Array, count: int, r: float, high: float, life: float) -> void:
	var hoops := []
	for i in count:
		hoops.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.15, 0)), 0.09 * i, 0.17])
	StrandFx.up(root, StrandFx.hoop(), glow, hoops, life, {"climb": high / life, "swell": Vector2(0.7, 1.25), "taper": 0.0, "beads": 6.0, "bead_speed": 1.5})


## Rings leaving the dishes for the sky, wider the higher they get.
func _send(root: Node3D, glow: Array, sc: float) -> void:
	var hoops := []
	for i in 5:
		hoops.append([Transform3D(Basis.from_scale(Vector3(1, 1, 1) * 1.5 * sc), Vector3(0, 2.0 * sc, 0)), 0.13 * i, 0.24 * sc])
	StrandFx.up(root, StrandFx.hoop(), glow, hoops, 0.75, {"climb": 3.4 * sc, "swell": Vector2(0.2, 1.0), "taper": 0.0})


## `count` notes floating up in a ring `r` wide.
func _notes(root: Node3D, glow: Array, count: int, r: float, high: float, size: float, life: float) -> void:
	for kind in 2:
		var signs := []
		for i in range(kind, count, 2):
			var a := TAU * (i + 0.25) / count
			var near := maxf(sin(a), 0.0)
			signs.append([StrandFx.facing(Vector3(cos(a) * r, high * (0.35 + 0.5 * RiseFx.odd(i * 3 + 1)) * (1.0 - 0.4 * near), sin(a) * r), size), 0.07 * i, 0.16 * size / 0.42])
		if not signs.is_empty():
			StrandFx.up(root, _note() if kind == 0 else _pair(), glow, signs, life, {"climb": high * 0.7 / life, "taper": 0.0, "swell": Vector2(0.6, 1.0)})


## The song reaching someone: five lines of a staff wind up around them with
## its notes, or (Uplink) the carrier wave that carries them along.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var glow := StrandFx.tint(rec.color)
	if rec.ground == "choir_link":
		var lines := []
		for i in 2:
			lines.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.75, 1.9, 0.75) * sc), Vector3(0, 0.1, 0)), 0.0, 0.26 * sc])
		StrandFx.up(root, StrandFx.helix(1.5, 0.55), glow, lines, 0.95, {"spin": 7.0, "draw_time": 0.25, "beads": 5.0, "bead_speed": 2.5})
	else:
		var big: bool = rec.ground == "broadcast"
		var staff := []
		for i in 5:
			staff.append([Transform3D(Basis.from_scale(Vector3(0.9, 0.85, 0.9) * sc), Vector3(0, (0.12 + 0.13 * i) * sc, 0)), 0.02 * i, 0.085 * sc])
		StrandFx.up(root, StrandFx.helix(1.35, 0.8), glow, staff, 1.05, {"spin": -2.4, "draw_time": 0.32})
		_notes(root, StrandFx.tint(rec.accent if not big else rec.color), 5 if big else 3, 0.9 * sc, 1.5 * sc, 0.45 * sc, 1.0)
		var light := RayFx.light(root, glow, [[Vector3(0, 0, -0.1), Vector3(0, 2.6 * sc, 0), 0.9 * sc]], 0.6, {"floor": 0.7 * sc})
		light.power = 0.8 if big else 0.4
	if AbilityFx._ok(src) and src != u and src.global_position.distance_to(u.global_position) < 14.0:
		StrandFx.cord(src, u, 0.55, glow, [], 0.24)
	return true


## Uplink holds: the carrier keeps pulsing up from the feet.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var hoops := []
	for i in maxi(int(life / 0.32), 1):
		hoops.append([Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62) * sc), Vector3(0, 0.12, 0)), 0.5 + 0.32 * i, 0.12 * sc])
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), hoops, 0.6, {"climb": 1.6 * sc, "swell": Vector2(1.2, 0.6), "taper": 0.0, "strength": 0.7})


## Feedback: torn wave fronts, each wider than the one behind it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	for i in 3:
		var bow := Node3D.new()
		bow.position = Vector3(0, -0.75, -w * (1.1 + 0.55 * i))
		node.add_child(bow)
		WaveFx.roll(bow, SOUR, [[w * (1.5 - 0.3 * i), 1.35 - 0.3 * i, 0.0]], 40.0, {"harsh": 1.0, "waves": 22.0, "swell": Vector2(1, 1), "veil": 0.45, "strength": 1.1 - 0.25 * i}, 1.9)
	var arcs := []
	for i in 4:
		arcs.append([Transform3D(Basis.from_scale(Vector3.ONE * w * (1.35 - 0.24 * i)), Vector3(0, 0, -w * (1.0 + 0.5 * i))), 0.0, 0.2 - 0.03 * i])
	StrandFx.up(node, StrandFx.arc(1.7), SOUR, arcs, 40.0, {"wriggle": 0.10, "wriggle_size": 6.0})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "howlround":
		WaveFx.roll(root, SOUR, [[1.25 * sc, 1.1 * sc, 0.0], [0.9 * sc, 1.4 * sc, 0.06]], 0.5, {"harsh": 1.0, "waves": 12.0, "swell": Vector2(0.4, 1.0), "foot": -0.9 * sc})


# ------------------------------------------------------------------ notes

static var _signs := {}


## One eighth note, about 1 m tall.
static func _note() -> ArrayMesh:
	if not _signs.has("note"):
		var pts := [Vector3(0.36, 0.42, 0), Vector3(0.34, 0.60, 0), Vector3(0.22, 0.74, 0), Vector3(0.13, 0.88, 0), Vector3(0.12, 0.98, 0), Vector3(0.12, 0.6, 0), Vector3(0.12, 0.2, 0)]
		_signs["note"] = StrandFx.strip(pts + _blob(Vector3(-0.02, 0.12, 0)))
	return _signs["note"]


## Two notes joined by a beam.
static func _pair() -> ArrayMesh:
	if not _signs.has("pair"):
		var left := _blob(Vector3(-0.32, 0.08, 0))
		left.reverse()
		var pts := left + [Vector3(-0.18, 0.2, 0), Vector3(-0.18, 0.5, 0), Vector3(-0.18, 0.84, 0), Vector3(-0.16, 0.88, 0), Vector3(0.12, 0.94, 0),
			Vector3(0.36, 0.98, 0), Vector3(0.38, 0.94, 0), Vector3(0.38, 0.6, 0), Vector3(0.38, 0.26, 0)]
		_signs["pair"] = StrandFx.strip(pts + _blob(Vector3(0.24, 0.18, 0)))
	return _signs["pair"]


## The round head of a note, from its right side around.
static func _blob(at: Vector3) -> Array:
	var out := []
	for i in 13:
		var a := TAU * i / 12.0
		out.append(at + Vector3(cos(a) * 0.13, sin(a) * 0.09, 0))
	return out


## Basic attack: a sung note riding on her own sound waves.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var glow := StrandFx.tint(rec.color)
	StrandFx.up(node, _pair(), glow, [[Transform3D(Basis(Vector3.RIGHT, -0.9) * Basis.from_scale(Vector3.ONE * 0.5), Vector3(0, -0.12, 0.1)), 0.0, 0.13]], HandShots.FLIGHT, {"taper": 0.0, "strength": 1.3})
	# Three strings of the same tune, out of step.
	HandShots.threads(node, glow, 3, 0.13, 1.05, 0.13, {"wriggle": 0.05, "wriggle_size": 2.5})
	StrandFx.up(node, StrandFx.hoop(), glow, [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.3), Vector3(0, 0, -0.1)), 0.0, 0.09],
		[Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.21), Vector3(0, 0, -0.42)), 0.0, 0.08]], HandShots.FLIGHT, {"taper": 0.0})


func loose(f: Node3D, rec: Dictionary, _u) -> void:
	for i in 3:
		HandShots.hoop(f, StrandFx.tint(rec.color), 0.3 + 0.16 * i, 0.3, 0.1 + 0.12 * i, 0.11, 0.04 * i)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var glow := StrandFx.tint(rec.color)
	for i in 2:
		HandShots.hoop(root, glow, 0.36 + 0.22 * i, 0.32, 0.0, 0.12, 0.05 * i)
	_notes(root, glow, 4, 0.36, 0.5, 0.32, 0.5)
