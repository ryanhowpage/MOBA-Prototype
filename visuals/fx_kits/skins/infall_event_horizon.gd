extends "res://visuals/fx_kits/infall.gd"
## Event Horizon: the diver throws dust and pebbles, the nearer one burns gold
## gas, and at the edge light itself bends, in rings that stretch toward the
## middle and stars drawn out to threads. Every width, range and time is
## Infall's own.

const Falling := preload("res://visuals/fx_kits/skins/falling.gd")
## Per form: the light, the dust, a chip of floor, and InfallFx's three colors.
const GASES := [["6E5630", "D0B482", "F8ECD0"], ["9A6A12", "FFC862", "FFF4D2"], ["8A6A2A", "FFE9B4", "FFFFFA"]]
const DUSTS := [["4A3E32", "A8947A"], ["4E3A1C", "C89E58"], ["0C0A08", "5E4E34"]]
const CHIPS := [["7A6A58", "B89C70"], ["5A4630", "FFC862"], ["14110E", "FFE9B4"]]

var form := 1


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/infall_event_horizon.gdshader")
	ring_shader = preload("res://visuals/fx_kits/skins/infall_event_horizon_ring.gdshader")
	mark = Color(1.0, 0.72, 0.30)


func wear(rec: Dictionary) -> void:
	form = clampi(rec.get("skin_form", 1), 1, 3)
	gas = GASES[form - 1]
	dust = DUSTS[form - 1]
	chips = CHIPS[form - 1]
	red = gas
	heat = gas.map(func(c: String) -> Color: return Color(c))
	ember = Color(gas[1])


## Pebbles off the ring.
func _pebbles(root: Node3D, at: Vector3, count: int, out: float, up: float, size := 0.13, aim := Vector3.ZERO) -> void:
	var opts := {"out": out, "up": up, "size": size, "life": 0.75, "heat": 0.05}
	if aim != Vector3.ZERO:
		opts["aim"] = aim
	TossFx.fling(root, BeltFx.rock(), Color("6E6256"), Color("C8B08A"), count, at, opts)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	wear(rec)
	super(root, rec, sc)
	var chest := CHEST * sc
	var big: bool = rec.ground == "last_ring"
	if form == 1:
		_pebbles(root, chest * 0.8, 9 if big else 5, 2.6 if big else 1.8, 1.6)
	elif form == 2:
		# Light bent up over her head.
		StrandFx.up(root, StrandFx.hoop(), gas, [[Falling.upright(chest) * Transform3D(Basis.from_scale(Vector3.ONE * (1.7 if big else 1.15) * sc), Vector3.ZERO), 0.0, 0.16]], 0.5, {"swell": Vector2(0.4, 1.0), "taper": 0.0, "wriggle": 0.04})
	else:
		Falling.threads(root, chest, gas, 20 if big else 11, (5.0 if big else 2.4) * sc, 0.7 if big else 0.5, 0.07)
		Falling.well(root, Falling.upright(chest), gas, 4 if big else 2, (2.4 if big else 1.5) * sc, 0.55, 0.11)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	wear(rec)
	super(ev, u, root, rec)
	if rec.ground != "torn":
		return
	var dir := AbilityFx.aim_dir(ev, u)
	var a: AbilityData = u.abilities.get("Q")
	var reach: float = maxf(float(ev.get("rng", 0.0)), 0.0)
	if reach <= 0.0:
		reach = a.cast_range if a != null else 4.0
	if form == 1:
		_pebbles(root, CHEST * 0.8 + dir * 1.4, 9, 4.5, 1.4, 0.15, dir)
		return
	# Thin arcs of light run ahead of the strip, each a little shorter.
	var half := deg_to_rad(a.cone_angle if a != null else 120.0)
	var bent := []
	for i in 2 if form == 2 else 4:
		bent.append([Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)) * Basis.from_scale(Vector3.ONE * reach * (0.97 - 0.17 * i)), Vector3(0, 0.5 + 0.1 * i, 0)), 0.04 * i, 0.16 - 0.025 * i])
	StrandFx.up(root, StrandFx.arc(half), gas, bent, 0.5, {"draw_time": 0.16, "swell": Vector2(1.0, 0.72) if form == 3 else Vector2.ONE})


func _clock(root: Node3D, sc: float) -> void:
	super(root, sc)
	if form == 3:
		Falling.threads(root, Vector3(0, 1.25 * sc, 0), gas, 12, 1.9 * sc, 1.1, 0.06, 0.2, 0.1, 0.3)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	wear(rec)
	super(root, rec, sc, u, src)
	match form:
		1:
			_pebbles(root, Vector3.ZERO, 4, 1.6, 1.8, 0.11)
		3:
			Falling.threads(root, Vector3.ZERO, gas, 9, 1.4 * sc, 0.4, 0.05)


func dash(u, rec: Dictionary) -> bool:
	wear(rec)
	return super(u, rec)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	wear(rec)
	super(what, ev, u, target, root, rec)
	if what == "e_land":
		var r := float(ev.get("r", 2.2))
		match form:
			1:
				_pebbles(root, Vector3(0, 0.2, 0), 11, 2.8, 2.8, 0.16)
			2:
				Falling.well(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), gas, 2, r * 0.9, 0.6, 0.16)
			_:
				Falling.well(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), gas, 5, r * 0.96, 0.7, 0.14, 0.08)
				Falling.threads(root, Vector3(0, 0.25, 0), gas, 18, r, 0.6, 0.07, 0.9)
	elif what == "r_cross" and form == 3:
		Falling.threads(root, Vector3(0, 0.9, 0), gas, 12, 2.0, 0.5, 0.07)


## What stands over the floor: pebbles that drift round, gas that curls up, or
## stars on long threads that circle in and never arrive.
func ring_more(z: InfallRing, look: Node3D, rec: Dictionary) -> void:
	wear(rec)
	var life: float = z.total
	if form == 1:
		BeltFx.ring(look, BeltFx.rock(), Color("5E5348"), Color("C8B08A"), 14, z.radius * 0.8, life, {"size": 0.22, "high_at": 0.35, "rough_r": 0.9, "rough_y": 0.3, "speed": 0.35, "glow": 0.05})
		return
	# Light bent up over the middle, as it is over a real one.
	var bent := []
	for i in form - 1:
		bent.append([Falling.upright(Vector3(0, 0.9, 0)) * Transform3D(Basis.from_scale(Vector3.ONE * z.radius * (0.30 - 0.05 * i)), Vector3.ZERO), 0.15 + 0.1 * i, 0.12 - 0.04 * i])
	StrandFx.up(look, StrandFx.hoop(), gas, bent, life, {"draw_time": 0.3, "taper": 0.0, "beads": 2.0, "bead_speed": 0.3, "strength": 0.8})
	if form == 3:
		for n in maxi(int(life / 0.9), 1):
			MomentKit.later(look, 0.9 * n, func() -> void: Falling.threads(look, Vector3(0, 0.5, 0), gas, 10, z.radius * 0.95, 1.5, 0.06, 0.75))


func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	wear(rec)
	var reach := clampf(gap, 1.0, 2.0)
	SlashFx.cut(pivot, gas, 2.0, [[SlashFx.at(0.0, reach, 0.0, 0.22), 0.0, 1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.3 + 0.1 * form})
	var at := Vector3(0, 0, reach)
	match form:
		1:
			_pebbles(pivot, at, 5, 1.8, 1.4, 0.1)
		2:
			StrandFx.up(pivot, StrandFx.arc(1.9), gas, [[SlashFx.at(0.12, reach * 1.05, 0.0, -0.3), 0.04, 0.12]], 0.28, {"draw_time": 0.1})
		_:
			Falling.threads(pivot, at, gas, 9, 1.3, 0.34, 0.06, 0.1)
			AbilityFx.flash(pivot, at, Color(gas[2]), 0.6, 0.16)
	return true


## The last ring has closed to a point. The point goes out, and what light was
## left nearby falls in after it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	wear(rec)
	var at := Vector3(0, 1.0, 0) * sc
	AbilityFx.flash(root, at, Color(gas[2]), (0.8 + 0.25 * form) * sc, 0.35)
	Falling.well(root, Falling.upright(at), gas, form, (0.7 + 0.25 * form) * sc, 0.6, 0.08, 0.1)
	Falling.threads(root, at, gas, 4 + 5 * form, (1.2 + 0.4 * form) * sc, 0.7, 0.05, 0.2, 0.05)
	if form == 1:
		PuffFx.burst(root, Color(dust[0]), Color(dust[1]), PuffFx.disc(5, 0.4 * sc, 0.4 * sc), 0.7, 0.35)
	return true


## The disc stutters and falls inward in three rings; the last of it goes in a
## point when she does.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	wear(rec)
	var low := Vector3(0, 0.55, 0) * sc
	for i in 3:
		MomentKit.later(root, 0.12 + 0.30 * i, func() -> void:
			Falling.well(root, Transform3D(Basis(Vector3.RIGHT, 0.3), low), gas, 1, (1.5 - 0.3 * i) * sc, 0.55, 0.12)
			if form == 1:
				PuffFx.burst(root, Color(dust[0]), Color(dust[1]), PuffFx.ring(6, (1.0 - 0.2 * i) * sc, 0.45 * sc, -0.8, 0.2), 0.6, 0.35))
	if form == 3:
		Falling.threads(root, low, gas, 16, 2.4 * sc, 1.3, 0.06, 0.3, 0.1)
	MomentKit.later(root, 1.55, func() -> void:
		var at := Vector3(0, 0.4, 0) * sc
		AbilityFx.flash(root, at, Color(gas[2]), (0.7 + 0.2 * form) * sc, 0.3)
		Falling.well(root, Falling.upright(at), gas, 1 + form, 0.9 * sc, 0.5, 0.08, 0.06)
		Falling.threads(root, at, gas, 3 + 5 * form, 1.4 * sc, 0.55, 0.05, 0.2)
		if form == 1:
			_pebbles(root, at, 7, 0.9, 0.8, 0.12))
	return true
