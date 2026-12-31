extends FxKit
## Corona's effects: plasma held in magnetic loops. It arches off the deck,
## beads run along it, and at the end the whole star goes.

## Outer glow, body and heart of the plasma, and of the field that holds it.
const PLASMA := ["D08A00", "FFE030", "FFFFE4"]
const FIELD := ["C9A400", "FFF07A", "FFFFFF"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/corona.gdshader")
	grounds = ["afterglow", "sunspot", "coronal_hole", "field_lines", "shockwave"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"corona:Q":
			_loops(root, 4, 0.55 * sc, 0.9 * sc, 1.0 * sc, 0.5)
		"corona:W":
			# It is thrown up out of her hands.
			_loops(root, 5, 0.6 * sc, 0.8 * sc, 0.8 * sc, 0.5)
			RayFx.light(root, PLASMA, [RayFx.column(Vector3(0, 0.4, 0), 0.5 * sc, 7.0)], 0.4, {"flow": 7.0, "floor": 0.6 * sc})
		"corona:E":
			_loops(root, 7, 0.8 * sc, 0.75 * sc, 1.1 * sc, 0.6)
		"corona:R":
			_loops(root, 6, 0.75 * sc, 0.9 * sc, 1.5 * sc, 0.7)
		_:
			FlameFx.light(root, PLASMA, FlameFx.ring(4, 0.5 * sc, 0.6, 0.8 * sc), 0.45)


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var r: float = area.radius
	var wait := maxf(area.delay, 0.05)
	if rec.key == "corona:W":
		# The drop gathers high up and comes down on the spot.
		var from := Vector3(0, 3.5, -r * 0.5)
		var star := OrbFx.hang(tel, OrbFx.SUN, PLASMA, [[Vector3.ZERO, r * 0.26, 0.0]], 60.0, {"dawn": wait * 0.5, "boil": 2.0})
		star.position = from
		var fall := star.create_tween()
		fall.tween_property(star, "position", from + Vector3(0, 0.5, 0), wait * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		fall.tween_property(star, "position", Vector3(0, 0.4, 0), wait * 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		FlameFx.light(star, PLASMA, [[Vector3.ZERO, r * 0.62, r * 1.1, wait * 0.5], [Vector3(0.12, 0, 0), r * 0.4, r * 0.85, wait * 0.5]], 60.0)
		return
	# The star over her head burns through its fuel and falls in on itself.
	var core := OrbFx.hang(tel, OrbFx.SUN, PLASMA, [[Vector3.ZERO, 0.85, 0.0]], 60.0, {"dawn": 0.25, "boil": 2.5})
	core.position = Vector3(0, 3.3, -0.4)
	var sink := core.create_tween()
	sink.tween_interval(wait * 0.35)
	sink.tween_property(core, "scale", Vector3.ONE * 0.22, wait * 0.65).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	var hoops := []
	for i in 4:
		hoops.append([Transform3D(Basis(Vector3.RIGHT, 0.25 * (i % 2)) * Basis.from_scale(Vector3.ONE * r * 0.62), Vector3(0, 0.5 + 0.7 * i, -0.1 * i)), wait * 0.16 * i, 0.22])
	StrandFx.up(tel, StrandFx.hoop(), FIELD, hoops, wait * 0.5, {"swell": Vector2(1.0, 0.12), "spin": 2.0, "taper": 0.0, "wriggle": 0.08})
	AbilityFx.particles(tel, {"tex": "dot", "col": Color(1.6, 1.4, 0.6, 1.0), "ring": [r * 0.55, r * 0.85], "ring_axis": Vector3.UP, "pos": Vector3(0, 1.4, 0),
		"amount": 34, "life": 0.55, "speed": 0.0, "radial": -14.0, "gravity": Vector3(0, 3.0, 0), "size": 0.13})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if rec.key == "corona:W":
		OrbFx.hang(root, OrbFx.SUN, PLASMA, [[Vector3(0, 0.5, -0.1), r * 0.42, 0.0]], 0.35, {"dawn": 0.01, "dusk": 0.3, "swell": Vector2(0.6, 1.3), "boil": 3.0})
		# Plasma splashes up in a crown, then arches back into the deck.
		FlameFx.light(root, PLASMA, FlameFx.ring(4, r * 0.25, r * 0.6, r * 0.85) + FlameFx.ring(11, r * 0.66, r * 0.5, r * 0.62, 0.05), 0.7)
		_loops(root, 9, r * 0.62, r * 0.6, r * 0.62, 0.95, 0.08)
		_sparks(root, r * 0.4, 26, 5.5)
		return
	# Supernova: a white flash the size of a house, filaments and torn loops
	# thrown outward behind it.
	OrbFx.hang(root, OrbFx.SUN, PLASMA, [[Vector3(0, 2.5, -0.9), r * 0.36, 0.0]], 0.5, {"dawn": 0.02, "dusk": 0.45, "swell": Vector2(0.12, 1.0), "boil": 3.0, "reach": 2.2})
	var rays := []
	for i in 11:
		var a := TAU * (i + 0.5 * RiseFx.odd(i)) / 11.0
		var way := Vector3(cos(a), 0.28 + 0.75 * RiseFx.odd(i * 3) * (1.0 - 0.7 * maxf(sin(a), 0.0)), sin(a)).normalized()
		rays.append([Vector3(0, 1.3, 0) + way * 0.5, way * r * (0.62 + 0.25 * RiseFx.odd(i * 5)), 0.42, 0.02 * (i % 3)])
	RayFx.light(root, PLASMA, rays, 0.5, {"flow": 9.0, "foot": 0.5, "tip": 0.2, "taper": 0.75, "boil": 0.5})
	FlameFx.light(root, PLASMA, FlameFx.ring(7, r * 0.36, r * 0.32, r * 0.46, 0.04) + FlameFx.ring(16, r * 0.76, r * 0.26, r * 0.3, 0.14), 0.85)
	_loops(root, 8, r * 0.55, r * 0.34, r * 0.4, 1.0, 0.1)
	var shell := []
	for i in 3:
		shell.append([Transform3D(Basis(Vector3.UP, i * 2.1) * Basis(Vector3.RIGHT, 0.12 * i) * Basis.from_scale(Vector3.ONE * r * (0.94 - 0.1 * i)), Vector3(0, 0.25 + 0.55 * i, 0)), 0.03 * i, 0.5 - 0.1 * i])
	StrandFx.up(root, StrandFx.hoop(), PLASMA, shell, 0.55, {"swell": Vector2(0.15, 1.0), "taper": 0.0, "wriggle": 0.22, "wriggle_size": 2.2})
	_sparks(root, r * 0.3, 60, 11.0)


## Sunspot: loops of plasma arch over the spot, tear and are thrown up again.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	var each := 1.1
	var pieces := []
	var beat := 0
	while beat == 0 or beat * 0.34 < last - 0.5:
		var a := beat * 2.39996 + 0.6
		var near := maxf(sin(a), 0.0)
		var tall := r * (0.62 + 0.35 * RiseFx.odd(beat)) * (1.0 - 0.45 * near)
		var here := Vector3(cos(a), 0, sin(a)) * r * (0.55 + 0.14 * RiseFx.odd(beat * 3))
		pieces.append([_stand(here, PI / 2.0 - a + 0.5 * (RiseFx.odd(beat * 7) - 0.5), r * 0.62, tall, 0.35), from + beat * 0.34, 0.5])
		beat += 1
	StrandFx.up(zone, loop(), PLASMA, pieces, each, {"draw_time": 0.3, "beads": 2.0, "bead_speed": 1.6, "taper": 0.0, "wriggle": 0.07})
	StrandFx.up(zone, loop(), FIELD, pieces.map(func(p: Array) -> Array: return [p[0] * Transform3D(Basis.from_scale(Vector3(0.62, 0.66, 1)), Vector3.ZERO), p[1] + 0.08, 0.28]),
		each * 0.9, {"draw_time": 0.3, "beads": 2.0, "bead_speed": -1.6, "taper": 0.0, "wriggle": 0.06})
	FlameFx.light(zone, PLASMA, FlameFx.ring(12, r * 0.74, 0.6, 0.62, from), last * 1.1)


## Flux Shield: her own magnetic field, the lines leaving over her head and
## coming back in at her feet, with plasma caught in it.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	var lines := []
	var inner := []
	for i in 8:
		var turn := Basis(Vector3.UP, TAU * i / 8.0)
		lines.append([Transform3D(turn * Basis.from_scale(Vector3(1.2, 2.3, 1.2) * sc), Vector3(0, 0.02, 0)), 0.03 * i, 0.17])
		if i % 2 == 0:
			inner.append([Transform3D(turn * Basis(Vector3.UP, 0.4) * Basis.from_scale(Vector3(0.78, 2.05, 0.78) * sc), Vector3(0, 0.1, 0)), 0.03 * i, 0.12])
	StrandFx.up(root, field_line(), FIELD, lines, life, {"spin": 0.9, "beads": 2.0, "bead_speed": 0.9, "bead_power": 1.4, "taper": 0.4, "draw_time": 0.3, "wriggle": 0.02})
	StrandFx.up(root, field_line(), PLASMA, inner, life, {"spin": -1.3, "beads": 3.0, "bead_speed": -1.1, "bead_power": 1.4, "taper": 0.4, "draw_time": 0.3, "wriggle": 0.03})
	FlameFx.light(root, PLASMA, FlameFx.ring(8, 0.8 * sc, 0.55, 0.55 * sc, 0.1), life * 1.1)


## Outer glow, body and heart of her fire.
func star(_rec: Dictionary) -> Array:
	return PLASMA


## Flux Shield (abilities/kits/corona_kit.gd): the cage on her, and on the deck
## how far its flare will reach.
func flux_look(z: CoronaKit.Flux, rec: Dictionary, _delta: float) -> void:
	if not z.has_meta("floor"):
		var floor_ := AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.radius, Color(star(rec)[1]), "field_lines")
		AbilityFx.mark_zone(floor_, z.team, null)
		floor_.set_shader_parameter("intensity", 0.35)
		z.set_meta("floor", floor_)
		if is_instance_valid(z.host):
			aura(OrbitFx.wear(z.host, "FluxShield", z.left + 0.2), rec, z.left + 0.2, AbilityFx._scale(z.host))
	# It brightens as the flare comes near.
	z.get_meta("floor").set_shader_parameter("intensity", lerpf(0.35, 1.0, 1.0 - z.left / z.total))


## Afterglow on an enemy Voyager: a small sun circling them at the chest and
## loops of plasma round them, until the next ability sets it off.
func glow_look(root: Node3D, life: float, sc: float, rec: Dictionary) -> void:
	OrbFx.hang(glow_seat(root, sc), OrbFx.SUN, star(rec), [[Vector3.ZERO, 0.2 * sc, 0.0]], life, {"dawn": 0.2, "boil": 2.4})
	var turns := []
	for i in 3:
		turns.append([Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis.from_scale(Vector3(1.0, 1.9, 1.0) * sc * 0.72), Vector3(0, 0.1, 0)), 0.06 * i, 0.15])
	StrandFx.up(root, field_line(), star(rec), turns, life, {"spin": 1.6, "beads": 2.0, "bead_speed": 1.5, "taper": 0.3, "draw_time": 0.25})


## Where Afterglow's little star hangs: it goes round them at the chest, well
## under the health bar.
func glow_seat(root: Node3D, sc: float) -> Node3D:
	var turn := AbilityFx.Spin.new()
	turn.rate = 1.9
	root.add_child(turn)
	var seat := Node3D.new()
	seat.position = Vector3(0.95, 1.05, 0) * sc
	turn.add_child(seat)
	return seat


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"glow":
			struck(ev, u, target if target != null else u, root, rec)
		"flare":
			# The field lets go of all it holds, out to the edge and no farther.
			flare_out(root, rec, float(ev.get("r", 3.0)), clampf(float(ev.get("soak", 0)) / 250.0, 0.0, 1.0))


## Flux Shield's flare, `r` wide. `strong` (0 to 1) is how much it soaked.
func flare_out(root: Node3D, rec: Dictionary, r: float, strong: float) -> void:
	var colors := star(rec)
	StrandFx.up(root, StrandFx.hoop(), colors, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.96), Vector3(0, 0.2, 0)), 0.0, 0.34], [Transform3D(Basis.from_scale(Vector3.ONE * r * 0.8), Vector3(0, 0.7, 0)), 0.03, 0.22]], 0.5,
			{"swell": Vector2(0.2, 1.0), "taper": 0.0, "wriggle": 0.16, "wriggle_size": 2.0})
	FlameFx.light(root, colors, FlameFx.ring(6, r * 0.36, r * 0.34, r * (0.3 + 0.25 * strong)) + FlameFx.ring(12, r * 0.78, r * 0.26, r * (0.2 + 0.2 * strong), 0.07), 0.6)
	var rays := []
	for i in 8:
		var a := TAU * (i + 0.4 * RiseFx.odd(i)) / 8.0
		var way := Vector3(cos(a), 0.18, sin(a)).normalized()
		rays.append([Vector3(0, 0.9, 0) + way * 0.4, way * r * 0.8, 0.26 + 0.22 * strong, 0.01 * (i % 3)])
	RayFx.light(root, colors, rays, 0.35, {"flow": 9.0, "foot": 0.5, "tip": 0.2, "taper": 0.7})
	_sparks(root, r * 0.3, 18 + roundi(26 * strong), 6.0)


## Coronal Drop catches them in loops that close overhead.
func hit(root: Node3D, rec: Dictionary, sc: float, u, _src) -> void:
	if rec.key != "corona:Q" and AbilityFx._ok(u):
		_sparks(root, 0.35 * sc, 14, 3.5)


## Afterglow: a small flare licks up over whoever she seared.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc: float = AbilityFx._scale(target)
	_loops(root, 4, 0.5 * sc, 0.75 * sc, 1.25 * sc, 0.55)
	FlameFx.light(root, PLASMA, FlameFx.ring(4, 0.42 * sc, 0.5, 0.95 * sc), 0.45)
	return true


# ----------------------------------------------------------------- pieces

## `count` loops standing in a ring, their feet along it.
func _loops(root: Node3D, count: int, r: float, wide: float, tall: float, life: float, delay := 0.0) -> void:
	var pieces := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i + count)) / count
		var near := maxf(sin(a), 0.0)
		pieces.append([_stand(Vector3(cos(a), 0, sin(a)) * r, PI / 2.0 - a + 0.6 * (RiseFx.odd(i * 7) - 0.5), wide * (0.8 + 0.4 * RiseFx.odd(i * 3)),
			tall * (0.75 + 0.5 * RiseFx.odd(i * 5)) * (1.0 - 0.45 * near), 0.4), delay + 0.05 * (i % 3), 0.46])
	StrandFx.up(root, loop(), PLASMA, pieces, life, {"draw_time": 0.16, "beads": 2.0, "bead_speed": 2.0, "taper": 0.0, "wriggle": 0.06, "swell": Vector2(0.75, 1.15)})


## A loop standing at `here`, turned `turn`, tipped `lean` away from the middle.
static func _stand(here: Vector3, turn: float, wide: float, tall: float, lean: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3(wide, tall, 1)), here)


func _sparks(root: Node3D, r: float, count: int, speed: float) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.8, 1.5, 0.5, 1.0), "sphere": r, "pos": Vector3(0, 0.6, 0), "amount": count, "life": 0.65,
		"speed": speed, "dir": Vector3.UP, "spread": 70.0, "gravity": Vector3(0, -9.0, 0), "size": 0.12, "once": true})


## A coronal loop one unit wide and one tall, both feet on the deck.
static func loop() -> ArrayMesh:
	if not StrandFx._meshes.has("corona_loop"):
		var pts := []
		for i in 25:
			var a := PI * i / 24.0
			pts.append(Vector3(-0.5 * cos(a) * (1.0 + 0.22 * sin(a)), sin(a), 0))
		StrandFx._meshes["corona_loop"] = StrandFx.strip(pts)
	return StrandFx._meshes["corona_loop"]


## A dipole's field line: out of the top, around at one unit and in at the foot.
static func field_line() -> ArrayMesh:
	if not StrandFx._meshes.has("corona_field"):
		var pts := []
		for i in 33:
			var a := PI * (0.06 + 0.88 * i / 32.0)
			pts.append(Vector3(pow(sin(a), 1.4), 0.5 + 0.5 * cos(a) / cos(PI * 0.06), 0))
		StrandFx._meshes["corona_field"] = StrandFx.strip(pts)
	return StrandFx._meshes["corona_field"]


## Basic attack: a flare let out of the lantern, its loops still turning.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	var spin := HandShots.spinner(node, 8.0)
	var loops := []
	for i in 3:
		loops.append([Transform3D(Basis(Vector3.BACK, TAU * i / 3.0) * HandShots.BACK * Basis.from_scale(Vector3(0.36, 0.62 + 0.12 * i, 0.36)), Vector3(0, 0, 0.18)), 0.0, 0.12])
	StrandFx.up(spin, loop(), PLASMA, loops, HandShots.FLIGHT, {"beads": 2.0, "bead_speed": 3.0, "taper": 0.0})
	OrbFx.hang(node, OrbFx.SUN, PLASMA, [[Vector3(0, 0, 0.12), 0.1, 0.0]], HandShots.FLIGHT, {"dawn": 0.02, "boil": 2.4})
	HandShots.streak(node, FIELD, 1.0, 0.2, Vector3(0, 0, 0.1))


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(f, PLASMA, 7, 0.45, 0.12, 0.2)
	HandShots.hoop(f, FIELD, 0.32)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	var loops := []
	for i in 5:
		loops.append([Transform3D(Basis(Vector3.UP, TAU * i / 5.0) * Basis.from_scale(Vector3(0.4, 0.55 + 0.2 * RiseFx.odd(i), 0.4)), Vector3(sin(TAU * i / 5.0), -0.25, cos(TAU * i / 5.0)) * 0.22), 0.02 * i, 0.11])
	StrandFx.up(root, loop(), PLASMA, loops, 0.35, {"draw_time": 0.1, "taper": 0.0})
	HandShots.burst(root, PLASMA, 6, 0.5, 0.13, 0.26, -0.6)
