extends "res://visuals/fx_kits/klaxon.gd"
## Foghorn (Klaxon): the horn's rings are heavy and gold, a single beam turns
## where the siren lamps were, and harbor water comes along for all of it. Red
## Alert is a ring of buoys that light up. Presentation only.

const Finds := preload("res://visuals/fx_kits/skins/finds.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const BRASS := ["8A5A14", "FFCF6A", "FFF8E0"]
const LAMP := ["B08A3A", "FFE8A8", "FFFCEE"]
const WATER := [Color("123E4A"), Color("4AA8A8"), Color("E8FCFA")]
const FOG := [Color("6E8890"), Color("E4EEF0")]


func _fog(root: Node3D, puffs: Array, life := 1.0, thick := 0.42) -> void:
	Finds.own(func() -> void: PuffFx.burst(root, FOG[0], FOG[1], puffs, life, thick, {"dense": 0.15, "rise": 0.25}))


## The base kit's steam is sea fog here.
func _steam(root: Node3D, puffs: Array, life := 0.8, thick := 0.35) -> void:
	_fog(root, puffs, life + 0.15, thick)


## Fewer rings than the siren, each a heavy one with a thin one inside it.
func _sound(root: Node3D, from: Vector3, way: Vector3, count: int, far: float, r0: float, r1: float, every: float, life := 0.4) -> void:
	var n := maxi(ceili(count * 0.55), 1)
	var rings := []
	var face := Basis(Quaternion(Vector3.UP, way))
	for i in n:
		var u := (i + 0.5) / n
		var r := lerpf(r0, r1, u) * 1.12
		for k in 2:
			rings.append([Transform3D(face * Basis.from_scale(Vector3(r, 1, r) * (1.0 - 0.3 * k)), from + way * far * u), every * i * count / n + 0.03 * k, [0.42, 0.13][k]])
	Finds.own(func() -> void:
		StrandFx.up(root, StrandFx.hoop(), BRASS, rings, life + 0.1, {"swell": Vector2(0.6, 1.1), "wriggle": 0.02, "wriggle_size": 3.0, "taper": 0.0}))


func _bloom(root: Node3D, r: float, rings: int, life: float, inward := false) -> void:
	var out := []
	for i in rings:
		out.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.2 + 0.5 * i, 0)), 0.08 * i, 0.42])
	Finds.own(func() -> void:
		StrandFx.up(root, StrandFx.hoop(), BRASS, out, life, {"swell": Vector2(1.0, 0.15) if inward else Vector2(0.2, 1.0), "taper": 0.0}))


func _shine(root: Node3D, cones: Array, life: float, power := 0.6) -> void:
	var rays := []
	for c: Array in cones:
		rays.append([c[0] + c[1], -c[1], c[2], c[3]])
	Finds.own(func() -> void:
		RayFx.light(root, LAMP, rays, life, {"taper": 0.88, "foot": 0.7, "tip": 0.04, "boil": 0.1, "flow": 0.3, "power": power}))


func _kelp(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0, lean := 0.0) -> void:
	Finds.stand(root, Finds.kelp(), Finds.ring(count, r, tall, lean, delay), life, {"sway": 0.16})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	SkinKit.painting = null
	match rec.ground:
		"drawn_fire":
			_kelp(root, 6, 0.95 * sc, 1.0 * sc, 0.7)
		"siren_pulse":
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 0.7 * sc, 10)
		"red_light":
			_kelp(root, 9, 1.1 * sc, 1.25 * sc, 0.9, 0.05, -0.15)
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.0 * sc, 14)
		"all_hands":
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.1 * sc, 18)
		"red_alert":
			Sea.pool(root, WATER, 2.0 * sc, 1.0, {"thick": 0.4, "spread": 0.3})
			_kelp(root, 7, 1.0 * sc, 1.1 * sc, 0.8)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	if rec.ground == "siren_pulse":
		SkinKit.painting = null
		var way := AbilityFx.aim_dir(ev, u)
		var far := float(ev.get("rng", 8.0))
		# The water it blows up on the way out.
		for i in 5:
			Sea.splash(root, WATER, way * (1.0 + (far - 1.4) * i / 4.0) + Vector3(0, 0.1, 0), 0.5, 6, 0.05 * i)


## One lighthouse beam, wide and slow, over a wall of kelp.
func _beacon(on: Node3D, life: float, sc: float) -> void:
	var lamp := AbilityFx.Spin.new()
	lamp.rate = 3.4
	lamp.position.y = 2.0 * sc
	on.add_child(lamp)
	_shine(lamp, [[Vector3.ZERO, Vector3(0, -0.55, 1.0) * 3.1 * sc, 3.0 * sc, 0.0]], life, 0.95)
	lamp.add_child(AbilityFx.sprite(Color("FFF0C0", 0.85), 0.85 * sc, "dot", Vector3.ZERO))
	_kelp(on, 8, 0.95 * sc, 0.95 * sc, life, 0.0, -0.1)
	Finds.own(func() -> void: Sea.pool(on, WATER, 1.35 * sc, life, {"thick": 0.4, "spread": 0.2}))


## Buoys come up along the rim, bobbing, and their lamps start to turn.
func _lamps(root: Node3D, r: float, life: float, delay: float) -> void:
	var spots := RiseFx.ring(8, r * 0.9, Vector3.ONE * 0.95, 0.0, delay, 0.0, PI / 8.0)
	Finds.stand(root, Finds.buoy(), spots, life, {"sway": 0.12})
	for i in spots.size():
		var turn := AbilityFx.Spin.new()
		turn.rate = 5.0
		turn.position = spots[i][0].origin + Vector3(0, 0.66, 0)
		turn.rotation.y = i * 0.8
		root.add_child(turn)
		_shine(turn, [[Vector3.ZERO, Vector3(0, 0.0, 2.1), 1.5, delay + 0.05]], life, 0.8)


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	super(area, root, rec, mat)
	SkinKit.painting = null
	var r: float = area.radius
	Sea.pool(root, WATER, r * 0.94, 1.1, {"thick": 0.34, "spread": 0.2})
	Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.7, 24, 0.12)
	_kelp(root, 9, r * 0.45, 1.3, 0.85, 0.06, -0.3)


func dash(u, _rec: Dictionary) -> bool:
	GearFx.wake(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null  # The wake uses this skin's own colors.
		_sound(root, Vector3(0, 1.0, 0), way, 1, 0.1, 0.95, 0.95, 0.0, 0.4)
		var side := way.cross(Vector3.UP)
		Finds.own(func() -> void:
			for s in [-1.0, 1.0]:
				Sea.splash(root, WATER, side * s * 0.5 + Vector3(0, 0.15, 0), 0.6, 6))
		_fog(root, PuffFx.ring(3, 0.3, 0.8, 0.9, 0.5), 0.6)
		if n % 2 == 0:
			_kelp(root, 2, 0.75, 0.75, 0.5, 0.0, 0.4))
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	SkinKit.painting = null
	if rec.ground in ["red_light", "all_hands"]:
		var way := Vector3(0, 0, 1)
		if AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
			way = Vector3(u.global_position.x - src.global_position.x, 0, u.global_position.z - src.global_position.z)
			way = way.normalized() if way.length() > 0.05 else Vector3(0, 0, 1)
		_sound(root, -way * 0.3, way, 5, 1.3, 0.5, 1.25, 0.05, 0.42)
		Sea.splash(root, WATER, Vector3.ZERO, 1.0 * sc, 16)
	elif rec.ground == "siren_pulse":
		_bloom(root, 0.95 * sc, 2, 0.4)
		Sea.splash(root, WATER, Vector3(0, -0.5, 0), 0.6 * sc, 9)


## The horn has just blown him off the deck (the model's own recall): the last
## of the note goes up after him and the fog closes.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var rings := []
	for i in 5:
		rings.append([Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc * (1.0 - 0.1 * i)), Vector3(0, (0.6 + 1.0 * i) * sc, 0)), 0.09 * i, 0.4 - 0.05 * i])
	StrandFx.up(root, StrandFx.hoop(), BRASS, rings, 0.9, {"swell": Vector2(0.5, 1.5), "climb": 1.6, "taper": 0.0})
	_fog(root, PuffFx.ring(12, 0.6 * sc, 1.0 * sc, 1.4, 0.4), 1.5, 0.5)
	Sea.pool(root, WATER, 1.3 * sc, 1.4, {"thick": 0.45, "spread": 0.35})
	return true


## One wet gurgle. The body is still falling (the model's own death).
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, WATER, 1.7 * sc, Finds.AFTER + 1.2, {"thick": 0.45, "spread": 1.2})
	Sea.bubbles(root, WATER[2], 10, 0.6 * sc, 1.6 * sc, 1.1)
	MomentKit.later(root, 1.2, func() -> void:
		SkinKit.painting = null
		Sea.splash(root, WATER, Vector3(0, 0.1, 0), 1.2 * sc, 18))
	MomentKit.later(root, Finds.AFTER, func() -> void:
		SkinKit.painting = null
		_kelp(root, 6, 0.55 * sc, 0.8 * sc, 1.1, 0.0, 0.5)
		Sea.bubbles(root, WATER[2], 12, 0.8 * sc, 1.2 * sc, 1.0)
		_fog(root, PuffFx.ring(9, 0.7 * sc, 0.9 * sc, 0.8, 0.5), 1.2, 0.45))
	return true
