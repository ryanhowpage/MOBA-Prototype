extends "res://visuals/fx_kits/klaxon.gd"
## Last Trumpet: sound you can see, in gold, and it shakes the dust off the
## deck. A cracked bugle's rings wobble, the brass section stands horns round
## them, and the last call is one huge clean note. Presentation only.

const Loud := preload("res://visuals/fx_kits/skins/loud.gd")
## The rings, by form: old brass, gold with violet between, white gold.
const RING := [["9A5E10", "F2B840", "FFF2CC"], ["C07E12", "FFC93E", "FFF8DC"], ["D89A24", "FFE79A", "FFFFFF"]]
const BETWEEN := [["7A4A10", "D8A050", "FFF0D0"], ["5A2AB0", "A67CFF", "F4EEFF"], ["C8922A", "FFF2CC", "FFFFFF"]]
const BRASS := [["D8A040", "4A2E0C"], ["FFC83A", "5A3208"], ["FFE48A", "8A5A14"]]
const DUST := [Color("8A7E6C"), Color("EADFC8")]
const PLATE := [Color("26365C"), Color("4A2A86"), Color("D8B460")]

## The form being drawn, from 0.
var _f := 0


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/klaxon_last_trumpet.gdshader")
	motes = false


func _steam(root: Node3D, puffs: Array, life := 0.8, thick := 0.35) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick, {"dense": 0.12, "rise": 0.35})


## Rings of sound across `way`. The bugle's crack makes them wobble; each later
## form's are rounder and stronger, with a second ring inside.
func _sound(root: Node3D, from: Vector3, way: Vector3, count: int, far: float, r0: float, r1: float, every: float, life := 0.4) -> void:
	var face := Basis(Quaternion(Vector3.UP, way))
	var n := maxi(ceili(count * [0.75, 0.75, 0.6][_f]), 1)
	for k in 2:
		var rings := []
		for i in range(k if n > 1 else 0, n, 2):
			var u := (i + 0.5) / n
			var r := lerpf(r0, r1, u) * (1.0 + 0.08 * _f)
			rings.append([Transform3D(face * Basis.from_scale(Vector3(r, 1, r)), from + way * far * u), every * i * count / n, lerpf(0.22, 0.34, u) * (1.0 + 0.2 * _f)])
			if _f > 0:
				rings.append([Transform3D(face * Basis.from_scale(Vector3(r, 1, r) * 0.66), from + way * far * u), every * i * count / n + 0.03, 0.12])
		if rings.is_empty() or (n == 1 and k == 1):
			continue
		StrandFx.up(root, StrandFx.hoop(), RING[_f] if k == 0 else BETWEEN[_f], rings, life + 0.05, {"swell": Vector2(0.55, 1.1), "wriggle": [0.09, 0.02, 0.0][_f], "wriggle_size": 3.0, "taper": 0.0})


func _bloom(root: Node3D, r: float, rings: int, life: float, inward := false) -> void:
	var out := []
	var mid := []
	for i in rings:
		(out if i % 2 == 0 else mid).append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.2 + 0.5 * i, 0)), 0.06 * i, 0.38])
	var look := {"swell": Vector2(1.0, 0.15) if inward else Vector2(0.2, 1.0), "taper": 0.0, "wriggle": [0.10, 0.02, 0.0][_f], "wriggle_size": 3.0}
	StrandFx.up(root, StrandFx.hoop(), RING[_f], out, life, look)
	if not mid.is_empty():
		StrandFx.up(root, StrandFx.hoop(), BETWEEN[_f], mid, life, look)


func _shine(root: Node3D, cones: Array, life: float, power := 0.6) -> void:
	var rays := []
	for c: Array in cones:
		rays.append([c[0] + c[1], -c[1], c[2], c[3]])
	RayFx.light(root, RING[_f], rays, life, {"taper": 0.88, "foot": 0.7, "tip": 0.04, "boil": 0.1, "flow": 0.4, "power": power * 0.8})


func _horn() -> ArrayMesh:
	return Loud.horn(BRASS[_f][0], BRASS[_f][1], 0.2 + 0.1 * _f)


## Dust jumps off the deck in a ring `r` wide.
func _shake(root: Node3D, r: float, life := 0.7, wait := 0.0) -> void:
	Loud.floor_at(root, Loud.DUST, r, life, {"main": RING[_f][1], "second": "8A7A5C"}, Vector3.ZERO, wait)


## Notes blown out of the bells.
func _blown(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.3) -> void:
	Loud.throw(root, Loud.note(RING[_f][1], 0.55, _f > 0), count, at, out, up, size, 0.85)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_f = Loud.form(rec)
	match rec.ground:
		"drawn_fire":
			_bloom(root, 1.3 * sc, 3 + _f, 0.5)
			_shake(root, 1.4 * sc, 0.5)
		"siren_pulse":
			_shake(root, 1.2 * sc, 0.55)
			_blown(root, 2 + _f, Vector3(0, 1.4 * sc, 0), 1.4, 2.6)
		"red_light":
			_shake(root, 1.7 * sc, 0.7)
			_steam(root, PuffFx.ring(9, 0.9 * sc, 0.9 * sc, 2.0, 0.4), 0.7)
			_bloom(root, 1.25 * sc, 3, 0.5, true)
		"all_hands":
			_shake(root, 1.3 * sc, 0.6)
			_steam(root, PuffFx.ring(7, 0.5 * sc, 1.0 * sc, 1.8, 0.7), 0.7)
		"red_alert":
			_shake(root, 1.8 * sc, 0.8)
			RayFx.light(root, RING[_f], [RayFx.column(Vector3(0, 1.2 * sc, 0), (0.5 + 0.2 * _f) * sc, 5.0)], 0.6, {"foot": 0.1, "tip": 0.5, "flow": 5.0}).power = 0.5
			_blown(root, 4 + 2 * _f, Vector3(0, 2.0 * sc, 0), 2.0, 3.2, 0.36)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_f = Loud.form(rec)
	match rec.ground:
		"siren_pulse":
			var way := AbilityFx.aim_dir(ev, u)
			var far := float(ev.get("rng", 8.0))
			_sound(root, Vector3(0, 1.0, 0) + way * 0.6, way, 11, far - 0.6, 0.42, 0.78, 0.022, 0.42)
			RayFx.light(root, RING[_f], [[Vector3(0, 0.95, 0) + way * 0.4, way * (far - 0.4), 0.9, 0.0]], 0.34, {"boil": 0.3}).power = 0.35 + 0.1 * _f
			# The dust along the line jumps to both sides of it.
			var puffs := []
			for i in 12:
				puffs.append([way * (0.8 + i * (far - 1.2) / 12.0) + Vector3(0, 0.15, 0), way.cross(Vector3.UP) * (1.3 if i % 2 == 0 else -1.3) + Vector3(0, 0.6, 0), 0.7, 0.022 * i])
			_steam(root, puffs, 0.65, 0.4)
			if _f == 2:
				for s in [-1.0, 1.0]:
					var side: Vector3 = way.cross(Vector3.UP) * 0.45 * s
					StrandFx.up(root, StrandFx.line(), RING[2], [[Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(1, far - 0.8, 1)), Vector3(0, 0.25, 0) + way * 0.6 + side), 0.0, 0.16]], 0.5, {"draw_time": 0.2, "beads": 6.0, "bead_speed": 3.0})
		"red_light":
			var on := AbilityFx.attach_root(u, float(ev.get("dur", 2.0)) + 0.1)
			if on != null:
				GearFx.tie(on)
				_beacon(on, float(ev.get("dur", 2.0)), AbilityFx._scale(u))


## Red Light: it plants its feet behind a guard of shields, and two long horns
## turn on its shoulders, sounding.
func _beacon(on: Node3D, life: float, sc: float) -> void:
	RiseFx.up(on, RiseFx.plate(), PLATE[_f], Color(RING[_f][1]), RiseFx.ring(6 + _f, 1.0 * sc, Vector3(0.85, 0.66, 0.8) * sc, 0.1, 0.0, 0.0), life, 0.45, 0.88)
	var turn := AbilityFx.Spin.new()
	turn.rate = 3.2
	turn.position.y = 1.85 * sc
	on.add_child(turn)
	var horns := []
	var cones := []
	var count := 2 + _f
	for i in count:
		var way := Basis(Vector3.UP, TAU * i / count) * Vector3(0, 0, 1)
		horns.append([Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3.ONE * 0.95 * sc), way * 0.35 * sc), 0.04 * i])
		cones.append([way * 1.2 * sc, (way * 1.3 + Vector3(0, -0.6, 0)) * sc, 1.3 * sc, 0.05])
	Loud.stand(turn, _horn(), horns, life)
	_shine(turn, cones, life, 0.55)
	var beats := []
	for i in maxi(int(life / 0.5), 1):
		beats.append([Transform3D(Basis.from_scale(Vector3.ONE * 1.6 * sc), Vector3(0, 0.15, 0)), 0.5 * i, 0.24])
	StrandFx.up(on, StrandFx.hoop(), RING[_f], beats, 0.6, {"swell": Vector2(0.4, 1.0), "taper": 0.0, "wriggle": [0.08, 0.02, 0.0][_f], "wriggle_size": 3.0})


func dash(u, rec: Dictionary) -> bool:
	_f = Loud.form(rec)
	GearFx.wake(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		_f = Loud.form(rec)
		_sound(root, Vector3(0, 1.0, 0), way, 1, 0.1, 0.9, 0.9, 0.0, 0.4)
		_steam(root, PuffFx.ring(4, 0.3, 0.9, 1.1, 0.5), 0.7)
		if _f > 0 and n % 2 == 0:
			_blown(root, 2, Vector3(0, 1.2, 0), 1.2, 2.2, 0.28))
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_f = Loud.form(rec)
	match rec.ground:
		"siren_pulse":
			StrandFx.up(root, StrandFx.hoop(), RING[_f], [[Transform3D(Basis.from_scale(Vector3.ONE * sc)), 0.0, 0.3]], 0.4, {"swell": Vector2(1.2, 0.5), "climb": 1.0, "wriggle": [0.1, 0.03, 0.0][_f], "taper": 0.0})
			_steam(root, PuffFx.ring(5, 0.4 * sc, 0.6 * sc, 1.4, 0.8), 0.5)
		"red_light", "all_hands":
			var way := Vector3(0, 0, 1)
			if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
				way = Vector3(u.global_position.x - src.global_position.x, 0, u.global_position.z - src.global_position.z)
				way = way.normalized() if way.length() > 0.05 else Vector3(0, 0, 1)
			_sound(root, -way * 0.3, way, 4, 1.3, 0.5, 1.25, 0.05, 0.42)
			_blown(root, 4 + 2 * _f, Vector3.ZERO, 2.6, 3.0)
			_steam(root, PuffFx.ring(7, 0.5, 1.0, 2.4, 0.5), 0.6)


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	_f = Loud.form(rec)
	_lamps(tel, area.radius, area.delay + 0.4, 0.0)


## Horns rise along the rim, their bells turned in on whoever is inside.
func _lamps(root: Node3D, r: float, life: float, delay: float) -> void:
	var count := 6 + 2 * _f
	var horns := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var out := Vector3(cos(a), 0, sin(a))
		var size := 1.35 * (1.0 - 0.3 * maxf(out.z, 0.0))
		horns.append([Transform3D(Basis(Quaternion(Vector3.UP, (Vector3.UP * 1.1 - out).normalized())) * Basis.from_scale(Vector3.ONE * size), out * r * 0.93), delay + 0.02 * i])
	Loud.stand(root, _horn(), horns, life, {"sway": 0.05})
	if _f == 2:
		for i in 4:
			var a := TAU * (i + 0.5) / 4
			var out := Vector3(cos(a), 0, sin(a))
			RayFx.light(root, RING[2], [[out * r * 0.8 + Vector3(0, 0.9, 0), -out * r * 0.6 + Vector3(0, 0.8, 0), 0.7, delay]], life, {"taper": -0.6, "foot": 0.05, "tip": 0.5}).power = 0.4


## The call goes up: every ring of it rushes in at whoever blew it.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	_f = Loud.form(rec)
	var r: float = area.radius
	_lamps(root, r, 0.7, 0.0)
	_bloom(root, r * 0.95, 4 + _f, 0.6, true)
	_shake(root, r * 0.95, 0.8)
	_steam(root, PuffFx.ring(20, r * 0.85, 1.5, -4.5, 0.3), 0.75)
	_steam(root, PuffFx.ring(9, 0.8, 1.2, 1.0, 2.4, 0.25), 0.8, 0.3)
	_blown(root, 6 + 3 * _f, Vector3(0, 1.4, 0), 3.0, 4.0, 0.42)
	if _f > 0:
		RayFx.light(root, RING[_f], [RayFx.column(Vector3(0, 0.1, -0.2), 0.8 + 0.5 * _f, 6.0, 0.25)], 0.55, {"floor": 1.6, "tip": 0.6, "flow": 6.0}).power = 0.55


## Basic attack: a short note, blown straight at them.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	_f = Loud.form(rec)
	_sound(pivot, Vector3(0, 0, 0.45), Vector3(0, 0, 1), 3 + _f, maxf(gap - 0.5, 0.6), 0.2, 0.5, 0.04, 0.26)
	MomentKit.later(pivot, 0.09, func() -> void:
		var at := Node3D.new()
		at.position = Vector3(0, 0, gap)
		pivot.add_child(at)
		_blown(at, 2 + _f, Vector3.ZERO, 1.6, 1.8, 0.22))
	return true


## It is gone straight up on one chord: the rings it stood on press down into
## the deck and the dust runs out from under them.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_f = Loud.form(rec)
	var rings := []
	for i in 5:
		rings.append([Transform3D(Basis.from_scale(Vector3.ONE * (0.5 + 0.14 * i) * sc), Vector3(0, (3.4 - 0.7 * i) * sc, 0)), 0.03 * i, 0.26])
	StrandFx.up(root, StrandFx.hoop(), RING[_f], rings, 0.6, {"climb": -1.6, "swell": Vector2(0.6, 1.3), "taper": 0.0, "wriggle": [0.08, 0.02, 0.0][_f]})
	RayFx.light(root, RING[_f], [RayFx.column(Vector3.ZERO, 0.7 * sc, 9.0)], 0.4, {"flow": 12.0, "foot": 0.05}).power = 0.6
	_shake(root, 2.0 * sc, 1.0)
	_steam(root, PuffFx.ring(14, 0.5 * sc, 1.0 * sc, 3.4, 0.4), 0.9, 0.5)
	_blown(root, 5, Vector3(0, 1.6 * sc, 0), 1.4, 2.4, 0.32)
	return true


## The last note cracks: each ring comes out smaller and more broken than the
## one before, then only breath.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_f = Loud.form(rec)
	var gone: float = Loud.AT_REST
	for i in 3:
		StrandFx.up(root, StrandFx.arc(2.4 - 0.5 * i), RING[_f], [[Transform3D(Basis(Vector3.UP, 1.9 * i) * Basis.from_scale(Vector3.ONE * (1.2 - 0.25 * i) * sc), Vector3(0, (1.5 - 0.35 * i) * sc, 0)), 0.2 + 0.24 * i, 0.22]],
				0.5, {"swell": Vector2(0.3, 1.0), "wriggle": 0.14 + 0.08 * i, "wriggle_size": 5.0})
	# It sits down hard, then goes over on its side.
	_shake(root, 0.9 * sc, 0.6, 1.02)
	_shake(root, 1.4 * sc, 0.8, 1.36)
	MomentKit.later(root, gone, func() -> void:
		_steam(root, PuffFx.ring(9, 0.4 * sc, 0.8 * sc, 1.3, 0.7), 1.0, 0.5)
		Loud.throw(root, _horn(), 1, Vector3(0, 0.6, 0), 0.7, 1.6, 0.6 * sc, 1.1)
		_blown(root, 4, Vector3(0, 0.4, 0), 1.0, 2.0, 0.28))
	return true
