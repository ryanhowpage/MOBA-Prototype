extends "res://visuals/fx_kits/infall.gd"
## Nautilus: shells drawn chamber by chamber on the floor, pearl dust, and
## feelers of light. Every width, range and time is Infall's own.

const Falling := preload("res://visuals/fx_kits/skins/falling.gd")
const SAND := [Color("7A6A56"), Color("F0E4CC")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/infall_nautilus.gdshader")
	gas = ["A8783A", "F6E2B8", "FFFDF4"]
	dust = ["7A6A56", "F0E4CC"]
	red = gas
	chips = ["F2E4CE", "FFF6E0"]
	heat = [Color("8a6230"), Color("f3dcae"), Color("fffdf2")]
	ember = Color(0.95, 0.84, 0.62)
	mark = Color(0.95, 0.60, 0.22)
	ring_shader = preload("res://visuals/fx_kits/skins/infall_nautilus_ring.gdshader")
	shell_shader = preload("res://visuals/fx_kits/skins/infall_nautilus_shell.gdshader")


## Pearls thrown from `at`.
func _pearls(root: Node3D, at: Vector3, count: int, out: float, up: float, size := 0.26, life := 0.8, delay := 0.0) -> void:
	PropFx.play(root, Falling.pearl(), count, life + delay, out + up + 1.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t - delay, at, out, up, size, life) if t > delay else PropFx.GONE)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"fall_in":
			Falling.draw_shell(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0)), 1.0 * sc, gas, 0.7, 0.25, 0.1)
		"last_ring":
			_pearls(root, Vector3(0, 0.7, 0) * sc, 12, 4.2, 3.4, 0.3, 1.0)


## Seven feelers of light reach out through the strip and feel along its edge.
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
	var arms := []
	for i in 7:
		var k := (i + 0.5) / 7.0
		var long := reach * (0.97 - 0.12 * RiseFx.odd(i * 3))
		arms.append([Transform3D(Basis(Vector3.UP, yaw + lerpf(-half, half, k)) * Basis.from_scale(Vector3(long * (1.0 if i % 2 == 0 else -1.0), long, long)), Vector3(0, 0.55, 0)), 0.15 * k, 0.26])
	StrandFx.up(root, Falling.feeler(), gas, arms, 0.6, {"draw_time": 0.16, "taper": 0.35, "beads": 3.0, "bead_speed": -2.0, "wriggle": 0.05})


## A shell that stands before her and shuts one room after another.
func _clock(root: Node3D, sc: float) -> void:
	Falling.draw_shell(root, Falling.upright(Vector3(0, 1.25 * sc, 0)), 1.2 * sc, gas, 1.1, 0.6, 0.15, 0.6)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	_pearls(root, Vector3.ZERO, 3 if rec.ground != "last_ring" else 7, 1.6, 2.0, 0.2, 0.65)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	match what:
		"e_land":
			var r := float(ev.get("r", 2.2))
			Falling.draw_shell(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0)), r * 0.86, gas, 0.95, 0.34, 0.15)
			_pearls(root, Vector3(0, 0.2, 0), 8, 2.6, 3.0)
		"r_cross":
			_pearls(root, Vector3(0, 0.8, 0), 6, 1.8, 2.2, 0.24, 0.7)


## Pearls that roll down the shell's one long room to its middle.
func ring_more(z: InfallRing, look: Node3D, _rec: Dictionary) -> void:
	const N := 9
	var total: float = maxf(z.total, 1.0)
	PropFx.play(look, Falling.pearl(), N, total + 1.0, z.radius + 1.0, func(i: int, t: float) -> Transform3D:
		if not is_instance_valid(z):
			return PropFx.GONE
		var k := fposmod(t / 4.5 + float(i) / N, 1.0)
		var phi := k * TAU * 2.3
		var r := z.radius * 0.93 * pow(0.40, phi / TAU)
		var show := smoothstep(0.0, 0.06, k) * smoothstep(1.0, 0.88, k) * clampf(z.left / 0.3, 0.0, 1.0) * clampf(t / 0.3, 0.0, 1.0)
		var size := 0.46 * lerpf(1.0, 0.45, k) * show
		return Transform3D(Basis(Vector3.RIGHT, phi * 4.0) * Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), Vector3(sin(phi - 0.35) * r, 0.02 + size * 0.25, cos(phi - 0.35) * r)))


## Two feelers snap out and let go.
func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap, 1.0, 2.1)
	var arms := []
	for s: float in [-1.0, 1.0]:
		arms.append([Transform3D(Basis(Vector3.UP, 0.24 * s) * Basis.from_scale(Vector3(s * 1.6, 1.2, 1.0) * reach), Vector3(0.2 * s, -0.1, 0)), 0.0 if s < 0.0 else 0.04, 0.22])
	StrandFx.up(pivot, Falling.feeler(), gas, arms, 0.32, {"draw_time": 0.09, "taper": 0.4})
	AbilityFx.flash(pivot, Vector3(0, 0, reach), Color(gas[1]), 0.7, 0.18)
	_pearls(pivot, Vector3(0, 0, reach), 4, 1.5, 1.6, 0.17, 0.5, 0.05)
	return true


## The shell has spun away to a dot a meter up. The dot goes out, a ring of
## pearl dust closes where it hung, and one drop rings on the floor.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	var dot := Vector3(0, 0.95, 0.05) * sc
	AbilityFx.flash(root, dot, Color(gas[2]), 0.9 * sc, 0.3)
	Falling.draw_shell(root, Falling.upright(dot), 0.75 * sc, gas, 0.7, 0.28, 0.09)
	StrandFx.up(root, StrandFx.hoop(), gas, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3(0, 0.08, 0)), 0.42, 0.10], [Transform3D(Basis.from_scale(Vector3.ONE * 1.2 * sc), Vector3(0, 0.08, 0)), 0.52, 0.07]], 0.6, {"swell": Vector2(0.1, 1.0), "taper": 0.0})
	PropFx.play(root, Falling.pearl(), 1, 1.0, 2.0, func(_i: int, t: float) -> Transform3D:
		var y := maxf(dot.y - 4.9 * t * t * 1.0, 0.06)
		var k := clampf(t / 0.08, 0.0, 1.0) * clampf((1.0 - t) / 0.3, 0.0, 1.0)
		return Transform3D(Basis.from_scale(Vector3.ONE * 0.3 * sc * maxf(k, 0.001)), Vector3(0, y, 0.05)))
	return true


## Two flickers, then the sea dust sinks off her. Sand jumps where the shell
## comes to rest; when she is gone her shell is left on the floor in light, and
## its rooms go out.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	for at: float in [0.04, 0.29]:
		MomentKit.later(root, at, func() -> void: AbilityFx.flash(root, Vector3(0, 1.3, 0.2) * sc, Color(gas[1]), 1.0 * sc, 0.16))
	PuffFx.burst(root, SAND[0], SAND[1], PuffFx.disc(6, 0.7 * sc, 0.4 * sc, 0.3, 0.35), 0.9, 0.3, {"rise": -0.4})
	MomentKit.later(root, 0.95, func() -> void:
		PuffFx.burst(root, SAND[0], SAND[1], PuffFx.ring(12, 0.65 * sc, 0.55 * sc, 1.3, 0.35), 0.8, 0.5)
		StrandFx.up(root, StrandFx.hoop(), gas, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, 0.08, 0)), 0.0, 0.09]], 0.5, {"swell": Vector2(0.4, 1.0), "taper": 0.0}))
	MomentKit.later(root, 1.55, func() -> void:
		Falling.draw_shell(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)), 1.0 * sc, gas, 1.2, 0.45, 0.13)
		PuffFx.burst(root, SAND[0], SAND[1], PuffFx.disc(6, 0.6 * sc, 0.5 * sc), 0.7, 0.35)
		_pearls(root, Vector3(0, 0.35, 0) * sc, 7, 1.0, 1.6, 0.24 * sc, 1.0))
	return true
