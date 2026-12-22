extends FxKit
## Klaxon's effects: noise and light you can see. Sound rolls off the horn in
## standing hoops, a beacon sweeps while it braces, and siren lamps rise all
## around when Red Alert calls everyone in.

const HOUSING := Color("6A4256")
const STEEL := Color("5E5A6E")
const SIREN := Color("FF4BA0")
const GLASS := Color("FF7FC0")
const STEAM := [Color("8C6C80"), Color("F2DCE8")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/klaxon.gdshader")
	grounds = ["drawn_fire", "siren_pulse", "red_light", "all_hands", "red_alert"]


func _steam(root: Node3D, puffs: Array, life := 0.8, thick := 0.35) -> void:
	PuffFx.burst(root, STEAM[0], STEAM[1], puffs, life, thick, {"dense": 0.1, "rise": 0.6})


## Hoops standing across `way`, `gap` apart, opening from `r0` to `r1`: sound.
func _sound(root: Node3D, from: Vector3, way: Vector3, count: int, far: float, r0: float, r1: float, every: float, life := 0.4) -> void:
	var rings := []
	var face := Basis(Quaternion(Vector3.UP, way))
	for i in count:
		var u := (i + 0.5) / count
		var r := lerpf(r0, r1, u)
		rings.append([Transform3D(face * Basis.from_scale(Vector3(r, 1, r)), from + way * far * u), every * i, lerpf(0.2, 0.3, u)])
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(SIREN), rings, life, {"swell": Vector2(0.55, 1.1), "wriggle": 0.012, "wriggle_size": 5.0})


## Soft cones of lamp light under `root`, each [the lamp, which way and how
## far it shines, how wide it opens, delay].
func _shine(root: Node3D, cones: Array, life: float, power := 0.6) -> void:
	var rays := []
	for c: Array in cones:
		rays.append([c[0] + c[1], -c[1], c[2], c[3]])
	RayFx.light(root, [SIREN.darkened(0.35), SIREN, GLASS], rays, life, {"taper": 0.88, "foot": 0.7, "tip": 0.04, "boil": 0.25, "flow": 0.6, "power": power})


func _bloom(root: Node3D, r: float, rings: int, life: float, inward := false) -> void:
	var out := []
	for i in rings:
		out.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.25 + 0.55 * i, 0)), 0.06 * i, 0.34])
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(SIREN), out, life, {"swell": Vector2(1.0, 0.15) if inward else Vector2(0.2, 1.0)})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"drawn_fire":
			_bloom(root, 1.3 * sc, 4, 0.5)
			AbilityFx.flash(root, Vector3(0, 1.7, 0) * sc, SIREN, 1.4 * sc, 0.25)
		"siren_pulse":
			_steam(root, PuffFx.ring(6, 0.45 * sc, 0.8 * sc, 1.4, 1.3), 0.6)
		"red_light":
			RiseFx.up(root, RiseFx.slab(), STEEL, SIREN, RiseFx.ring(8, 1.35 * sc, Vector3(0.75, 0.5, 0.7) * sc, 0.6), 0.5, 0.6, 0.85)
			_steam(root, PuffFx.ring(9, 0.9 * sc, 1.0 * sc, 2.0, 0.4), 0.7)
		"all_hands":
			_steam(root, PuffFx.ring(7, 0.5 * sc, 1.0 * sc, 1.8, 0.7), 0.7)
		"red_alert":
			_steam(root, PuffFx.ring(8, 0.6 * sc, 1.0 * sc, 1.6, 1.2), 0.8)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	match rec.ground:
		"siren_pulse":
			var way := AbilityFx.aim_dir(ev, u)
			var far := float(ev.get("rng", 8.0))
			_sound(root, Vector3(0, 1.0, 0) + way * 0.6, way, 11, far - 0.6, 0.42, 0.78, 0.022, 0.42)
			RayFx.light(root, [SIREN.darkened(0.35), SIREN, GLASS], [[Vector3(0, 0.95, 0) + way * 0.4, way * (far - 0.4), 1.0, 0.0]], 0.34, {"power": 0.5, "boil": 0.5})
			var puffs := []
			for i in 12:
				puffs.append([way * (0.8 + i * (far - 1.2) / 12.0) + Vector3(0, 0.2, 0), way.cross(Vector3.UP) * (1.3 if i % 2 == 0 else -1.3) + way, 0.8, 0.022 * i])
			_steam(root, puffs, 0.6, 0.3)
		"red_light":
			var on := AbilityFx.attach_root(u, float(ev.get("dur", 2.0)) + 0.1)
			if on != null:
				GearFx.tie(on)
				_beacon(on, float(ev.get("dur", 2.0)), AbilityFx._scale(u))


## Two beams sweep around the lamp on its head, over low steel shutters.
func _beacon(on: Node3D, life: float, sc: float) -> void:
	var lamp := AbilityFx.Spin.new()
	lamp.rate = 6.5
	lamp.position.y = 1.75 * sc
	on.add_child(lamp)
	_shine(lamp, [[Vector3.ZERO, Vector3(0, -0.5, 1.0) * 2.7 * sc, 2.4 * sc, 0.0], [Vector3.ZERO, Vector3(0, -0.5, -1.0) * 2.7 * sc, 2.4 * sc, 0.0]], life, 0.75)
	lamp.add_child(AbilityFx.sprite(Color(GLASS, 0.8), 0.7 * sc, "dot", Vector3.ZERO))
	RiseFx.up(on, RiseFx.plate(), HOUSING, SIREN, RiseFx.ring(7, 1.0 * sc, Vector3(0.85, 0.66, 0.8) * sc, 0.1, 0.0, 0.0), life, 0.45, 0.88)


func dash(u, _rec: Dictionary) -> bool:
	GearFx.wake(u, 0.8, func(root: Node3D, way: Vector3, _n: int) -> void:
		_sound(root, Vector3(0, 1.0, 0), way, 1, 0.1, 0.9, 0.9, 0.0, 0.4)
		_steam(root, PuffFx.ring(3, 0.3, 0.9, 0.9, 0.5), 0.65))
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	match rec.ground:
		"siren_pulse":
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(SIREN), [[Transform3D(Basis.from_scale(Vector3.ONE * sc)), 0.0, 0.3]], 0.35, {"swell": Vector2(1.2, 0.5), "climb": 1.0})
		"red_light", "all_hands":
			var way := Vector3(0, 0, 1)
			if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
				way = Vector3(u.global_position.x - src.global_position.x, 0, u.global_position.z - src.global_position.z)
				way = way.normalized() if way.length() > 0.05 else Vector3(0, 0, 1)
			_sound(root, -way * 0.3, way, 4, 1.3, 0.5, 1.25, 0.05, 0.42)
			TossFx.fling(root, TossFx.shard(), STEEL, SIREN, 9, Vector3.ZERO, {"out": 3.4, "up": 3.2, "size": 0.2, "life": 0.6, "heat": 0.9})
			_steam(root, PuffFx.ring(7, 0.5, 1.0, 2.4, 0.5), 0.6)


## Siren lamps rise along the rim and start to turn.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	_lamps(tel, area.radius, area.delay + 0.4, 0.0)


func _lamps(root: Node3D, r: float, life: float, delay: float) -> void:
	var spots := RiseFx.ring(8, r * 0.9, Vector3(0.62, 0.8, 0.62), 0.0, delay, 0.0, PI / 8.0)
	RiseFx.up(root, GearFx.lamp(), HOUSING, SIREN, spots, life, 0.9, 0.36)
	for i in spots.size():
		var turn := AbilityFx.Spin.new()
		turn.rate = 9.0
		turn.position = spots[i][0].origin + Vector3(0, 0.5, 0)
		turn.rotation.y = i * 0.8
		root.add_child(turn)
		_shine(turn, [[Vector3.ZERO, Vector3(0, 0.0, 1.9), 1.3, delay + 0.05], [Vector3.ZERO, Vector3(0, 0.0, -1.9), 1.3, delay + 0.05]], life, 0.7)


## The alarm goes off: light and sound rush in at Klaxon from every lamp.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	_lamps(root, r, 0.7, 0.0)
	_bloom(root, r * 0.95, 5, 0.6, true)
	AbilityFx.flash(root, Vector3(0, 1.2, 0), SIREN, 2.4, 0.3)
	_steam(root, PuffFx.ring(20, r * 0.85, 1.6, -4.5, 0.3), 0.75)
	_steam(root, PuffFx.ring(9, 0.8, 1.2, 1.0, 2.4, 0.25), 0.8)
