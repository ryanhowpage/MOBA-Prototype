extends "res://visuals/fx_kits/infall.gd"
## Hula Hoop: striped hoops that roll, spin and drop over whoever is there, and
## confetti. The light is Infall's own in the skin's two colors.

const Falling := preload("res://visuals/fx_kits/skins/falling.gd")


func _init() -> void:
	super()
	dust = ["6A5A86", "E8DCF6"]
	red = gas
	mark = Color(1.0, 0.62, 0.20)
	ring_shader = preload("res://visuals/fx_kits/skins/infall_hula_hoop_ring.gdshader")


## A hoop that drops from `from` m up to `to` around `at`, spinning, and wobbles
## to a stop.
func _drop(root: Node3D, at: Vector3, r: float, from: float, to: float, life: float, delay := 0.0, thick := 0.09) -> void:
	PropFx.play(root, Falling.hoop(thick), 1, life + delay, from + r, func(_i: int, t: float) -> Transform3D:
		t -= delay
		var k := PropFx.pop(t, life, 0.1, 0.18)
		if k <= 0.0:
			return PropFx.GONE
		var fall := clampf(t / 0.22, 0.0, 1.0)
		var rest := maxf(t - 0.22, 0.0)
		var tip := 0.35 * exp(-3.2 * rest) * (1.0 if rest > 0.0 else fall)
		return Transform3D(Basis(Vector3(cos(t * 15.0), 0, sin(t * 15.0)), tip) * Basis(Vector3.UP, t * 9.0) * Basis.from_scale(Vector3(r, 1.0, r) * k), at + Vector3.UP * (lerpf(from, to, fall * fall) + r * absf(sin(tip)) * 0.6)))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"soft_clock":
			# Three hoops go round her at three speeds.
			PropFx.play(root, Falling.hoop(0.1), 3, 1.2, 3.0, func(i: int, t: float) -> Transform3D:
				var k := PropFx.pop(t - 0.06 * i, 1.1, 0.14, 0.2)
				if k <= 0.0:
					return PropFx.GONE
				var way := t * (5.0 - i) + i * 2.0
				return Transform3D(Basis(Vector3(cos(way), 0, sin(way)), 0.22) * Basis(Vector3.UP, way) * Basis.from_scale(Vector3(0.95 - 0.1 * i, 1, 0.95 - 0.1 * i) * sc * k), Vector3(0.1 * cos(way), 0.6 + 0.55 * i, 0.1 * sin(way)) * sc))
		"last_ring":
			Falling.confetti(root, Vector3(0, 1.0, 0) * sc, 30, 3.4, 2.6, 1.5)


func _clock(_root: Node3D, _sc: float) -> void:
	pass


## Three hoops roll out across the strip.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	if rec.ground != "torn":
		return
	var a: AbilityData = u.abilities.get("Q")
	var reach: float = maxf(float(ev.get("rng", 0.0)), 0.0)
	if reach <= 0.0:
		reach = a.cast_range if a != null else 4.0
	var half := deg_to_rad(a.cone_angle if a != null else 120.0) * 0.5
	var dir := AbilityFx.aim_dir(ev, u)
	var yaw := atan2(dir.x, dir.z)
	const R := 0.62
	PropFx.play(root, Falling.hoop(0.12), 3, 0.75, reach + 1.0, func(i: int, t: float) -> Transform3D:
		t -= 0.05 * i
		var k := PropFx.pop(t, 0.62, 0.08, 0.16)
		if k <= 0.0:
			return PropFx.GONE
		var far := lerpf(0.7, reach - R, 1.0 - pow(1.0 - clampf(t / 0.42, 0.0, 1.0), 2.2))
		var turn := Basis(Vector3.UP, yaw + (i - 1) * half * 0.66)
		return Transform3D(turn * Basis(Vector3.RIGHT, far / R) * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(R, R, R) * k), turn * Vector3(0, R, far)))


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	_drop(root, Vector3.ZERO, 0.62 * sc, 1.5 * sc, -0.35 * sc, 0.75, 0.0, 0.13)
	Falling.confetti(root, Vector3.ZERO, 7, 1.0, 0.9, 0.7)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	match what:
		"e_land":
			var r := float(ev.get("r", 2.2))
			_drop(root, Vector3.ZERO, r * 0.93, 2.6, 0.08, 1.1, 0.0, 0.07)
			_drop(root, Vector3.ZERO, r * 0.55, 3.2, 0.08, 1.0, 0.08, 0.08)
			Falling.confetti(root, Vector3(0, 0.4, 0), 21, r, 2.0, 1.2)
		"r_cross":
			Falling.confetti(root, Vector3(0, 0.8, 0), 15, 1.6, 1.4, 1.0)


## The giant hoop itself: it comes down round the ring's edge, wobbles, and
## lies there turning.
func ring_more(z: InfallRing, look: Node3D, _rec: Dictionary) -> void:
	PropFx.play(look, Falling.hoop(0.035), 1, z.total + 1.0, z.radius + 2.0, func(_i: int, t: float) -> Transform3D:
		if not is_instance_valid(z):
			return PropFx.GONE
		var fall := clampf(t / 0.28, 0.0, 1.0)
		var rest := maxf(t - 0.28, 0.0)
		var tip := 0.10 * exp(-2.4 * rest) * fall
		var r := z.radius * (1.0 - pow(1.0 - minf(t / 0.3, 1.0), 3.0)) * clampf(z.left / 0.25, 0.0, 1.0)
		return Transform3D(Basis(Vector3(cos(t * 11.0), 0, sin(t * 11.0)), tip) * Basis(Vector3.UP, t * 0.8) * Basis.from_scale(Vector3(r, z.radius, r).max(Vector3.ONE * 0.001)), Vector3(0, lerpf(1.6, 0.05, fall * fall) + r * sin(tip) * 0.55, 0)))


## A hoop swung round her wrist.
func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap - 0.2, 0.9, 1.8)
	PropFx.play(pivot, Falling.hoop(0.15), 1, 0.32, reach + 1.0, func(_i: int, t: float) -> Transform3D:
		var a := lerpf(-1.3, 0.5, clampf(t / 0.16, 0.0, 1.0))
		return Transform3D(Basis(Vector3.UP, t * 24.0) * Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * 0.48 * PropFx.pop(t + 0.04, 0.36, 0.05, 0.1)), Vector3(sin(a) * reach, 0, cos(a) * reach)))
	SlashFx.cut(pivot, gas, 2.0, [[SlashFx.at(0.0, reach + 0.2, 0.0, 0.2), 0.0, 1.0]], 0.26, {"swell": Vector2(0.85, 1.0), "body": 0.3})
	Falling.confetti(pivot, Vector3(0, 0, reach), 6, 0.8, 0.6, 0.55, 0.06)
	return true
