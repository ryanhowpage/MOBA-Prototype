extends "res://visuals/fx_kits/wiretap.gd"
## Pirate Radio (Wiretap): radio rings that roll like the sea, brass feathers,
## and a small ship sailing on static. The parrot stays where Say Again was
## cast and says it once more. Presentation only.

const Radio := preload("res://visuals/fx_kits/skins/radio.gd")
const AFTER := 1.55
const BRASS := ["8A5A18", "FFCB70", "FFF6DC"]
const DIM := ["6A4A20", "D8AC68", "FFF0D0"]
## Static the color of sea foam at night.
const FOAM := ["35474A", "BFCCC2", "FFF8E6"]


func _init() -> void:
	super()
	ink = FOAM


## Radio rings that swell and roll over each other, `r` wide.
func _swell(root: Node3D, r: float, high: float, count: int, life: float, delay := 0.0, inward := false) -> void:
	var rings := []
	for i in count:
		rings.append([r * (1.0 - 0.12 * i), high * (1.0 - 0.2 * i), delay + 0.09 * i])
	WaveFx.roll(root, BRASS, rings, life, {"waves": 7.0, "depth": 0.7, "run": 0.7, "veil": 0.55, "swell": Vector2(1.0, 0.1) if inward else Vector2(0.12, 1.0)})


## Three arcs that open toward `aim`: what a dish sends out.
func _call(root: Node3D, at: Vector3, aim: Vector3, size: float, colors := BRASS, life := 0.36) -> void:
	var turn := Basis.looking_at(-aim, Vector3.UP) if aim.length() > 0.05 else Basis.IDENTITY
	var rows := []
	for i in 3:
		rows.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * size * (0.45 + 0.38 * i)), at), 0.05 * i, 0.15 * size])
	StrandFx.up(root, StrandFx.arc(1.5), colors, rows, life, {"swell": Vector2(0.6, 1.1), "taper": 0.6})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"call_back":
			_swell(root, 1.35 * sc, 0.55 * sc, 2, 0.45)
			Radio.feathers(root, Vector3(0, 1.3, 0) * sc, 5, 1.3, 1.6, 0.34 * sc, 0.8)
		"busy_cells":
			_swell(root, 1.5 * sc, 0.8 * sc, 3, 0.55)
		"fast_forward":
			StrandFx.up(root, StrandFx.helix(1.4, 0.7), BRASS, [[Transform3D(Basis.from_scale(Vector3(0.8, 1.7, 0.8) * sc), Vector3(0, 0.2, 0)), 0.0, 0.18]], 0.45, {"spin": 9.0, "taper": 0.5, "beads": 5.0})
			Radio.feathers(root, Vector3(0, 0.8, 0) * sc, 8, 2.0, 1.4, 0.36 * sc, 0.9)
		"reel_plan":
			_helm(root, Vector3(0, 1.5, 0) * sc, 1.9 * sc, 0.75)


## The ship's wheel, hard over, facing the camera.
func _helm(root: Node3D, at: Vector3, size: float, life: float) -> void:
	var face := StrandFx.facing(Vector3.ZERO, 1.0).basis
	PropFx.play(root, Radio.wheel(), 1, life, at.length() + size, func(_i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t, life, 0.14, 0.18) * size
		return Transform3D(face * Basis(Vector3.BACK, 9.0 * t * (1.0 - 0.4 * t / life)) * Basis.from_scale(Vector3.ONE * s), at) if s > 0.0 else PropFx.GONE, {"metal": 0.3, "rough": 0.5})
	StrandFx.up(root, StrandFx.hoop(), BRASS, [[Transform3D(face * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * size * 0.62), at), 0.05, 0.12]], life * 0.9, {"taper": 0.0, "beads": 8.0, "swell": Vector2(0.5, 1.0)})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	SkinKit.painting = null
	if rec.ground == "call_back":
		_call(root, Vector3(0, 1.15, 0), AbilityFx.aim_dir(ev, u), 1.5)


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	super(area, root, rec, mat)
	SkinKit.painting = null
	var r: float = area.radius
	for i in int(TONES):
		WaveFx.roll(root, BRASS, [[r * 0.94, 0.75, 0.26 * i]], 0.34, {"waves": 9.0, "depth": 0.75, "run": 0.8, "veil": 0.5, "swell": Vector2(0.35, 1.0)})
	# The ship rides it out in the middle.
	Radio.ship(root, Vector3(-1.1, 1.0, -r * 0.42), Vector3(1, 0, 0.15).normalized(), 1.7, 1.0, ["6A4418", "FFC868", "FFFBEA"])


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape == "noise_wall":
		super(node, rec, w)
		SkinKit.painting = null
		Radio.ship(node, Vector3(0, 0.0, 0.35), Vector3(0, 0, 1), 1.6, 60.0, ["6A4418", "FFC868", "FFFBEA"])
		return
	SkinKit.painting = null
	# Rings one behind the other, the first the biggest, like swell coming in.
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	var rows := []
	var arcs := []
	for i in 4:
		rows.append([Transform3D(across * Basis.from_scale(Vector3(1.0 - 0.16 * i, 1, 0.8 - 0.12 * i) * w * 0.85), Vector3(0, 0.08 * sin(i * 1.7), w * 0.7 - 0.42 * i)), 0.0, 0.17 - 0.025 * i])
		if i < 3:
			arcs.append([Transform3D(Basis.from_scale(Vector3.ONE * w * (0.75 + 0.34 * i)), Vector3(0, 0, -0.1 - 0.12 * i)), 0.0, 0.14])
	StrandFx.up(node, StrandFx.hoop(), BRASS, rows, 60.0, {"taper": 0.0, "wriggle": 0.05, "wriggle_size": 2.0, "strength": 1.2})
	StrandFx.up(node, StrandFx.arc(1.5), DIM, arcs, 60.0, {"taper": 0.5})
	blocks(node, [[Vector3(0, 0, w * 0.55), Vector3.ONE * w * 0.42, 0.0], [Vector3(0, 0, w * 0.1), Vector3.ONE * w * 0.28, 0.0], [Vector3(0, 0, -w * 0.3), Vector3.ONE * w * 0.18, 0.0]], 60.0, 0.0, FOAM)
	TrackFx.shot(node, 1.1, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		StrandFx.up(root, StrandFx.hoop(), DIM, [[Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3.ONE * w * 0.7), Vector3(0, 1.0, 0)), 0.0, 0.10]], 0.42, {"swell": Vector2(1.0, 1.5), "taper": 0.0})
		if n % 3 == 1:
			Radio.feathers(root, Vector3(0, 1.0, 0), 2, 0.8, 0.5, 0.3, 0.7), 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	SkinKit.painting = null
	Radio.feathers(root, Vector3.ZERO, 6 if rec.key != "wiretap:R" else 11, 2.0, 1.4, 0.36 * sc, 0.85)
	StrandFx.up(root, StrandFx.hoop(), BRASS, [[Transform3D(StrandFx.facing(Vector3.ZERO, 1.0).basis * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3.ZERO), 0.0, 0.16]], 0.36, {"taper": 0.0, "swell": Vector2(0.3, 1.1)})


# ---------------------------------------------------------------- basic attack

## One of the parrot's feathers, thrown like a dart, with a ring on its tail.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	var lie := Basis(Vector3.RIGHT, PI / 2.0)
	PropFx.play(node, Radio.feather(), 2, HandShots.FLIGHT, 1.0, func(i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, PI / 2.0 * i + 6.0 * t) * lie * Basis.from_scale(Vector3(0.72, 0.85, 0.72)), Vector3(0, 0, -0.42)), {"metal": 0.35, "rough": 0.4, "glow": 1.3})
	StrandFx.up(node, StrandFx.hoop(), BRASS, [[Transform3D(lie * Basis.from_scale(Vector3.ONE * 0.24), Vector3(0, 0, -0.10)), 0.0, 0.09], [Transform3D(lie * Basis.from_scale(Vector3.ONE * 0.17), Vector3(0, 0, -0.34)), 0.0, 0.07]], HandShots.FLIGHT, {"taper": 0.0})
	HandShots.streak(node, BRASS, 0.8, 0.12, Vector3(0, 0, -0.1), 8.0)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, BRASS, 0.32, 0.24)
	HandShots.hoop(f, DIM, 0.20, 0.24, 0.24, 0.08, 0.04)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	StrandFx.up(root, StrandFx.hoop(), BRASS, [[Transform3D(StrandFx.facing(Vector3.ZERO, 1.0).basis * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.5), Vector3.ZERO), 0.0, 0.13]], 0.28, {"taper": 0.0, "swell": Vector2(0.2, 1.1)})
	Radio.feathers(root, Vector3.ZERO, 3, 1.4, 1.0, 0.26, 0.6)


# ------------------------------------------------------------------- the tapes

func _dye(t: Tape) -> void:
	# Two rope ends in place of tape.
	t.edge = Color("FFCB70")
	t.dark = Color("7A5430")
	t.light = Color("C89A60")


## The parrot waits where the pulse left, looking down the same line.
func echo_mark(zone: KitZone) -> Node3D:
	SkinKit.painting = null
	var root := Node3D.new()
	zone.add_child(root)
	var way: Vector3 = zone.dir if zone.dir.length() > 0.1 else Vector3.BACK
	blocks(root, [[Vector3.ZERO, Vector3(0.34, 0.30, 0.34), 0.0], [Vector3(0.30, 0, 0.12), Vector3(0.18, 0.14, 0.18), 0.05], [Vector3(-0.26, 0, -0.16), Vector3(0.18, 0.18, 0.18), 0.08]], zone.left, 0.0, FOAM)
	Radio.perch(root, Vector3(0, 0.30, 0), way, 0.95, zone.left)
	StrandFx.up(root, StrandFx.line(), DIM, [[Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(1, 2.6, 1)), Vector3(0, 0.06, 0)), 0.0, 0.1]], zone.left, {"beads": 5.0, "bead_speed": 2.5, "taper": 0.3})
	StrandFx.up(root, StrandFx.hoop(), DIM, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.6), Vector3(0, 0.05, 0)), 0.0, 0.09]], zone.left, {"taper": 0.0, "beads": 4.0})
	return root


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"q_repeat":
			# It squawks the pulse out after him.
			SkinKit.painting = null
			var way := Vector3(float(ev.get("px", 0.0)), 0, float(ev.get("pz", 1.0))).normalized()
			_call(root, Vector3(0, 0.95, 0), way, 1.35)
			Radio.perch(root, Vector3(0, 0.30, 0), way, 1.15, 0.45, true)
			Radio.feathers(root, Vector3(0, 0.8, 0), 6, 1.6, 1.5, 0.32, 0.9)
			return
	super(what, ev, u, target, root, rec)
	SkinKit.painting = null
	match what:
		"passive":
			_swell(root, 1.1, 0.5, 2, 0.5, 0.0, true)
		"bite_hit":
			Radio.feathers(root, Vector3(0, 1.1, 0), 5, 1.7, 1.4, 0.34, 0.8)
		"played":
			# The other ship's song, over his own set.
			_swell(root, 2.2, 0.8, 3, 0.8)
			Radio.ship(root, Vector3(-1.5, 0.9, -0.9), Vector3(1, 0, 0.2).normalized(), 1.3, 1.2, ["6A4418", "FFC868", "FFFBEA"])


# --------------------------------------------------------- recall and death

## Both have gone up the mast as lines of static: what leaves its tip rolls out.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var top := 1.9 * sc
	var rows := []
	for i in 6:
		rows.append([Transform3D(Basis.from_scale(Vector3(0.30 - 0.03 * i, 1, 0.22 - 0.02 * i) * sc), Vector3(0, top + 0.10 * i, 0)), 0.045 * i, 0.10])
	StrandFx.up(root, StrandFx.hoop(), BRASS, rows, 0.6, {"climb": 3.4, "swell": Vector2(1.0, 0.4), "taper": 0.0, "wriggle": 0.05})
	WaveFx.roll(root, BRASS, [[1.3 * sc, 0.5 * sc, 0.0], [1.8 * sc, 0.45 * sc, 0.14], [2.3 * sc, 0.4 * sc, 0.28]], 0.65, {"waves": 8.0, "depth": 0.7, "veil": 0.5, "foot": top - 0.2})
	Radio.feathers(root, Vector3(0, 1.4, 0) * sc, 4, 0.8, 0.8, 0.32 * sc, 1.2)
	return true


## The horn runs down (0 to 1.1 s): each ring comes later, lower and smaller
## than the last. The parrot lands on the hat and loses a few feathers.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	for i in 4:
		WaveFx.roll(root, DIM, [[(1.5 - 0.3 * i) * sc, (0.65 - 0.13 * i) * sc, [0.0, 0.26, 0.62, 1.10][i]]], 0.5 + 0.08 * i, {"waves": 9.0 - 2.0 * i, "depth": 0.7, "run": 0.9 - 0.22 * i, "veil": 0.5})
	MomentKit.later(root, 1.28, func() -> void:
		Radio.feathers(root, Vector3(0, 0.9, 0) * sc, 3, 0.9, 1.0, 0.34 * sc, 1.2))
	MomentKit.later(root, AFTER, func() -> void:
		var bits := []
		for i in 9:
			var a := TAU * RiseFx.odd(i * 7)
			bits.append([Vector3(cos(a), 0, sin(a)) * sc * (0.15 + 0.55 * RiseFx.odd(i)), Vector3.ONE * (0.10 + 0.12 * RiseFx.odd(i * 3)) * sc, 0.03 * i])
		blocks(root, bits, 0.55, 2.0, FOAM))
	return true
