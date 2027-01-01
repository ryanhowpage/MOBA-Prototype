extends "res://visuals/fx_kits/corona.gd"
## Sun Eater's effects, which change with her: a yellow sun's gold loops, a red
## giant's tall orange fire, and light falling into a black hole.

## Outer light, body and heart of her fire, by form.
const STAR := [["DE8E00", "FFCB3A", "FFFBE2"], ["DC6E00", "FF961E", "FFE6A6"], ["D07A14", "FFC67A", "FFFFFF"]]
## The thin lines of her field, by form.
const LINES := [["D9A21E", "FFE88C", "FFFFFF"], ["DE7A08", "FFB84E", "FFF3CE"], ["C98A3A", "FFE2B4", "FFFFFF"]]
## How long Supernova's last, silent moment is (s): her star is a point.
const HUSH := 0.1


func _init() -> void:
	shader = preload("res://visuals/fx_kits/skins/corona_sun_king.gdshader")
	grounds = ["afterglow", "sunspot", "coronal_hole", "field_lines", "shockwave"]


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.key:
		"corona:Q":
			_hoops(root, LINES[f], 2, 0.8 * sc, 0.15, 0.4, Vector2(1.0, 0.25), 0.12)
			FlameFx.light(root, STAR[f], FlameFx.ring(5, 0.5 * sc, 0.45, 0.7 * sc), 0.4)
		"corona:W":
			# She throws the loop up out of her lantern.
			_arches(root, STAR[f], 3, 0.35 * sc, 0.9 * sc, 1.9 * sc, 0.45, 0.2)
			FlameFx.light(root, STAR[f], FlameFx.ring(5, 0.4 * sc, 0.5, 1.1 * sc), 0.45)
		"corona:E":
			_hoops(root, LINES[f], 3, 1.7 * sc, 0.45, 0.45, Vector2(1.0, 0.6), 0.14)
		"corona:R":
			_hoops(root, STAR[f], 3, 1.6 * sc, 0.6, 0.6, Vector2(1.0, 0.1), 0.2)
		_:
			FlameFx.light(root, STAR[f], FlameFx.ring(4, 0.5 * sc, 0.55, 0.8 * sc), 0.45)


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var r: float = area.radius
	var wait := maxf(area.delay, 0.05)
	if tel.get("mat") != null:
		tel.mat.set_shader_parameter("star", f + 1)
	if rec.key == "corona:W":
		_drop(tel, f, r, wait)
	elif rec.key == "corona:R":
		_infall(tel, f, r, wait)


## Coronal Drop: a loop of fire climbs off the deck's edge, arches over and
## comes down in the middle as the wait ends.
func _drop(tel: Node3D, f: int, r: float, wait: float) -> void:
	var path := _path(r)
	var ropes := []
	for i in 3:
		ropes.append([Transform3D(Basis(Vector3.UP, 0.10 * (i - 1)) * Basis.from_scale(Vector3(r, r, r)), Vector3.ZERO), 0.03 * i, [0.5, 0.34, 0.26][i]])
	StrandFx.up(tel, _path_mesh(), STAR[f], ropes, wait * 1.9, {"draw_time": wait * 0.97, "beads": 4.0, "bead_speed": 2.4, "taper": 0.0, "wriggle": 0.12 + 0.05 * f, "wriggle_size": 1.8})
	var head := Node3D.new()
	tel.add_child(head)
	head.position = path[0] * r
	OrbFx.hang(head, OrbFx.ECLIPSE if f == 2 else OrbFx.SUN, STAR[f], [[Vector3.ZERO, r * [0.17, 0.22, 0.2][f], 0.0]], 60.0, {"dawn": 0.08, "boil": 2.6})
	FlameFx.light(head, STAR[f], [[Vector3(0, -0.1, 0), r * 0.34, r * 0.5, 0.0], [Vector3(0.1, -0.1, 0), r * 0.24, r * 0.36, 0.05]], 60.0)
	var go := head.create_tween()
	go.tween_method(func(u: float) -> void: head.position = _along(path, u) * r, 0.0, 1.0, wait * 0.97)


## Supernova, the whole wait long: the light around falls into the star over
## her head, faster and faster, until for a moment there is only a point.
func _infall(tel: Node3D, f: int, r: float, wait: float) -> void:
	var at := Vector3(0, 2.75, -0.35)
	var last := maxf(wait - HUSH, 0.05)
	var core := OrbFx.hang(tel, OrbFx.ECLIPSE if f == 2 else OrbFx.SUN, STAR[f], [[Vector3.ZERO, [0.62, 0.95, 0.66][f], 0.0]], 60.0, {"dawn": 0.2, "boil": 3.0})
	core.position = at
	core.scale = Vector3.ONE * (0.5 if f == 2 else 1.0)
	var sink := core.create_tween()
	if f == 2:
		# The hole feeds and grows, then shuts.
		sink.tween_property(core, "scale", Vector3.ONE * 1.25, last * 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		sink.tween_property(core, "scale", Vector3.ONE * 0.08, last * 0.2).set_ease(Tween.EASE_IN)
	else:
		sink.tween_interval(last * 0.3)
		sink.tween_property(core, "scale", Vector3.ONE * 0.08, last * 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	# Threads of light spiral in off the deck, all the way through.
	var falls := []
	var count: int = [10, 12, 14][f]
	var each := minf(0.5, last * 0.6)
	for i in count:
		var spin := Basis(Vector3.UP, i * 2.39996)
		falls.append([Transform3D(spin * Basis.from_scale(Vector3(r * 0.82, at.y, r * 0.82)), Vector3(0, 0.05, at.z * 0.5)), (last - each) * i / float(count - 1), 0.2])
	StrandFx.up(tel, _spiral(), STAR[f], falls, each, {"draw_time": each * 0.55, "taper": 1.0, "wriggle": 0.05, "strength": 1.2})
	var hoops := []
	for i in 5:
		hoops.append([Transform3D(Basis(Vector3.RIGHT, 0.14 * (i % 3 - 1)) * Basis.from_scale(Vector3.ONE * r * 0.8), Vector3(0, 0.4 + 0.5 * i, at.z * 0.2 * i)), (last - 0.4) * i / 4.0, 0.2])
	StrandFx.up(tel, StrandFx.hoop(), LINES[f], hoops, 0.4, {"swell": Vector2(1.0, 0.06), "spin": 3.0, "taper": 0.0, "wriggle": 0.05})
	var sparks := AbilityFx.particles(tel, {"tex": "spark", "col": Color(1.8, 1.25, 0.5, 1.0), "ring": [r * 0.45, r * 0.9], "ring_axis": Vector3.UP, "pos": Vector3(0, 1.3, 0),
		"amount": 40, "life": 0.5, "speed": 0.0, "radial": -15.0, "gravity": Vector3(0, 4.0, 0), "size": 0.13})
	if sparks != null:
		sparks.create_tween().tween_callback(sparks.set.bind("emitting", false)).set_delay(maxf(last - 0.4, 0.01))


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	var f := _f(rec)
	var r: float = area.radius
	if mat != null:
		mat.set_shader_parameter("star", f + 1)
	if rec.key == "corona:W":
		# The loop comes down: fire splashes out to the edge and small arches
		# close over whoever is inside.
		OrbFx.hang(root, OrbFx.SUN, STAR[f], [[Vector3(0, 0.4, -0.1), r * 0.36, 0.0]], 0.3, {"dawn": 0.01, "dusk": 0.26, "swell": Vector2(0.5, 1.3), "boil": 3.0})
		var tall: float = [0.6, 0.85, 0.55][f]
		FlameFx.light(root, STAR[f], FlameFx.ring(4, r * 0.22, r * 0.55, r * (tall + 0.2)) + FlameFx.ring(12, r * 0.68, r * 0.42, r * tall, 0.05), 0.75)
		_arches(root, STAR[f], [8, 6, 7][f], r * 0.6, r * 0.62, r * 0.7, 0.9, 0.18, 0.06)
		if f == 2:
			_hoops(root, STAR[f], 2, r * 0.8, 0.2, 0.55, Vector2(1.0, 0.15), 0.2, 0.05)
		_sparks(root, r * 0.4, 26, 5.5)
		return
	if rec.key != "corona:R":
		return
	OrbFx.hang(root, OrbFx.SUN, STAR[f], [[Vector3(0, 1.9, -0.5), r * [0.34, 0.42, 0.30][f], 0.0]], 0.5, {"dawn": 0.02, "dusk": 0.45, "swell": Vector2(0.1, 1.0), "boil": 3.0, "reach": 2.2})
	var rays := []
	for i in 12:
		var a := TAU * (i + 0.5 * RiseFx.odd(i)) / 12.0
		var way := Vector3(cos(a), 0.22 + 0.7 * RiseFx.odd(i * 3) * (1.0 - 0.7 * maxf(sin(a), 0.0)), sin(a)).normalized()
		rays.append([Vector3(0, 1.2, 0) + way * 0.4, way * r * (0.6 + 0.25 * RiseFx.odd(i * 5)), 0.4, 0.02 * (i % 3)])
	RayFx.light(root, STAR[f], rays, 0.5, {"flow": 9.0, "foot": 0.5, "tip": 0.2, "taper": 0.75, "boil": 0.5})
	var high: float = [0.32, 0.52, 0.24][f]
	FlameFx.light(root, STAR[f], FlameFx.ring(7, r * 0.34, r * 0.3, r * (high + 0.14), 0.04) + FlameFx.ring(16, r * 0.76, r * 0.25, r * high, 0.13), 0.85)
	var shell := []
	for i in 3:
		shell.append([Transform3D(Basis(Vector3.UP, i * 2.1) * Basis(Vector3.RIGHT, 0.1 * i) * Basis.from_scale(Vector3.ONE * r * (0.94 - 0.1 * i)), Vector3(0, 0.25 + 0.5 * i, 0)), 0.03 * i, 0.46 - 0.1 * i])
	StrandFx.up(root, StrandFx.hoop(), STAR[f], shell, 0.55, {"swell": Vector2(0.1, 1.0), "taper": 0.0, "wriggle": 0.2, "wriggle_size": 2.2})
	if f == 0:
		_arches(root, STAR[f], 9, r * 0.55, r * 0.34, r * 0.4, 1.0, 0.24, 0.1)
	_sparks(root, r * 0.3, 60, 11.0)
	if f == 2:
		_halo(root, r)


## Black Hole: the burst leaves a bright ring hanging in the air for a second.
func _halo(root: Node3D, r: float) -> void:
	var lean := Transform3D(Basis(Vector3.RIGHT, 0.20) * Basis(Vector3.BACK, -0.12), Vector3(0, 1.35, 0))
	StrandFx.up(root, StrandFx.hoop(), STAR[2], [[lean * Transform3D(Basis.from_scale(Vector3.ONE * r * 0.66), Vector3.ZERO), 0.1, 0.62]], 1.3,
			{"swell": Vector2(0.5, 1.0), "taper": 0.0, "wriggle": 0.02, "spin": 2.5, "beads": 3.0, "bead_speed": 0.8, "bead_power": 0.3, "strength": 1.3})
	StrandFx.up(root, StrandFx.hoop(), LINES[2], [[lean * Transform3D(Basis.from_scale(Vector3.ONE * r * 0.55), Vector3.ZERO), 0.14, 0.22],
			[lean * Transform3D(Basis.from_scale(Vector3.ONE * r * 0.76), Vector3.ZERO), 0.12, 0.18]], 1.26, {"swell": Vector2(0.5, 1.0), "taper": 0.0, "wriggle": 0.03, "spin": -2.0})


## Sunspot: the rim burns for as long as it stays, and low loops leap across it.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	if zone.get("mat") != null:
		zone.mat.set_shader_parameter("star", f + 1)
	# It opens: a ring of light runs out from the middle to the rim.
	StrandFx.up(zone, StrandFx.hoop(), STAR[f], [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.78), Vector3(0, 0.12, 0)), 0.0, 0.26]], maxf(from, 0.1) + 0.35,
			{"swell": Vector2(0.06, 1.0), "taper": 0.0, "wriggle": 0.06})
	var tall: float = [0.5, 0.85, 0.4][f]
	# The tongues alone: a whole fire also lights the deck, and the spot must stay dark.
	FlameFx.light(zone, STAR[f], FlameFx.ring(14, r * 0.72, 0.5, tall, from), last * 1.1, Vector2.ZERO, false)
	if f == 2:
		# Light keeps falling into it.
		var falls := []
		var beat := 0
		while beat * 0.3 < last - 0.6:
			falls.append([Transform3D(Basis(Vector3.RIGHT, 0.08 * (beat % 3 - 1)) * Basis.from_scale(Vector3.ONE * r * 0.74), Vector3(0, 0.16 + 0.1 * (beat % 3), 0)), from + beat * 0.3, 0.16])
			beat += 1
		if not falls.is_empty():
			StrandFx.up(zone, StrandFx.hoop(), LINES[f], falls, 0.85, {"swell": Vector2(1.0, 0.2), "taper": 0.0, "wriggle": 0.05, "spin": 2.0})
		return
	var pieces := []
	var step := 0.42 if f == 0 else 0.6
	var n := 0
	while n == 0 or n * step < last - 0.7:
		var a := n * 2.39996 + 0.6
		var near := maxf(sin(a), 0.0)
		var here := Vector3(cos(a), 0, sin(a)) * r * 0.66
		pieces.append([_stand(here, PI / 2.0 - a + PI / 2.0, r * 0.6, r * (0.5 + 0.25 * RiseFx.odd(n)) * (1.0 - 0.45 * near), 0.1), from + n * step, 0.36])
		n += 1
	StrandFx.up(zone, _arch(), STAR[f], pieces, 1.0, {"draw_time": 0.3, "beads": 2.0, "bead_speed": 1.6, "taper": 0.0, "wriggle": 0.06})


## Flux Shield: bars of light close around her, over her head and under her
## feet, with three hoops holding them together.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var f := _f(rec)
	var bars := []
	var closing := []
	for i in 10:
		var turn := Basis(Vector3.UP, TAU * i / 10.0)
		bars.append([Transform3D(turn * Basis.from_scale(Vector3(0.98, 2.3, 0.98) * sc), Vector3(0, 0.02, 0)), 0.18 + 0.02 * i, 0.13])
		if i % 2 == 0:
			closing.append([Transform3D(turn * Basis.from_scale(Vector3(1.0, 2.2, 1.0) * sc), Vector3(0, 0.02, 0)), 0.02 * i, 0.16])
	StrandFx.up(root, _bar(), LINES[f], closing, 0.4, {"swell": Vector2(1.55, 0.98), "spin": 3.0, "taper": 0.2})
	StrandFx.up(root, _bar(), LINES[f], bars, maxf(life - 0.18, 0.2), {"spin": 0.55, "beads": 1.0, "bead_speed": 0.7, "bead_power": 0.8, "taper": 0.25, "draw_time": 0.25, "wriggle": 0.008})
	var belts := []
	for i in 3:
		var y: float = [0.5, 1.18, 1.86][i]
		var wide: float = [0.86, 1.0, 0.80][i]
		var tip := Basis(Vector3.RIGHT, 0.2 * (i - 1)) if f == 2 else Basis.IDENTITY
		belts.append([Transform3D(tip * Basis.from_scale(Vector3.ONE * wide * sc), Vector3(0, y * sc, 0)), 0.24 + 0.08 * i, 0.2 if i == 1 else 0.13])
	StrandFx.up(root, StrandFx.hoop(), STAR[f], belts, maxf(life - 0.24, 0.2), {"spin": -1.4, "beads": 2.0, "bead_speed": 0.8, "taper": 0.0, "wriggle": 0.015})
	if f == 1:
		FlameFx.light(root, STAR[f], FlameFx.ring(8, 0.8 * sc, 0.45, 0.6 * sc, 0.1), life * 1.05)


func star(rec: Dictionary) -> Array:
	return STAR[_f(rec)]


## Afterglow: her own star, small, circling them, with its field round it.
func glow_look(root: Node3D, life: float, sc: float, rec: Dictionary) -> void:
	var f := _f(rec)
	var seat := glow_seat(root, sc)
	OrbFx.hang(seat, OrbFx.ECLIPSE if f == 2 else OrbFx.SUN, STAR[f], [[Vector3.ZERO, [0.18, 0.26, 0.22][f] * sc, 0.0]], life, {"dawn": 0.2, "boil": 2.6})
	var line := {"spin": 1.8, "beads": 2.0, "bead_speed": 1.2, "taper": 0.0, "wriggle": 0.02}
	StrandFx.up(seat, StrandFx.hoop(), LINES[f], [[Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * 0.36 * sc)), 0.1, 0.12]], life, line)
	StrandFx.up(root, StrandFx.hoop(), LINES[f], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.75 * sc), Vector3(0, 0.25, 0)), 0.0, 0.16]], life, line)


## Flux Shield's flare: the bars fly out to the edge; a black hole's fall in
## first.
func flare_out(root: Node3D, rec: Dictionary, r: float, strong: float) -> void:
	var f := _f(rec)
	_hoops(root, STAR[f], 3, r * 0.94, 0.2, 0.55, Vector2(0.15, 1.0), 0.24 + 0.1 * strong)
	FlameFx.light(root, STAR[f], FlameFx.ring(12, r * 0.76, r * 0.26, r * [0.24, 0.42, 0.2][f] * (1.0 + 0.6 * strong), 0.06), 0.6)
	if f < 2:
		_arches(root, STAR[f], 7, r * 0.55, r * 0.4, r * 0.4, 0.6, 0.18, 0.03)
	else:
		_hoops(root, LINES[f], 2, r * 0.9, 0.3, 0.3, Vector2(1.0, 0.1), 0.16)
	_sparks(root, r * 0.3, 18 + roundi(26 * strong), 6.0)


func hit(root: Node3D, rec: Dictionary, sc: float, u, _src) -> void:
	if rec.key != "corona:Q" and AbilityFx._ok(u):
		_sparks(root, 0.35 * sc, 14, 3.5)


## Afterglow: a small arch of fire closes over whoever she seared; in Black
## Hole form a hoop of light falls into them.
func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var sc: float = AbilityFx._scale(target)
	if f == 2:
		_hoops(root, STAR[f], 2, 0.95 * sc, 0.6 * sc, 0.45, Vector2(1.0, 0.1), 0.16)
	else:
		_arches(root, STAR[f], 3, 0.45 * sc, 0.8 * sc, 1.2 * sc, 0.5, 0.18)
	FlameFx.light(root, STAR[f], FlameFx.ring(4, 0.42 * sc, 0.5, (0.8 + 0.35 * (f % 2)) * sc), 0.45)
	return true


## Basic attack: a bead of the star in her lantern, with a ring round it.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	OrbFx.hang(node, OrbFx.ECLIPSE if f == 2 else OrbFx.SUN, STAR[f], [[Vector3(0, 0, 0.12), 0.13 if f == 1 else 0.11, 0.0]], HandShots.FLIGHT, {"dawn": 0.02, "boil": 2.6})
	var spin := HandShots.spinner(node, 7.0)
	StrandFx.up(spin, StrandFx.hoop(), LINES[f], [[Transform3D(Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3.ONE * 0.24), Vector3(0, 0, 0.12)), 0.0, 0.08]], HandShots.FLIGHT, {"taper": 0.0})
	HandShots.streak(node, STAR[f], 0.9 if f != 1 else 1.2, 0.22, Vector3(0, 0, 0.1))
	if f == 1:
		HandShots.flame(node, STAR[f], [[Vector3.ZERO, 0.24, 0.6, Vector3.FORWARD], [Vector3(0.05, 0, 0), 0.16, 0.42, Vector3.FORWARD]], HandShots.FLIGHT)


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	HandShots.burst(at, STAR[_f(rec)], 7, 0.45, 0.12, 0.2)
	HandShots.hoop(at, LINES[_f(rec)], 0.32)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	HandShots.burst(root, STAR[f], 7, 0.5, 0.13, 0.26, -0.6)
	if f == 2:
		StrandFx.up(root, StrandFx.hoop(), STAR[f], [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * 0.5), Vector3.ZERO), 0.0, 0.12]], 0.3, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
	else:
		OrbFx.hang(root, OrbFx.SUN, STAR[f], [[Vector3.ZERO, 0.2, 0.0]], 0.22, {"dawn": 0.01, "dusk": 0.18, "swell": Vector2(0.4, 1.2), "boil": 3.0})


# ----------------------------------------------------------------- pieces

## `count` flat hoops, one above the other from `y`, going from the first to
## the second share of `r` in `swell`.
func _hoops(root: Node3D, colors: Array, count: int, r: float, y: float, life: float, swell: Vector2, width: float, delay := 0.0) -> void:
	var out := []
	for i in count:
		out.append([Transform3D(Basis(Vector3.RIGHT, 0.12 * (i % 2)) * Basis.from_scale(Vector3.ONE * r), Vector3(0, y * (i + 1), 0)), delay + 0.06 * i, width])
	StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"swell": swell, "taper": 0.0, "spin": 2.0, "wriggle": 0.04})


## `count` arches standing in a ring, their feet along it.
func _arches(root: Node3D, colors: Array, count: int, r: float, wide: float, tall: float, life: float, width: float, delay := 0.0) -> void:
	var out := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i + count)) / count
		var near := maxf(sin(a), 0.0)
		out.append([_stand(Vector3(cos(a), 0, sin(a)) * r, PI / 2.0 - a + 0.5 * (RiseFx.odd(i * 7) - 0.5), wide * (0.8 + 0.4 * RiseFx.odd(i * 3)),
			tall * (0.75 + 0.5 * RiseFx.odd(i * 5)) * (1.0 - 0.45 * near), 0.35), delay + 0.05 * (i % 3), width * 1.6])
	StrandFx.up(root, _arch(), colors, out, life, {"draw_time": 0.16, "beads": 2.0, "bead_speed": 2.0, "taper": 0.0, "wriggle": 0.07})


## An arch standing at `here`, turned `turn`, tipped `lean` away from the middle.
static func _stand(here: Vector3, turn: float, wide: float, tall: float, lean: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3(wide, tall, 1)), here)


func _sparks(root: Node3D, r: float, count: int, speed: float) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.9, 1.3, 0.45, 1.0), "sphere": r, "pos": Vector3(0, 0.6, 0), "amount": count, "life": 0.65,
		"speed": speed, "dir": Vector3.UP, "spread": 70.0, "gravity": Vector3(0, -9.0, 0), "size": 0.12, "once": true})


static func _strip(key: String, make: Callable) -> ArrayMesh:
	if not StrandFx._meshes.has(key):
		StrandFx._meshes[key] = StrandFx.strip(make.call())
	return StrandFx._meshes[key]


## An arch one unit wide and one tall, both feet on the deck.
static func _arch() -> ArrayMesh:
	return _strip("sun_king_arch", func() -> Array:
		return range(25).map(func(i: int) -> Vector3: return Vector3(-0.5 * cos(PI * i / 24.0), sin(PI * i / 24.0), 0)))


## Coronal Drop's way for a circle one unit in radius: up from inside its far
## edge, over, and down onto the middle.
static func _path(_r := 1.0) -> Array:
	return range(33).map(func(i: int) -> Vector3:
		var a := PI * i / 32.0
		return Vector3(-0.34 - 0.40 * cos(a), 1.55 * sin(a) + 0.05, -0.42 * (1.0 - i / 32.0)))


static func _path_mesh() -> ArrayMesh:
	return _strip("sun_king_path", func() -> Array: return _path())


## The point `u` (0 to 1) of the way along `path`.
static func _along(path: Array, u: float) -> Vector3:
	var x := clampf(u, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(x), path.size() - 2)
	return (path[i] as Vector3).lerp(path[i + 1], x - i)


## From the edge of a unit circle on the deck, round and up into the point one
## unit above its middle.
static func _spiral() -> ArrayMesh:
	return _strip("sun_king_spiral", func() -> Array:
		return range(29).map(func(i: int) -> Vector3:
			var t := i / 28.0
			var r := pow(1.0 - t, 0.8)
			return Vector3(cos(t * 2.6) * r, t * t * (1.6 - 0.6 * t), sin(t * 2.6) * r)))


## One bar of the cage: from over her head, out round her side, in at her feet.
static func _bar() -> ArrayMesh:
	return _strip("sun_king_bar", func() -> Array:
		return range(29).map(func(i: int) -> Vector3:
			var a := PI * (0.02 + 0.96 * i / 28.0)
			return Vector3(pow(sin(a), 0.62), 0.5 + 0.5 * cos(a), 0)))
