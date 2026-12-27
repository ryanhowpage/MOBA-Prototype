extends "res://visuals/fx_kits/goobler.gd"
## Swamp Thing (Goobler): the star in the Pickler has gone to bog. Cattails and
## lily pads come up through the deck, marsh water flies, and something with
## shining eyes watches from the reeds. Presentation only.

const Finds := preload("res://visuals/fx_kits/skins/finds.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const MARSH := ["55620E", "D2E24E", "FCFFDC"]
const VINE := ["3E4A18", "7E9438", "D4DE86"]
const BOG := [Color("1C3230"), Color("4E9A8C"), Color("E2F4E0")]
const MUD := [Color("33301F"), Color("8C845A")]
const PEAT := Color("4A3C28")


func _reeds(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0, lean := 0.12) -> void:
	Finds.stand(root, Finds.reed(), Finds.ring(count, r, tall, lean, delay), life, {"sway": 0.13})


func _pads(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0) -> void:
	var spots := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / count
		var s := size * (0.75 + 0.5 * RiseFx.odd(i * 5))
		spots.append([Transform3D(Basis(Vector3.UP, a * 2.0) * Basis.from_scale(Vector3.ONE * s), Vector3(sin(a) * r, 0.07, cos(a) * r)), delay + 0.04 * i])
	Finds.stand(root, Finds.lily(), spots, life, {"sway": 0.06, "turn": 0.5})


## Marsh lights drifting up.
func _wisps(root: Node3D, count: int, r: float, high: float, life: float) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": Color("E4FF7A", 0.95), "size": 0.17, "amount": count, "life": life,
		"ring": [r * 0.3, r], "pos": Vector3(0, 0.3, 0), "dir": Vector3.UP, "spread": 35.0, "speed": high / life, "once": true})


## Vines that arch up out of the deck and fall back, where the sun's loops were.
func _loops(root: Node3D, count: int, r: float, wide: float, tall: float, life: float, _colors := SUN, delay := 0.0, turn := 0.0, width := 0.36) -> void:
	var parts := []
	for i in count:
		var a := TAU * i / count + turn + 0.5 * RiseFx.odd(i * 3)
		var way := Vector3(sin(a), 0, cos(a))
		var stand := Basis(Vector3.UP, a + 0.6 * (RiseFx.odd(i + 5) - 0.5)) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.35)
		stand *= Basis.from_scale(Vector3(wide, 1, tall * (1.0 - 0.45 * maxf(way.z, 0.0)) * (0.75 + 0.5 * RiseFx.odd(i))))
		parts.append([Transform3D(stand, way * r), delay + 0.05 * RiseFx.odd(i * 7), width * 0.55])
	Finds.own(func() -> void:
		StrandFx.up(root, StrandFx.arc(PI), VINE, parts, life, {"swell": Vector2(0.35, 1.1), "wriggle": 0.06, "braid": 9.0, "taper": 0.3}))


func _splash(root: Node3D, size: float, count := 14, delay := 0.0, at := Vector3(0, 0.15, 0)) -> void:
	Finds.own(func() -> void:
		Sea.splash(root, BOG, at, size, count, delay)
		PuffFx.burst(root, MUD[0], MUD[1], PuffFx.ring(6, 0.35 * size, 0.55 * size, 1.8 * size, 0.4, delay), 0.7, 0.4))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"intercept":
			_splash(root, 0.8 * sc)
			_reeds(root, 6, 0.8 * sc, 1.15 * sc, 0.6)
		"solar_flare":
			_wisps(root, 16, 0.8 * sc, 1.6 * sc, 0.8)
			_loops(root, 6, 0.55 * sc, 0.4 * sc, 1.4 * sc, 0.6)
			Finds.watch(root, 4, 0.95 * sc, 0.6 * sc, 0.34 * sc, 0.7)
		"docking_burn":
			Sea.pool(root, BOG, 1.6 * sc, 0.95, {"thick": 0.5, "spread": 0.3})
			_pads(root, 5, 1.0 * sc, 0.62 * sc, 0.8)
			_splash(root, 0.8 * sc, 12)
		"red_giant":
			Sea.pool(root, BOG, 2.1 * sc, 1.2, {"thick": 0.55, "spread": 0.35})
			_reeds(root, 9, 1.15 * sc, 1.6 * sc, 0.95)
			Finds.watch(root, 5, 1.0 * sc, 0.8 * sc, 0.42 * sc, 0.95, 0.12)
			_splash(root, 1.2 * sc, 18)
		_:
			_reeds(root, 4, 0.7 * sc, 1.0 * sc, 0.6)
			Finds.watch(root, 2, 0.55 * sc, 1.9 * sc, 0.4 * sc, 0.6)


func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var pet := _pet(u)
	if pet == null:
		return
	match rec.ground:
		"intercept":
			StrandFx.cord(u, pet, 0.4, MARSH, VINE, 0.22)
			var at := AbilityFx.spawn_root(Vector3(pet.global_position.x, 0, pet.global_position.z), 1.3)
			if at != null:
				_splash(at, 1.0, 16, 0.2)
				_reeds(at, 5, 0.6, 0.9, 0.55, 0.18, 0.4)
			# It skips over the deck like a thrown stone, wet all the way.
			var f := AbilityFx.Follow.new()
			f.target = pet
			f.offset = Vector3(0, 0.55, 0)
			f.face_motion = true
			f.max_time = maxf(float(ev.get("dl", 0.25)), 0.1) + 0.45
			f.linger = 0.7
			if AbilityFx.spawn_into_world(f, pet.global_position + f.offset):
				var seen := PilotFx.Seen.new()
				seen.unit = pet
				f.add_child(seen)
				RayFx.light(f, MARSH, [[Vector3(0, 0, 0.2), Vector3(0, 0.1, -2.4), 0.8, 0.12], [Vector3(0.2, -0.1, 0), Vector3(0.35, 0.2, -1.8), 0.4, 0.14], [Vector3(-0.2, -0.1, 0), Vector3(-0.35, 0.2, -1.8), 0.4, 0.14]], 60.0, {"flow": 9.0, "foot": 0.1, "tip": 0.7, "taper": -0.2, "boil": 1.2})
				PilotFx.path(f, 0.8, func(root: Node3D, _way: Vector3, n: int) -> void:
					_splash(root, 0.6, 7)
					if n % 2 == 0:
						_reeds(root, 2, 0.45, 0.7, 0.5, 0.0, 0.5), 0.9)
		"red_giant":
			_giant(pet, float(ev.get("dl", 0.4)), clampf(float(ev.get("dur", 8.0)), 1.0, 12.0), float(ev.get("ar", 2.0)))


## Red Giant: the bog rises round the Pickler and keeps it company.
func _giant(pet: Node3D, wait: float, long: float, r: float) -> void:
	var was := SkinKit.painting
	SkinKit.painting = null
	var on := Giant.new()
	on.grace = wait + 0.4
	on.add_to_group("ability_fx")
	pet.add_child(on)
	var rings := []
	for i in 4:
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.8), Vector3(0, 0.15 + 0.4 * i, 0)), 0.04 * i, 0.26])
	StrandFx.up(on, StrandFx.hoop(), VINE, rings, maxf(wait, 0.2) * 0.9, {"swell": Vector2(1.0, 0.15), "taper": 0.0, "braid": 12.0})
	_splash(on, r * 0.75, 24, wait)
	_loops(on, 8, r * 0.42, r * 0.28, r * 0.95, 0.9, GIANT, wait, 0.0, 0.46)
	_reeds(on, 7, r * 0.55, r * 0.8, 1.6, wait)
	# Marsh light licks round it for as long as it lasts.
	on.corona = FlameFx.light(on, MARSH, FlameFx.ring(8, r * 0.36, r * 0.22, r * 0.30, wait + 0.4), maxf(long, 6.0), Vector2.ZERO, false)
	PilotFx.beat(on, 0.9, INF, 1.4, func(at: Node3D, n: int) -> void:
		Finds.watch(at, 3, r * 0.5, r * 0.32, 0.36, 1.0)
		_reeds(at, 3, r * 0.52, r * 0.55, 1.1, 0.0, 0.1)
		_wisps(at, 5, r * 0.5, 1.4, 1.0)
		if n % 2 == 0:
			_splash(at, 0.6, 7), wait + 0.8)
	SkinKit.painting = was


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	match rec.ground:
		"solar_flare":
			_loops(root, 7, 0.55 * sc, 0.42 * sc, 1.3 * sc, 0.7)
			_wisps(root, 18, 0.7 * sc, 1.8 * sc, 0.9)
			_splash(root, 0.8 * sc, 12)
			var on := PilotFx.held(u, 5.2)
			if on != null:
				FlameFx.light(on, MARSH, FlameFx.ring(5, 0.45 * sc, 0.32 * sc, 0.5 * sc, 0.4), 4.4, Vector2.ZERO, false)
				PilotFx.beat(on, 0.7, 4.5, 1.1, func(at: Node3D, n: int) -> void:
					_wisps(at, 5, 0.6 * sc, 1.2 * sc, 0.8)
					if n % 2 == 0:
						Finds.watch(at, 2, 0.7 * sc, 0.4 * sc, 0.28 * sc, 0.8), 0.7)
			return true
		"docking_burn":
			# Lily pads close round them: the shield.
			var ring := []
			for i in 9:
				var a := TAU * i / 9.0
				var way := Vector3(sin(a), 0, cos(a))
				ring.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 1.25) * Basis.from_scale(Vector3.ONE * 0.62 * sc), way * 0.78 * sc + Vector3(0, (0.5 + 0.55 * (i % 3) * 0.8) * sc, 0)), 0.04 * i])
			Finds.stand(root, Finds.lily(), ring, 0.85, {"sway": 0.05})
			Sea.pool(root, BOG, 1.3 * sc, 1.1, {"thick": 0.5, "spread": 0.3})
			_splash(root, 0.7 * sc, 10)
			if AbilityFx._ok(src) and u != src:
				StrandFx.cord(src, u, 0.7, MARSH, VINE, 0.24)
			return true
	return false


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	var big := 1.4 if rec.ground == "red_giant" else 1.0
	_splash(feet, 0.9 * sc * big, 16, 0.0, Vector3(0, 0.4, 0))
	_reeds(feet, 6, 0.65 * sc * big, 1.0 * sc * big, 0.6, 0.0, 0.5)
	TossFx.fling(feet, TossFx.shard(), PEAT, Color("A8A048"), 8, Vector3(0, 0.4, 0), {"size": 0.24, "out": 3.0, "up": 4.0, "life": 0.8, "heat": 0.1})


## Binary Lock pays out: vines snap shut on the target, and a frog leaves.
func struck(_ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var coils := []
	for i in 2:
		coils.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(1.1, 1.4, 1.1)), Vector3(0, 0.1, 0)), 0.0, 0.32])
	StrandFx.up(root, StrandFx.helix(1.1, 0.12), VINE, coils, 0.55, {"spin": 7.0, "draw_time": 0.22, "swell": Vector2(1.2, 0.7), "braid": 8.0})
	_splash(root, 0.9, 14)
	Finds.watch(root, 2, 0.4, 1.7, 0.42, 0.5)
	PropFx.play(root, Finds.frog(), 1, 1.0, 4.0, func(_i: int, t: float) -> Transform3D:
		var hop := absf(sin(t * TAU))
		return Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.RIGHT, -0.5 * cos(t * TAU)) * Basis.from_scale(Vector3.ONE * 0.42 * PropFx.pop(t, 1.0)), Vector3(0.4 + 1.5 * t, 0.9 * hop * (1.0 - 0.4 * t), 0.4 + 0.9 * t)))
	return true


## The frog has just hopped after him (the model's own recall): rings on still
## water, and one lily left on it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, BOG, 1.1 * sc, 1.6, {"thick": 0.6, "spread": 0.3})
	_splash(root, 0.45 * sc, 8)
	Finds.stand(root, Finds.lily(), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.5 * sc), Vector3(0.2, 0.07, 0.1)), 0.0]], 1.3, {"sway": 0.1, "turn": 0.8})
	_wisps(root, 9, 0.9 * sc, 1.3 * sc, 1.2)
	return true


## He has melted into his puddle (the model's own death). The reeds take it back.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	for i in 3:
		_splash(root, 0.5 * sc, 7, 0.25 * i)
	MomentKit.later(root, Finds.AFTER, func() -> void:
		SkinKit.painting = null
		# The model's puddle goes at 1.75 s; its water and its lily stay a little.
		Sea.pool(root, BOG, 0.95 * sc, 1.3, {"thick": 0.6, "spread": 0.15})
		Finds.stand(root, Finds.lily(), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.5 * sc), Vector3(0, 0.07, 0)), 0.1]], 1.0, {"sway": 0.08, "turn": 0.8})
		_reeds(root, 7, 0.8 * sc, 1.0 * sc, 1.2)
		Finds.watch(root, 3, 0.75 * sc, 0.5 * sc, 0.32 * sc, 1.0, 0.25)
		_wisps(root, 10, 0.8 * sc, 1.4 * sc, 1.2))
	return true
