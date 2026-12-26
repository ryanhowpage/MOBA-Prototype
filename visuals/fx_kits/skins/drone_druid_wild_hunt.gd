extends "res://visuals/fx_kits/drone_druid.gd"
## Wild Hunt (Flagship, Drone Druid): wolves of pale light and drifting
## leaves. Each brood has a pack of its own color: pale green water for the
## Bramble, harvest gold for the Hornet, moon silver for the Carapace. The
## pack grows with the form. Every reach, width and time is his own.

## Seconds into a death when its last effects start: the body stays until 1.75.
const LAST := 1.55
const Shapes := preload("res://visuals/fx_kits/skins/oaths_crowds.gd")
## [shade, body, rim] of each brood's wolves.
const PACKS := [["2C7F92", "9FE9E2", "F2FFFB"], ["8A5E1A", "FFDD94", "FFF9E6"], ["565E6E", "DCE3EC", "FFFFFF"]]
## Halo, body and heart of their light.
const LIGHTS := [["1F7F88", "A6EFE6", "FFFFFF"], ["A8741A", "FFDC8C", "FFFBEA"], ["6A7284", "E2E8F0", "FFFFFF"]]
const MIST := [Color("56666A"), Color("D8E8E4")]

var _form := 1


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/drone_druid_wild_hunt.gdshader")


func _grown(rec: Dictionary) -> void:
	_form = clampi(int(rec.get("skin_form", 1)), 1, 3)


## `count` wolves running laps on the deck round `root`.
func _pack(root: Node3D, brood: int, count: int, r: float, size: float, life: float, lap := 1.0, from := 0.35) -> void:
	Shapes.hunt(root, count, life, func(i: int, t: float) -> Vector4:
		var a := TAU * (float(i) / count + t / lap)
		var far := r * lerpf(from, 1.0, 1.0 - exp(-6.0 * t))
		return Vector4(sin(a) * far, 0.03 + 0.05 * absf(sin(t * 9.0 + i)), cos(a) * far, size), PACKS[brood])


func _blow(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.24, life := 1.2) -> void:
	Shapes.leaves(root, at, count * _form, out, up, size, life)


func _hoop(root: Node3D, brood: int, r: float, wide: float, life: float) -> void:
	StrandFx.up(root, StrandFx.hoop(), LIGHTS[brood], [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.25, 0)), 0.0, wide]], life, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_grown(rec)
	var brood := _brood(rec)
	match rec.ground:
		"broodshift":
			# All three packs cross in front of him.
			for i in 3:
				_pack(root, i, _form, (0.95 + 0.3 * i) * sc, 0.6 * sc, 0.9, 0.9 + 0.15 * i)
			_blow(root, 9, Vector3(0, 0.7, 0) * sc, 1.8, 2.4)
		"hive":
			_pack(root, 0, 1 + _form, 1.0 * sc, 0.6 * sc, 0.9)
			_blow(root, 6, Vector3(0, 0.6, 0) * sc, 1.4, 1.8)
		_:
			_pack(root, brood, 1 + _form, 1.05 * sc, 0.68 * sc, 0.8, 0.8)
			_hoop(root, brood, 1.3 * sc, 0.2, 0.5)
			_blow(root, 6, Vector3(0, 0.6, 0) * sc, 1.6, 2.2)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_grown(rec)
	if not rec.ground in ["overrun", "crossfire", "bombard"]:
		super(ev, u, root, rec)
		return
	var brood := _brood(rec)
	var prey = ev.get("tgt")
	if not AbilityFx.viewer_sees(prey):
		return
	# The hunt goes for whoever he set it on, his minions' wolves with it.
	var pack := [[Vector3(0, 0, 0.5), 0.95]]
	for i in 2 * _form:
		var side := 1.0 if i % 2 == 0 else -1.0
		pack.append([Vector3(side * (0.5 + 0.22 * (i / 2)), 0, -0.45 * (i / 2) - 0.15), 0.78 - 0.05 * (i / 2)])
	Shapes.chase(u.global_position, prey, u.team, pack, PACKS[brood], 0.45, 0.95)
	for m in _minions(u, brood):
		Shapes.chase(m.global_position, prey, u.team, [[Vector3.ZERO, 0.6]], PACKS[brood], 0.5, 0.9)
		if rec.ground == "bombard":
			var on := AbilityFx.attach_root(m, 1.7)
			if on != null:
				_harden(on, brood, m.radius)


## A wolf leaps up out of the leaves where the new one is.
func _hatch(root: Node3D, brood: int) -> void:
	PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(9, 0.5, 0.75, 1.7, 0.5), 0.9, 0.4)
	_hoop(root, brood, 1.6, 0.24, 0.6)
	RayFx.light(root, LIGHTS[brood], [RayFx.column(Vector3.ZERO, 0.8, 3.2)], 0.6, {"floor": 1.3, "power": 0.7})
	_blow(root, 9, Vector3(0, 0.2, 0), 2.0, 3.2, 0.28, 1.5)
	_pack(root, brood, 1 + _form, 1.25, 0.62, 1.4, 1.0, 0.1)


func _harden(root: Node3D, brood: int, r: float) -> void:
	_pack(root, brood, 1 if _form < 3 else 2, r + 0.45, 0.45, 1.4, 0.8)
	_hoop(root, brood, r + 0.5, 0.16, 0.6)
	Shapes.leaves(root, Vector3(0, 0.5, 0), 3 * _form, 1.0, 1.2, 0.2, 1.0)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_grown(rec)
	var brood := _brood(rec)
	# Jaws: two rows of short bright cuts that meet.
	var cuts := []
	for i in 4 + 2 * _form:
		var up := 1.0 if i % 2 == 0 else -1.0
		var x := (float(i / 2) - (1.0 + _form) / 2.0) * 0.3 * sc
		cuts.append([Vector3(x, 0.75 * up * sc, 0.45), Vector3(0, -0.7 * up * sc, 0.1), 0.2 * sc, 0.01 * i])
	RayFx.light(root, LIGHTS[brood], cuts, 0.24, {"tip": 0.1, "taper": 0.9})
	_blow(root, 3, Vector3.ZERO, 1.6, 1.4, 0.2, 0.9)


## Basic attack: one small wolf off the end of the staff, leaves behind it.
func bolt(node: Node3D, rec: Dictionary, u) -> void:
	_grown(rec)
	var brood := _out(u)
	Shapes.runner(node, 0.5, PACKS[brood]).pace = 11.0
	if _form > 2:
		for s: float in [1.0, -1.0]:
			Shapes.runner(node, 0.32, PACKS[brood], Vector3(0.28 * s, -0.04, -0.4)).pace = 11.0
	RayFx.light(node, LIGHTS[brood], [[Vector3(0, 0, -0.1), Vector3(0, 0, -0.9 - 0.25 * _form), 0.3, 0.0]], HandShots.FLIGHT, {"foot": 0.05, "tip": 0.8, "taper": 0.7, "flow": 6.0}).power = 0.6


func loose(f: Node3D, _rec: Dictionary, u) -> void:
	HandShots.hoop(f, LIGHTS[_out(u)], 0.3)


func landed(root: Node3D, _rec: Dictionary, u) -> void:
	HandShots.burst(root, LIGHTS[_out(u)], 6, 0.45, 0.1, 0.26, -0.6)
	Shapes.leaves(root, Vector3.ZERO, 3, 1.2, 1.0, 0.18, 0.7)


## The hunt rides past, and he leaves with it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_grown(rec)
	# He leapt after his two wolves: the rest of the pack circles up behind them.
	var n := 1 + 2 * _form
	Shapes.hunt(root, n, 1.2, func(i: int, t: float) -> Vector4:
		var a := TAU * i / n + 4.2 * t
		var far := (0.75 + 1.1 * t) * sc
		return Vector4(sin(a) * far, (0.1 + 2.0 * t * t) * sc, cos(a) * far, 0.62 * sc))
	PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(8, 0.4 * sc, 0.8 * sc, 1.8, 0.5), 0.8, 0.35)
	Shapes.leaves(root, Vector3(0, 0.9, 0) * sc, 8 * _form, 1.4, 2.6, 0.26, 1.4)
	return true


## The wolves come and sit down round the mask, and fade with it.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_grown(rec)
	# His own two wolves run in and sit by him, so no others come while he lies
	# there: leaves as the mask lands, and the pack runs on when he is gone.
	MomentKit.later(root, 0.5, func() -> void: Shapes.leaves(root, Vector3(0, 0.9, 0) * sc, 4 * _form, 1.3, 1.2, 0.24, 1.4))
	MomentKit.later(root, LAST, func() -> void: _hoop(root, 0, 1.3 * sc, 0.18, 0.7))
	MomentKit.later(root, 1.74, func() -> void:
		var n := 1 + _form
		Shapes.hunt(root, n, 1.0, func(i: int, t: float) -> Vector4:
			var a := TAU * i / n + 0.6 + 0.9 * t
			var far := (0.7 + 3.2 * t * t + 0.6 * t) * sc
			return Vector4(sin(a) * far, 0.05, cos(a) * far, 0.62 * sc))
		PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(7, 0.4 * sc, 0.7 * sc, 1.4, 0.4), 0.8, 0.3))
	return true
