extends "res://visuals/fx_kits/strafe.gd"
## Quick Draw (Strafe): powder smoke, brass and late sun. Both guns spin on
## the slide, six shells orbit the hands while Hot Mags lasts, Pin Down
## stitches sparks at the target's feet, and Overclock lights the evening
## sun with a tumbleweed rolling past.

const SUN := ["B0580A", "FFB23E", "FFF4D0"]
const DAY := ["8A6A3A", "FFE3A0", "FFFFFF"]
const SHELL := Color("D9A441")
const STEELY := Color("8E98A6")
const SAND := [Color("6B5638"), Color("DCC59A")]
const SMOKE := [Color("6E6A64"), Color("E8E2D6")]


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


# ---------------------------------------------------------------- pieces

func _brass(root: Node3D, count: int, at: Vector3, up: float, size := 0.26, side := 0.0, delay := 0.0) -> void:
	_own()
	TossFx.fling(root, TossFx.casing(), SHELL, Color(SUN[1]), count, at,
		{"size": size, "out": 2.0, "up": up, "life": 0.95, "heat": 0.35, "metal": 0.4, "delay": delay, "aim": Vector3(side, 0, -0.25) if side != 0.0 else Vector3.ZERO})


## The spent shells, tipped out of both cylinders.
func _mags(root: Node3D, sc: float) -> void:
	for s in [-1.0, 1.0]:
		_brass(root, 6, Vector3(s * 0.4, 1.0, 0.25) * sc, 2.6, 0.24 * sc, s)


func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.5) -> void:
	_own()
	PuffFx.burst(root, SAND[0], SAND[1], puffs, life, thick, {"dense": 0.2, "rise": 0.35})


## Powder smoke off a muzzle.
func _smoke(root: Node3D, at: Vector3, way: Vector3, size: float, life := 0.6) -> void:
	PuffFx.burst(root, SMOKE[0], SMOKE[1], [[at, way * 1.6 + Vector3(0, 0.4, 0), size, 0.0], [at + way * 0.15, way * 2.4 + Vector3(0, 0.7, 0), size * 0.8, 0.03], [at, way * 0.8 + Vector3(0, 1.0, 0), size * 0.7, 0.07]], life, 0.4)


## A muzzle flash: a short star of fire at `at`.
func _flash(root: Node3D, at: Vector3, size: float, delay := 0.0, way := Vector3(0, 0, 1)) -> void:
	var rays := [[at, way * size * 1.6, size * 0.5, delay]]
	for i in 4:
		var side := Basis(way, TAU * i / 4.0 + 0.6) * Vector3.UP
		rays.append([at, (side + way * 0.6) * size * 0.8, size * 0.28, delay])
	RayFx.light(root, SUN, rays, 0.16, {"tip": 0.2, "taper": 0.8, "flow": 10.0})


## Six shells circle the hands, and drop one after another as `life` runs out.
func _six(root: Node3D, sc: float, life: float) -> void:
	_own()
	var hub := AbilityFx.Spin.new()
	hub.rate = 3.4
	hub.position = Vector3(0, 1.0, 0.15) * sc
	hub.rotation.x = 0.12
	root.add_child(hub)
	for i in 6:
		var a := TAU * i / 6.0
		var at := Vector3(sin(a), 0, cos(a)) * 0.92 * sc
		var shell := GearFx.prop(hub, TossFx.casing(), SHELL, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * 0.34 * sc), at), 0.35, Color(SUN[1]))
		var tw := shell.create_tween()
		tw.tween_interval(life * (i + 1) / 6.0 - 0.02)
		tw.tween_property(shell, "position", at * 1.15 + Vector3(0, 0.28, 0) * sc, 0.10).set_ease(Tween.EASE_OUT)
		tw.tween_property(shell, "position", at * 1.3 + Vector3(0, -0.98, 0) * sc, 0.24).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(shell, "rotation:x", 5.0, 0.24)
		tw.tween_interval(0.15)
		tw.tween_callback(shell.queue_free)
	StrandFx.up(hub, StrandFx.hoop(), SUN, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.92 * sc), Vector3.ZERO), 0.0, 0.09]], life, {"taper": 0.0, "strength": 0.55})


# ---------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"slide_step":
			_dust(root, PuffFx.ring(10, 0.4 * sc, 0.75 * sc, 2.8, 0.4))
		"hot_mags":
			_mags(root, sc)
			StrandFx.up(root, StrandFx.hoop(), SUN, [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 0.85, 0) * sc), 0.0, 0.22]], 0.4, {"swell": Vector2(0.3, 1.1), "taper": 0.0})
		"pin_down":
			_brass(root, 6, Vector3(0, 1.1, 0.2) * sc, 4.5, 0.28)
			_dust(root, PuffFx.ring(8, 0.5 * sc, 0.6 * sc, 2.4, 0.3), 0.7, 0.4)
		"overclock":
			_sundown(root, sc)
		"true_shot":
			_badge(root, Vector3(0, 2.35, 0) * sc, 0.95 * sc, 0.6)
			_brass(root, 6, Vector3(0, 1.2, 0) * sc, 5.0, 0.28)
			PilotFx.sparks(root, Color(SUN[1]), Vector3(0, 1.1, 0.4) * sc, Vector3.ZERO, 12, 4.0, 0.13)
		_:
			# A tally: one shell flips up off the belt.
			_brass(root, 2, Vector3(0, 1.4, 0.2) * sc, 4.6, 0.28)
			PilotFx.sparks(root, Color(SUN[1]), Vector3(0, 1.3, 0.3) * sc, Vector3.ZERO, 7, 2.6, 0.12)


## The lawman's star.
func _badge(root: Node3D, at: Vector3, size: float, life: float) -> void:
	StrandFx.up(root, StrandFx.sign_of("quick_badge", Array(KeepFx.star_corners(5, 0.5, 0.21))), SUN, [[StrandFx.facing(at, size), 0.0, 0.13 * size], [StrandFx.facing(at, size * 1.35), 0.05, 0.06 * size]], life, {"taper": 0.0, "swell": Vector2(0.4, 1.1)})


## Overclock: low sun behind her, long rays over the deck, and a tumbleweed.
func _sundown(root: Node3D, sc: float) -> void:
	PaneFx.pool(root, Color("FFA83A"), 2.6 * sc, 1.5, 0.6)
	var turn := root.global_basis.orthonormalized().inverse() if root.is_inside_tree() else Basis.IDENTITY
	var rays := []
	for i in 9:
		var a := PI * (i + 0.5) / 9.0
		var way := turn * Vector3(cos(a), 0.9 * sin(a) + 0.08, -0.35 * sin(a))
		rays.append([turn * Vector3(0, 0.9, -0.5) * sc + way * 1.05 * sc, way * (1.5 + 0.7 * (i % 2)) * sc, 0.34 * sc, 0.02 * absi(i - 4)])
	RayFx.light(root, SUN, rays, 0.9, {"tip": 0.15, "taper": 0.85, "flow": 3.0})
	StrandFx.up(root, StrandFx.hoop(), SUN, [[Transform3D(turn * Basis(Vector3.RIGHT, PI / 2.0 - 0.5) * Basis.from_scale(Vector3.ONE * 1.05 * sc), turn * Vector3(0, 0.95, -0.5) * sc), 0.0, 0.3 * sc]], 1.0, {"taper": 0.0, "swell": Vector2(0.4, 1.0)})
	_mags(root, sc)
	_dust(root, PuffFx.ring(11, 0.7 * sc, 0.85 * sc, 3.2, 0.5), 0.95)
	# Rolls past in front of her feet, left to right as the camera sees it.
	var weed := Node3D.new()
	root.add_child(weed)
	var ball := Node3D.new()
	weed.add_child(ball)
	KeepFx.woven(GearFx.prop(ball, _tumbleweed(), Color("B08A4E"), Transform3D(Basis.from_scale(Vector3.ONE * 0.42 * sc), Vector3.ZERO)))
	var from := turn * Vector3(-2.6, 0, 1.15) * sc
	var to := turn * Vector3(2.9, 0, 0.95) * sc
	var secs := 1.5
	ball.position = from + Vector3(0, 0.42 * sc, 0)
	weed.scale = Vector3.ONE
	var axis := (to - from).cross(Vector3.DOWN).normalized()
	var roll := func(t: float) -> void:
		var p := from.lerp(to, t)
		ball.position = p + Vector3(0, (0.42 + 0.42 * absf(sin(t * PI * 3.0)) * (1.0 - 0.4 * t)) * sc, 0)
		var grown := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.9, 1.0, t))
		ball.basis = Basis(axis, t * (to - from).length() / (0.42 * sc)) * Basis.from_scale(Vector3.ONE * maxf(grown, 0.02))
	roll.call(0.0)
	var tw := weed.create_tween()
	tw.tween_method(roll, 0.0, 1.0, secs)
	tw.tween_callback(weed.queue_free)


## A ball of dry twigs one unit in radius.
static func _tumbleweed() -> ArrayMesh:
	return GearFx._made("quick_tumbleweed", func() -> Array:
		var parts := []
		for i in 11:
			var turn := Basis(Vector3(RiseFx.odd(i) - 0.5, RiseFx.odd(i + 20) - 0.5, RiseFx.odd(i + 50) - 0.5).normalized(), TAU * RiseFx.odd(i + 70))
			var r := 0.72 + 0.28 * RiseFx.odd(i + 90)
			parts.append([GearFx._ring(r - 0.045, r + 0.045, 12, 4), Transform3D(turn, Vector3(RiseFx.odd(i + 7) - 0.5, RiseFx.odd(i + 8) - 0.5, RiseFx.odd(i + 9) - 0.5) * 0.2)])
		return parts)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_own()
	var sc := AbilityFx._scale(u)
	var ahead := PilotFx.aimed(root, u.global_basis.z)
	match rec.ground:
		"slide_step":
			# Both guns go once round on their fingers as she slides.
			var hands := PilotFx.held(u, 0.45)
			if hands != null:
				for s in [-1.0, 1.0]:
					StrandFx.up(hands, StrandFx.arc(5.4), DAY, [[Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.48 * sc), Vector3(0.55 * s, 1.0, 0.45) * sc), 0.0, 0.2 * sc], [Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3.ONE * 0.33 * sc), Vector3(0.55 * s, 1.0, 0.45) * sc), 0.04, 0.12 * sc]], 0.38, {"draw_time": 0.2, "wriggle": 0.0})
			return
		"hot_mags":
			for s in [-1.0, 1.0]:
				_smoke(ahead, Vector3(0.42 * s, 1.05, 0.4) * sc, Vector3(0.5 * s, 0.6, 0.3), 0.45 * sc)
		"pin_down":
			# Both hammers fanned: three quick flashes from each barrel.
			for s in [-1.0, 1.0]:
				for k in 3:
					_flash(ahead, Vector3(0.3 * s, 1.15 + 0.05 * k, 1.15) * sc, 0.55 * sc, 0.045 * k + (0.02 if s > 0.0 else 0.0))
				_smoke(ahead, Vector3(0.3 * s, 1.15, 1.3) * sc, Vector3(0.3 * s, 0.2, 1.0), 0.5 * sc, 0.7)
			return
		"overclock":
			pass
		_:
			return
	var long := clampf(float(ev.get("dur", 3.0)), 0.5, 14.0)
	var on := PilotFx.held(u, long + 0.6)
	if on == null:
		return
	if rec.ground == "hot_mags":
		_six(on, sc, long)
		return
	# The late sun stays on her for as long as it lasts.
	StrandFx.up(on, StrandFx.hoop(), SUN, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0) * sc), Vector3(0, 0.12, 0)), 0.0, 0.16]], long, {"taper": 0.0, "beads": 6.0, "bead_speed": 1.2, "strength": 0.6})
	AbilityFx.particles(on, {"tex": "dot", "col": Color(SUN[1]), "ring": [0.5 * sc, 0.95 * sc], "pos": Vector3(0, 0.2, 0), "dir": Vector3.UP, "spread": 15.0, "speed": 0.9,
		"amount": 16, "life": 1.3, "size": 0.09})
	PilotFx.beat(on, 0.5, long, 0.8, func(at: Node3D, n: int) -> void:
		SkinKit.painting = null
		var s := 1.0 if n % 2 == 0 else -1.0
		_smoke(at, Vector3(0.42 * s, 1.0, 0.45) * sc, Vector3(0.2 * s, 0.8, 0.1), 0.32 * sc, 0.7))


## Slide Step: a long dust slide, with sparks off both spurs.
func dash(u, rec: Dictionary) -> bool:
	_own()
	if rec.ground != "slide_step":
		return false
	var f := PilotFx.dash(u, 0.12)
	if f == null:
		return true
	for s in [-1.0, 1.0]:
		AbilityFx.particles(f, {"tex": "spark", "col": Color(SUN[1]), "pos": Vector3(0.26 * s, 0.05, -0.1), "dir": Vector3(0.4 * s, 0.6, -1).normalized(), "spread": 22.0, "speed": 6.0,
			"gravity": Vector3(0, -9, 0), "amount": 22, "life": 0.45, "size": 0.15, "world": true})
	PilotFx.path(f, 0.45, func(root: Node3D, _way: Vector3, n: int) -> void:
		SkinKit.painting = null
		var s := 1.0 if n % 2 == 0 else -1.0
		var k := RiseFx.odd(n * 3)
		_dust(root, [[Vector3(-0.3 * s, 0.15, 0), Vector3(-1.0 * s - k, 0.5 + 0.8 * k, -0.6), 0.6 + 0.5 * k, 0.0], [Vector3(0.25 * s, 0.12, -0.2), Vector3(0.9 * s, 0.35, -0.5), 0.95 - 0.4 * k, 0.03]], 0.75 + 0.25 * k, 0.45)
		TossFx.fling(root, RiseFx.rock(), SAND[0], SAND[1], 2, Vector3(0.3 * s, 0.1, 0), {"size": 0.13, "out": 1.8, "up": 2.4, "life": 0.6, "heat": 0.0}), 1.2)
	return true


## Pin Down lands: a line of sparks stitches the deck at their feet.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_own()
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	_flash(f, Vector3(0, 0.1, -0.35) * sc, 0.75 * sc, 0.0, Vector3(0, 0, -1))
	PilotFx.sparks(f, Color(SUN[1]), Vector3.ZERO, Vector3(0, 0.5, 1), 14, 6.0)
	_smoke(f, Vector3(0, 0.1, 0.3) * sc, Vector3(0, 0.3, 1.0), 0.7 * sc, 0.6)
	if not rec.ground == "pin_down" or not AbilityFx._ok(u):
		return
	# Six rounds across their boots, one after another.
	var jets := []
	var chips := []
	for i in 6:
		var at := Vector3(-1.0 + 0.4 * i, 0.0, 0.18 * (1 if i % 2 == 0 else -1)) * sc
		at.y = -u.global_position.y + 0.05 if root.global_position.y < 0.4 else -root.global_position.y + 0.05
		jets.append([at, Vector3(0.12 * (i - 2.5), 0.95 + 0.25 * (i % 2), -0.25) * sc, 0.30 * sc, 0.045 * i])
		chips.append([at, Vector3(0.3 * (i - 2.5), 1.6, 0), 0.55, 0.045 * i])
	RayFx.light(f, SUN, jets, 0.24, {"tip": 0.25, "taper": 0.7, "flow": 9.0})
	_dust(f, chips, 0.8, 0.5)
	TossFx.fling(f, TossFx.shard(), Color("59637A"), Color(SUN[1]), 8, Vector3(0, -0.7, 0) * sc, {"size": 0.2, "out": 2.6, "up": 3.4, "life": 0.7, "heat": 0.4})


## Pin Down in flight: two bullets side by side, each with its tracer.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	_own()
	var back := Vector3(0, 0, -1)
	var slug := GearFx._made("quick_slug", func() -> Array:
		return [[GearFx._cyl(0.02, 0.15, 0.36, 10), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.36))], [GearFx._cyl(0.15, 0.15, 0.36, 10), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)],
			[GearFx._ring(0.13, 0.18, 10, 6), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, -0.14))]])
	var rays := []
	for s in [-1.0, 1.0]:
		var at := Vector3(w * 0.34 * s, 0, 0.12 * s)
		GearFx.prop(node, slug, SHELL, Transform3D(Basis.from_scale(Vector3.ONE * w * 0.95), at), 0.5, Color(SUN[1]))
		rays.append([at + back * 0.1, back * 2.2, w * 0.34, 0.0])
	RayFx.light(node, SUN, rays, 60.0, {"flow": 16.0, "tip": 0.55, "taper": 0.75})
	AbilityFx.particles(node, {"tex": "dot", "col": Color(SMOKE[1], 0.5), "pos": back * 0.4, "sphere": 0.15, "dir": back, "spread": 20.0, "speed": 0.6, "amount": 20, "life": 0.5, "size": 0.2, "world": true})
