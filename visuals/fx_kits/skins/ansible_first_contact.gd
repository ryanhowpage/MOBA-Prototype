extends "res://visuals/fx_kits/ansible.gd"
## First Contact's effects: a voice in amber, and an answer in rings of round
## letters that lock into place. In her first form she calls and one ring
## answers; in the second the letters stand around everything she touches; in
## the third the two write together, row over row.

const Sig := preload("res://visuals/fx_kits/skins/signals.gd")
const CALL := ["C8781E", "FFC46A", "FFF6E0"]
const ANSWER := ["B01E92", "FF6AD2", "FFEAF9"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/ansible_first_contact.gdshader")


## Who writes line `i`: she does, or what answers her.
static func _hand(i: int) -> Array:
	return ANSWER if i % 2 == 0 else CALL


## Rings of letters around a body: one low row, then a few above it, then a
## line of the finished text under those. Never more, so the body still shows.
func _say(root: Node3D, f: int, r: float, sc: float, life: float, count := 6, delay := 0.0) -> void:
	for i in 1 + mini(f, 1):
		var y: float = (1.05 if f == 0 else 0.45 + 1.45 * i) * sc
		Sig.write(root, _hand(i), Sig.verse(count - 3 * i, r * (1.0 - 0.06 * i) * sc, y, (0.66 - 0.08 * i) * sc, 0.28, delay + 0.09 * i, 0.4 * i), life * (1.0 - 0.35 * i), {"strength": 1.0 - 0.15 * f})
	if f == 2:
		Sig.hoops(root, CALL, [[Sig.flat(r * sc, 0.12 * sc), delay + 0.2, 0.12]], life, {"beads": 9.0, "swell": Vector2(1.4, 1.0)})


func _bead(root: Node3D, at: Vector3, size: float, glow: Array, life: float) -> void:
	# The Voyager's own pair, in the two voices' colors.
	super(root, at, size, CALL if glow == VIOLET else ANSWER, life)


func _braid(root: Node3D, r: float, high: float, life: float, delay := 0.0, turns := 2.0) -> void:
	for i in 2:
		StrandFx.up(root, StrandFx.helix(turns, 0.75), _hand(i), [[Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(r, high, r)), Vector3(0, 0.05, 0)), delay, 0.2]], life,
			{"spin": 10.0, "draw_time": 0.2, "beads": 6.0, "bead_speed": 2.0})


## A ring of letters that sweeps over a body from `from` to `to` and reads it.
func _read(root: Node3D, f: int, sc: float, from: float, to: float, life: float, r := 0.85, delay := 0.0) -> void:
	var ring := Node3D.new()
	ring.position.y = from * sc
	root.add_child(ring)
	Sig.write(ring, ANSWER, Sig.verse(5, r * sc, 0.0, 0.66 * sc, 0.06, delay), life)
	Sig.hoops(ring, ANSWER, [[Sig.flat(r * sc, -0.32 * sc), delay, 0.08], [Sig.flat(r * sc, 0.32 * sc), delay, 0.08]], life)
	if f > 0:
		Sig.hoops(ring, CALL, [[Sig.flat(r * 1.16 * sc, 0.0), delay, 0.13]], life, {"beads": 6.0, "bead_speed": 3.0})
	var go := ring.create_tween()
	go.tween_interval(delay + 0.06)
	go.tween_property(ring, "position:y", to * sc, maxf(life - 0.2, 0.1)).set_trans(Tween.TRANS_SINE)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Sig.form(rec)
	match rec.ground:
		"ping":
			WaveFx.roll(root, CALL, [[1.5 * sc, 0.5 * sc, 0.0], [1.5 * sc, 0.36 * sc, 0.12]], 0.5, {"depth": 0.4, "swell": Vector2(0.15, 1.0), "foot": 0.6 * sc})
			Sig.write(root, ANSWER, Sig.floor_verse(5 + f, 1.3 * sc, 0.8 * sc, 0.2), 0.6)
		"split_shield":
			# Her own shell comes from help(); here she only speaks it.
			Sig.write(root, CALL, Sig.floor_verse(5 + f, 1.35 * sc, 0.6 * sc, 0.2), 0.6)
		"swap":
			_read(root, f, sc, 0.1, 2.3, 0.7)
			if f > 0:
				_braid(root, 0.6 * sc, 2.6 * sc, 0.7)
		"quantum_pair":
			for i in 1 + mini(f, 1):
				Sig.write(root, _hand(i), Sig.floor_verse(5 + 2 * i, (1.45 + 1.0 * i) * sc, 0.8 * sc, 0.35, 0.1 * i), 1.0)
			if f == 2:
				Sig.hoops(root, ANSWER, [[Sig.flat(2.9 * sc), 0.2, 0.12]], 0.9, {"beads": 9.0, "swell": Vector2(0.4, 1.0)})
			WaveFx.roll(root, ANSWER, [[2.0 * sc, 0.7 * sc, 0.05]], 0.7, {"waves": 8.0, "swell": Vector2(0.2, 1.0)})
		_:
			Sig.write(root, ANSWER, Sig.verse(5 + f, 0.8 * sc, 1.5 * sc, 0.5 * sc, 0.15), 0.7)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var f := Sig.form(rec)
	match rec.ground:
		"split_shield":
			# The letters close around whoever it guards, and lock.
			_say(root, f, 1.12, sc, 1.35, 6)
			if f == 0:
				Sig.hoops(root, CALL, [[Sig.flat(1.12 * sc, 0.8 * sc), 0.22, 0.09], [Sig.flat(1.12 * sc, 1.32 * sc), 0.26, 0.09]], 1.0, {"swell": Vector2(1.25, 1.0)})
		"swap":
			_read(root, f, sc, 2.3, 0.1, 0.75, 0.85, 0.05)
		"quantum_pair":
			_read(root, f, sc, 2.6, 0.3, 0.9, 1.0)
			_bead(root, Vector3(0, 2.6 * sc, 0), 0.3 * sc, ROSE, 1.2)
		_:
			Sig.write(root, ANSWER, Sig.verse(5 + f, 0.75 * sc, 1.1 * sc, 0.46 * sc, 0.12), 0.7, {"climb": 0.7})
			_bead(root, Vector3(0, 1.9 * sc, 0), 0.2 * sc, ROSE, 0.8)
	if AbilityFx._ok(src) and src != u:
		_tie(src, u, 0.55)
	return true


func _tie(from, to, life: float, thick := 0.24) -> StrandFx.Cord:
	var c := StrandFx.cord(from, to, life, [])
	if c == null:
		return null
	c.from_up = 1.25
	c.to_up = 1.25
	c.pay_out = 0.12
	for i in 2:
		c.lines.append(StrandFx.up(c, StrandFx.helix(5.0), _hand(i + 1), [[Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.2, 1.0, 0.2)), Vector3.ZERO), 0.0, thick]], 600.0,
			{"spin": 8.0, "beads": 6.0, "bead_speed": 1.6 if i == 0 else -1.6, "bead_power": 1.2}))
	for l in c.lines:
		l.custom_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 2, 2))
	return c


## Quantum Pair while it holds: the two voices wound together, and a ring of
## letters that turns around each of the pair, half of it in each voice.
func dress(thing, _root: Node3D, rec: Dictionary) -> bool:
	if not thing is Entangle:
		return false
	var f := Sig.form(rec)
	var life: float = thing.time_left()
	for u in [thing.caster, thing.target]:
		if not AbilityFx._ok(u):
			return true
	var tie := _tie(thing.caster, thing.target, life, 0.26 + 0.04 * f)
	if tie == null:
		return true
	var id: int = thing.get_instance_id()
	tie.held = func() -> bool: return is_instance_id_valid(id) and not instance_from_id(id).is_queued_for_deletion()
	for u in [thing.caster, thing.target]:
		var sc := AbilityFx._scale(u)
		var ride := AbilityFx.attach_root(u, life)
		if ride == null:
			continue
		# By its number: the ring may be gone before the tie is.
		var ring := ride.get_instance_id()
		tie.tree_exiting.connect(func() -> void:
			if is_instance_id_valid(ring):
				instance_from_id(ring).queue_free())
		for i in 1 + mini(f, 1):
			var spin := AbilityFx.Spin.new()
			spin.rate = 0.9 if i == 0 else -0.9
			ride.add_child(spin)
			Sig.write(spin, _hand(i), Sig.verse(4 + f if i == 0 else 3, 1.0 * sc, (0.45 + 1.4 * i) * sc, 0.5 * sc, 0.4), life, {"strength": 0.8})
		Sig.hoops(ride, CALL, [[Sig.flat(1.0 * sc, 0.12), 0.0, 0.1]], life, {"beads": 3.0, "bead_speed": 1.0, "bead_power": 1.6})
	return true


## Ping: her amber call, with the answer already turning behind it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := Sig.form(rec)
	_bead(node, Vector3.ZERO, w * 0.42, VIOLET, 60.0)
	var spin := HandShots.spinner(node, 4.0)
	for i in f + 1:
		var row := []
		for k in 6 + i:
			var a := TAU * k / (6 + i)
			row.append([Transform3D(Basis(Vector3.BACK, a) * Basis.from_scale(Vector3.ONE * w * 0.42), Vector3(cos(a), sin(a), 0) * w * (0.72 + 0.2 * i) + Vector3(0, 0, -w * (0.35 + 0.7 * i))), 0.0, w * 0.13])
		Sig.write(spin, _hand(i), row, 60.0)
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	var rings := []
	for i in 3:
		rings.append([Transform3D(across * Basis.from_scale(Vector3.ONE * w * (0.6 + 0.3 * i)), Vector3(0, 0, -w * (0.9 + 0.8 * i))), 0.0, 0.14 - 0.025 * i])
	Sig.hoops(node, CALL, rings, 60.0, {"strength": 0.8})


## Someone answers: letters snap onto them from every side.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "ping":
		return
	var f := Sig.form(rec)
	Sig.write(root, ANSWER, Sig.verse(4 + f, 1.05 * sc, 0.0, 0.7 * sc, 0.12), 0.85, {"swell": Vector2(2.6, 1.0)})
	StrandFx.up(root, Sig.letter(1), CALL, [[StrandFx.facing(Vector3(0, 0.1, 0.2), 1.5 * sc), 0.08, 0.34 * sc]], 0.7, {"taper": 0.0, "draw_time": 0.2})
	if f == 2:
		StrandFx.up(root, Sig.letter(3), ANSWER, [[StrandFx.facing(Vector3(0, 0.1, 0.2), 2.3 * sc), 0.16, 0.3 * sc]], 0.65, {"taper": 0.0, "draw_time": 0.2})


## Basic attack: one letter, spoken in amber, with its echo in rose.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := Sig.form(rec)
	var spin := HandShots.spinner(node, 7.0)
	StrandFx.up(spin, Sig.letter(0), CALL, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.42), Vector3(0, 0, 0.1)), 0.0, 0.17]], HandShots.FLIGHT, {"taper": 0.0})
	StrandFx.up(HandShots.spinner(node, -6.0), Sig.letter(2), ANSWER, [[Transform3D(Basis.from_scale(Vector3.ONE * (0.3 + 0.08 * f)), Vector3(0, 0, -0.18)), 0.0, 0.14]], HandShots.FLIGHT, {"taper": 0.0})
	if f == 2:
		StrandFx.up(spin, Sig.letter(4), ANSWER, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.26), Vector3(0, 0, -0.42)), 0.0, 0.07]], HandShots.FLIGHT, {"taper": 0.0})
	node.add_child(AbilityFx.sprite(Color(1.6, 1.35, 1.0), 0.22, "dot", Vector3(0, 0, 0.1)))
	HandShots.streak(node, CALL, 0.85, 0.14, Vector3(0, 0, 0.05), 9.0)


func loose(at: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(at, CALL, 0.32, 0.26)
	HandShots.hoop(at, ANSWER, 0.2, 0.26, 0.16, 0.1, 0.03)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	StrandFx.up(root, Sig.letter(Sig.form(rec) + 1), ANSWER, [[StrandFx.facing(Vector3.ZERO, 0.95), 0.0, 0.24]], 0.42, {"taper": 0.0, "draw_time": 0.1, "swell": Vector2(1.5, 1.0)})
	HandShots.burst(root, CALL, 6, 0.45, 0.11, 0.26, -0.6)


## The ring has read her out: where it passed only her letters are left, and
## they go up the way the signal went.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Sig.form(rec)
	for i in 3 + f:
		Sig.write(root, _hand(i), Sig.verse(7, (0.7 - 0.07 * i) * sc, (1.9 + 0.42 * i) * sc, 0.5 * sc, 0.1, 0.05 * i), 0.8, {"climb": 2.2, "swell": Vector2(1.0, 0.5), "draw_time": 0.0})
	RayFx.light(root, ANSWER, [RayFx.column(Vector3.ZERO, 0.5 * sc)], 0.6, {"flow": -9.0, "floor": 1.1 * sc})
	Sig.hoops(root, CALL, [[Sig.flat(1.0 * sc, 0.1), 0.0, 0.12]], 0.5, {"swell": Vector2(0.9, 0.1)})
	return true


## Her ring of letters comes down with her (the model's own, on the deck at
## 0.95 s). What it said is left lying round her and goes dark one letter at a
## time, and the last one blinks twice when she is gone.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var count := 6 + Sig.form(rec)
	var row := Sig.floor_verse(count, 1.25 * sc, 0.55 * sc, 0.0, 0.0, 0.04)
	Sig.hoops(root, CALL, [[Sig.flat(1.2 * sc, 0.05), 0.92, 0.12]], 0.55, {"swell": Vector2(0.55, 1.15), "strength": 0.8})
	for i in count:
		row[i][1] = 0.92
		StrandFx.up(root, Sig.letter(i), ANSWER, [row[i]], 0.2 + 0.5 * i / count, {"taper": 0.0, "draw_time": 0.08})
	var last := Transform3D(StrandFx.facing(Vector3.ZERO, 0.7 * sc).basis, Vector3(0, 0.5, 0) * sc)
	for i in 2:
		StrandFx.up(root, Sig.letter(count - 1), ANSWER, [[last, 1.62 + 0.4 * i, 0.2 * sc]], 0.24, {"taper": 0.0, "draw_time": 0.0})
	return true
