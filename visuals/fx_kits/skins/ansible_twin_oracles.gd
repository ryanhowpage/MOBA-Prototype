extends "res://visuals/fx_kits/ansible.gd"
## Twin Oracles: one mask sees, the other speaks, and light leaps from bowl to
## bowl between them. Aqua is what the first one saw, gold what the second said.

const Heaven := preload("res://visuals/fx_kits/skins/heaven.gd")
const AQUA := ["1C8FB0", "8AF0FF", "FFFFFF"]
const GOLD := ["C8861E", "FFD98A", "FFF8E0"]


# ------------------------------------------------------------------ pieces

## A drop of the bowls' light.
func _bead(root: Node3D, at: Vector3, size: float, glow: Array, life: float) -> void:
	var gold := glow == ROSE or glow == GOLD
	var c: Array = GOLD if gold else AQUA
	var n := Node3D.new()
	n.position = at
	root.add_child(n)
	n.add_child(AbilityFx.sprite(Color(c[1], 0.8), size * 2.6, "dot", Vector3.ZERO))
	n.add_child(AbilityFx.sprite(Color(1.6, 1.6, 1.5), size * 1.1, "dot", Vector3.ZERO))
	if life < 5.0:
		n.create_tween().tween_property(n, "scale", Vector3.ONE * 0.01, 0.2).set_delay(maxf(life * 0.6, 0.05))


## A bowl on either side of her, `gap` from the middle.
func _bowls(root: Node3D, gap: float, high: float, size: float, life: float, move := Callable()) -> void:
	Heaven.play(root, Heaven.bowl(), 2, life, gap + high + size, func(i: int, t: float) -> Transform3D:
		var at := Vector3(gap if i == 1 else -gap, high, 0.1)
		if move.is_valid():
			at = move.call(i, t)
		return Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.1, 0.2)), at))


## `count` leaps from one bowl to the other and back, one after the other.
func _leaps(root: Node3D, gap: float, high: float, tall: float, count: int, wide := 0.2, every := 0.1, delay := 0.0) -> void:
	for i in count:
		var s := -1.0 if i % 2 == 0 else 1.0
		Heaven.leap(root, Vector3(gap * s, high, 0.1), Vector3(-gap * s, high, 0.1), tall * (1.0 - 0.13 * (i % 3)), AQUA if i % 2 == 0 else GOLD, 0.45, wide, delay + every * i)


## A mask over whoever stands at `root`.
func _mask(root: Node3D, awake: bool, at: Vector3, size: float, life: float) -> void:
	Heaven.play(root, Heaven.mask(awake), 1, life, at.length() + size, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.12, 0.2)), at + Vector3(0, 0.12 * minf(t * 3.0, 1.0), 0)), {"rough": 0.35})


## The two of them speak: gold rings of sound, one inside the other.
func _said(root: Node3D, at: Vector3, r: float, life := 0.6) -> void:
	for i in 2:
		var rings := []
		for k in 2:
			rings.append([StrandFx.facing(at, r * (1.0 - 0.4 * k)) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), 0.08 * k + 0.05 * i, 0.12])
		StrandFx.up(root, StrandFx.hoop(), GOLD if i == 0 else AQUA, rings, life, {"swell": Vector2(0.3 + 0.1 * i, 1.0 + 0.15 * i), "taper": 0.0})


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var on := Heaven.level(root)
	match rec.ground:
		"ping":
			_mask(on, false, Vector3(0, 2.9, -0.2) * sc, 1.35 * sc, 0.75)
			_said(on, Vector3(0, 2.95, -0.3) * sc, 1.3 * sc)
			WaveFx.roll(root, GOLD, [[1.6 * sc, 0.5 * sc, 0.0], [1.6 * sc, 0.35 * sc, 0.12]], 0.5, {"depth": 0.0, "swell": Vector2(0.15, 1.0), "foot": 0.5 * sc})
		"split_shield":
			_bowls(on, 0.95 * sc, 0.95 * sc, 0.6 * sc, 0.8)
			_leaps(on, 0.95 * sc, 0.95 * sc, 1.5 * sc, 4)
		"swap":
			_trade(on, sc)
		"quantum_pair":
			_both(on, sc, true)
		_:
			_bowls(on, 0.8 * sc, 1.3 * sc, 0.42 * sc, 0.6)
			_leaps(on, 0.8 * sc, 1.3 * sc, 0.8 * sc, 2, 0.16)


## The two bowls change places, and take her with them.
func _trade(on: Node3D, sc: float) -> void:
	_bowls(on, sc, sc, 0.62 * sc, 0.7, func(i: int, t: float) -> Vector3:
		var a := PI * i + PI * smoothstep(0.08, 0.42, t)
		return Vector3(cos(a) * 1.05, 0.9 + 0.5 * absf(sin(a)), sin(a) * 0.9 - 0.1) * sc)
	for i in 2:
		StrandFx.up(on, StrandFx.arc(PI), AQUA if i == 0 else GOLD, [[Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(1.05, 1, 0.9) * sc), Vector3(0, 1.0 * sc, -0.1 * sc)), 0.08, 0.32]], 0.6, {"draw_time": 0.3})
	RayFx.light(on, AQUA, [[Vector3(0, 0, -0.15), Vector3(0, 3.0 * sc, 0), 0.8 * sc, 0.15]], 0.5, {"floor": 0.8 * sc})


## One oracle over each of the pair: hers sees, the other speaks, and the light
## can't sit still.
func _both(on: Node3D, sc: float, awake: bool) -> void:
	_mask(on, awake, Vector3(0, 2.95, -0.3) * sc, 1.25 * sc, 1.15)
	_bowls(on, 1.2 * sc, 0.8 * sc, 0.72 * sc, 1.1)
	_leaps(on, 1.2 * sc, 0.85 * sc, 1.9 * sc, 7, 0.26, 0.09, 0.05)
	WaveFx.roll(on, GOLD, [[2.0 * sc, 0.6 * sc, 0.05]], 0.7, {"waves": 8.0, "swell": Vector2(0.2, 1.0)})


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	var tied: bool = AbilityFx._ok(src) and src != u
	match rec.ground:
		"split_shield":
			# Light leaps over them from every side, and its arcs are the shield.
			for i in 6:
				var a := PI * i / 6.0
				var foot := Vector3(cos(a), 0.12, sin(a)) * Vector3(1.1, 1, 1.1) * sc
				Heaven.leap(on, foot if i % 2 else foot * Vector3(-1, 1, -1), foot * Vector3(-1, 1, -1) if i % 2 else foot, 2.25 * sc, AQUA if i % 2 == 0 else GOLD, 1.3, 0.2, 0.05 * i)
			StrandFx.up(on, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.14 * sc, 0)), 0.0, 0.18]], 1.3, {"taper": 0.0, "beads": 6.0, "bead_speed": 1.5})
			_bowls(on, 1.15 * sc, 0.5 * sc, 0.5 * sc, 1.3)
			if tied:
				_tie(src, u, 0.7)
		"swap":
			_trade(on, sc)
			if tied:
				_tie(src, u, 0.6)
		"quantum_pair":
			if tied:
				_both(on, sc, false)
		_:
			_bowls(on, 0.75 * sc, 1.2 * sc, 0.4 * sc, 0.7)
			_leaps(on, 0.75 * sc, 1.25 * sc, 0.9 * sc, 3, 0.18)
			if tied:
				_tie(src, u, 0.5)
	return true


## What joins the pair: light that leaps from one to the other and back.
func _tie(from, to, life: float, thick := 0.24) -> StrandFx.Cord:
	var was := SkinKit.painting
	SkinKit.painting = null
	var c := StrandFx.cord(from, to, life, [])
	if c != null:
		c.from_up = 1.1
		c.to_up = 1.1
		c.pay_out = 0.12
		c.lines.append(StrandFx.up(c, StrandFx.line(), GOLD, [[Transform3D.IDENTITY, 0.0, thick * 0.5]], 600.0, {"taper": 0.0, "beads": 5.0, "bead_speed": 1.8, "bead_power": 1.4, "strength": 0.7}))
		var id := c.get_instance_id()
		Heaven.skip(from, to, life, [AQUA, GOLD], 0.16 if life < 1.0 else 0.3, func() -> bool: return is_instance_id_valid(id) and not instance_from_id(id).is_queued_for_deletion())
	SkinKit.painting = was
	return c


## Ping: a word skips over the deck like a stone, one leap after another.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	_bead(node, Vector3.ZERO, w * 0.55, GOLD, 60.0)
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	var rings := []
	for i in 3:
		rings.append([Transform3D(across * Basis.from_scale(Vector3.ONE * w * (0.7 + 0.4 * i)), Vector3(0, 0, -w * (0.3 + 0.7 * i))), 0.0, 0.2 - 0.03 * i])
	StrandFx.up(node, StrandFx.hoop(), GOLD, rings, 60.0, {"taper": 0.0})
	TrackFx.shot(node, 1.3, func(root: Node3D, way: Vector3, n: int) -> void:
		Heaven.leap(root, Vector3(0, 0.15, 0) - way * 1.3, Vector3(0, 0.15, 0), 1.1, AQUA if n % 2 == 0 else GOLD, 0.55, 0.24)
		StrandFx.up(root, StrandFx.hoop(), AQUA, [[Transform3D(Basis.from_scale(Vector3(0.5, 1, 0.5)), Vector3(0, 0.1, 0)), 0.0, 0.12]], 0.5, {"swell": Vector2(0.2, 1.0), "taper": 0.0}))


## The first mask has seen them: it opens its eyes over their head.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "ping":
		return
	SkinKit.painting = null
	var on := Heaven.level(root)
	_mask(on, true, Vector3(0, 1.95, -0.2) * sc, 1.35 * sc, 0.95)
	_said(on, Vector3.ZERO, 1.3 * sc)
	_leaps(on, 0.8 * sc, -0.6 * sc, 1.6 * sc, 3, 0.2, 0.07)


## Basic attack: two drops that leap round one another on the way.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var spin := HandShots.spinner(node, 10.0)
	for s in [-1.0, 1.0]:
		_bead(spin, Vector3(0.14 * s, 0, 0.05), 0.15, AQUA if s < 0.0 else GOLD, HandShots.FLIGHT)
	for i in 2:
		StrandFx.up(node, StrandFx.helix(1.6, 0.4), AQUA if i == 0 else GOLD, [[Transform3D(HandShots.BACK * Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.17, 1.1, 0.17)), Vector3(0, 0, 0.05)), 0.0, 0.15]], HandShots.FLIGHT, {"spin": 10.0})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, AQUA, 0.32, 0.26)
	HandShots.hoop(f, GOLD, 0.2, 0.26, 0.16, 0.1, 0.03)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	for i in 5:
		var a := TAU * i / 5.0
		Heaven.leap(root, Vector3.ZERO, Vector3(cos(a) * 0.6, -0.5, sin(a) * 0.6), 0.45, AQUA if i % 2 == 0 else GOLD, 0.32, 0.12)
	HandShots.burst(root, GOLD, 6, 0.5, 0.12, 0.26, -0.6)


# ----------------------------------------------------- recall and death

## She has poured both bowls out. The last of the light runs down from where
## they hung, leaps once along the deck between them, and goes dark.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	for s in [-1.0, 1.0]:
		var c: Array = AQUA if s < 0.0 else GOLD
		StrandFx.up(on, StrandFx.line(), c, [[Heaven.line(Vector3(0.95 * s, 2.5, 0) * sc, Vector3(0.95 * s, 0.1, 0) * sc), 0.0, 0.2]], 0.45, {"draw_time": 0.2})
		StrandFx.up(on, StrandFx.hoop(), c, [[Transform3D(Basis.from_scale(Vector3(0.6, 1, 0.6) * sc), Vector3(0.95 * s, 0.1, 0) * sc), 0.18, 0.15], [Transform3D(Basis.from_scale(Vector3(0.35, 1, 0.35) * sc), Vector3(0.95 * s, 0.1, 0) * sc), 0.28, 0.12]], 0.7, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
	Heaven.leap(on, Vector3(-0.95, 0.12, 0) * sc, Vector3(0.95, 0.12, 0) * sc, 1.5 * sc, AQUA, 0.6, 0.26, 0.24)
	Heaven.leap(on, Vector3(0.95, 0.12, 0) * sc, Vector3(-0.95, 0.12, 0) * sc, 0.8 * sc, GOLD, 0.6, 0.2, 0.46)
	return true


## Both masks lie on the deck by now. The second one still says it knew.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	# The body lies in view until 1.75 s: what follows it starts just before.
	MomentKit.later(root, 1.55, func() -> void:
		var said := []
		for i in 3:
			said.append([Transform3D(Basis.from_scale(Vector3(1.5, 1, 1.5) * sc), Vector3(0, 0.12 + 0.16 * i, 0)), 0.16 * i, 0.16])
		StrandFx.up(on, StrandFx.hoop(), GOLD, said, 0.8, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
		Heaven.leap(on, Vector3(-0.8, 0.12, 0) * sc, Vector3(0.8, 0.12, 0) * sc, 0.7 * sc, AQUA, 0.7, 0.18, 0.12)
		Heaven.leap(on, Vector3(0.8, 0.12, 0) * sc, Vector3(-0.8, 0.12, 0) * sc, 0.4 * sc, GOLD, 0.7, 0.14, 0.36))
	return true
