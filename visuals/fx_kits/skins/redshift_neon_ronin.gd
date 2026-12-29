extends "res://visuals/fx_kits/redshift.gd"
## Neon Ronin (Redshift): one hot pink cut at a time, and the teal light it
## leaves standing. Slip draws a line through the street with her outlines
## along it, Blur puts her in neon rain, Recall Image is a gate of light she
## steps back through, and Light Delay hangs a sign over its mark that is cut
## to pieces when the strike arrives. Lag's wasted hit breaks a sign.

const PINK := ["A00C6E", "FF3CB4", "FFF0FA"]
const TEAL := ["0A6E80", "3CE8DC", "EFFFFD"]
const NIGHT := [Color("201A3A"), Color("6A5A9A")]
const TUBE := Color("241C3E")


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


## Redshift's near light is this skin's pink, her far light its teal.
static func _neon(colors: Array) -> Array:
	return TEAL if colors == FAR else PINK if colors == NEAR else colors


# ---------------------------------------------------------------- pieces

## Where she was: an outline in tube light, the wide hat first of all.
func _figure(root: Node3D, at: Vector3, colors: Array, tall: float, life: float, delay := 0.0) -> void:
	_own()
	var turn := root.global_basis.orthonormalized().inverse() if root.is_inside_tree() else Basis.IDENTITY
	var here := Transform3D(turn * Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3(tall, tall, 1)), at)
	var look := {"taper": 0.0, "swell": Vector2(1, 1), "wriggle": 0.02, "wriggle_size": 9.0}
	StrandFx.up(root, StrandFx.sign_of("ronin_hat", [Vector2(-0.24, 0.80), Vector2(0.0, 0.97), Vector2(0.24, 0.80)]), _neon(colors), [[here, delay, 0.15]], life, look)
	StrandFx.up(root, StrandFx.sign_of("ronin_coat", [Vector2(-0.08, 0.77), Vector2(-0.17, 0.66), Vector2(-0.14, 0.40), Vector2(-0.22, 0.02), Vector2(-0.05, 0.02), Vector2(0.0, 0.32), Vector2(0.05, 0.02), Vector2(0.22, 0.02), Vector2(0.14, 0.40), Vector2(0.17, 0.66), Vector2(0.08, 0.77)], false), _neon(colors), [[here, delay, 0.13]], life, look)
	# Her sword, slung at the hip in the other light.
	StrandFx.up(root, StrandFx.sign_of("ronin_sheath", [Vector2(-0.12, 0.52), Vector2(0.36, 0.24)], false), PINK if _neon(colors) == TEAL else TEAL, [[here, delay, 0.12]], life, look)


func _haze(root: Node3D, count: int, r: float, size: float, life: float, colors := NEAR, out := 0.5) -> void:
	_own()
	PuffFx.burst(root, NIGHT[0], Color(_neon(colors)[1]).lerp(NIGHT[1], 0.45), PuffFx.ring(count, r, size, out, 0.4), life, 0.26, {"glow": 0.5, "rise": 0.3})


## Her cut: a long thin crescent of pink, and the teal one that comes after it.
func _cut(root: Node3D, at: Transform3D, delay := 0.0, wide := 2.3, life := 0.42, thick := 0.13) -> void:
	_own()
	StrokeFx.sweep(root, PINK, wide, thick, [[at, delay]], life, {"draw": 0.22, "cover": 0.2, "power": 1.3})
	StrokeFx.sweep(root, TEAL, wide * 0.9, thick * 0.6, [[at.scaled_local(Vector3(0.9, 0.9, 0.9)), delay + 0.07]], life * 1.15, {"draw": 0.3, "cover": 0.1, "power": 0.9})


## Neon rain: short bright lines that fall in a ring `r` wide.
func _rain(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0) -> void:
	if delay > 0.0:
		MomentKit.later(root, delay, func() -> void: _rain(root, count, r, tall, life))
		return
	_own()
	for c in 2:
		AbilityFx.particles(root, {"tex": "spark", "col": Color([PINK, TEAL][c][1]), "size": 0.10, "amount": maxi(count / 2, 1), "life": life, "ring": [r * 0.35, r], "pos": Vector3(0, tall, 0),
			"dir": Vector3.DOWN, "spread": 2.0, "speed": tall / maxf(life, 0.1) * 0.95, "gravity": Vector3.ZERO, "once": true})


## A shop sign in tube light, facing the camera, that flickers on.
## `kind` 0 is her mark, a ring cut by one stroke; 1 a gate; 2 a blade.
func _sign(root: Node3D, at: Vector3, size: float, kind: int, life: float, delay := 0.0) -> void:
	_own()
	var turn := root.global_basis.orthonormalized().inverse() if root.is_inside_tree() else Basis.IDENTITY
	var here := Transform3D(turn, Vector3.ZERO) * StrandFx.facing(Vector3.ZERO, size)
	here.origin = at
	var look := {"taper": 0.0, "swell": Vector2(1, 1), "wriggle": 0.012, "wriggle_size": 11.0}
	if kind == 1:
		StrandFx.up(root, StrandFx.sign_of("ronin_gate_a", [Vector2(-0.62, 0.50), Vector2(-0.3, 0.44), Vector2(0.3, 0.44), Vector2(0.62, 0.50)], false), PINK, [[here, delay, 0.15 * size]], life, look)
		StrandFx.up(root, StrandFx.sign_of("ronin_gate_b", [Vector2(-0.46, 0.27), Vector2(0.46, 0.27)], false), TEAL, [[here, delay + 0.03, 0.12 * size]], life, look)
		for s in [-1.0, 1.0]:
			StrandFx.up(root, StrandFx.sign_of("ronin_gate_c%d" % int(s), [Vector2(0.36 * s, 0.44), Vector2(0.42 * s, -0.5)], false), PINK, [[here, delay + 0.05, 0.15 * size]], life, look)
		return
	if kind == 2:
		StrandFx.up(root, StrandFx.sign_of("ronin_blade", [Vector2(-0.45, -0.38), Vector2(-0.05, -0.10), Vector2(0.28, 0.20), Vector2(0.48, 0.46)], false), PINK, [[here, delay, 0.15 * size]], life, look)
		StrandFx.up(root, StrandFx.sign_of("ronin_guard", [Vector2(-0.36, -0.12), Vector2(-0.16, -0.36)], false), TEAL, [[here, delay, 0.13 * size]], life, look)
		return
	var ring := []
	for i in 17:
		var a := deg_to_rad(125.0 + 300.0 * i / 16.0)
		ring.append(Vector2(cos(a), sin(a)) * 0.45)
	StrandFx.up(root, StrandFx.sign_of("ronin_ring", ring, false), TEAL, [[here, delay, 0.16 * size]], life, look)
	StrandFx.up(root, StrandFx.sign_of("ronin_slash", [Vector2(-0.34, -0.28), Vector2(0.0, 0.06), Vector2(0.52, 0.46)], false), PINK, [[here, delay + 0.06, 0.18 * size]], life, look)


## A broken length of tube.
func _tubes(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	_own()
	for c in 2:
		TossFx.fling(root, RiseFx.cut("ronin_tube", PackedVector2Array([Vector2(-0.07, 0), Vector2(0.07, 0), Vector2(0.07, 1.0), Vector2(-0.07, 0.86)]), 0.14), TUBE, Color([PINK, TEAL][c][1]), maxi(count / 2, 1), at,
			{"size": 0.34, "out": 2.8, "up": 3.2, "life": 0.75, "heat": 1.5, "metal": 0.0, "gravity": 7.0}.merged(opts, true))


## Rings that fall in on a body standing at `root`.
func _fold(root: Node3D, colors: Array, sc: float, life: float) -> void:
	_own()
	var rings := []
	for i in 4:
		rings.append([Transform3D(Basis.from_scale(Vector3(1.25, 1, 1.25) * sc), Vector3(0, (0.15 + 0.55 * i) * sc, 0)), 0.05 * absf(i - 1.5), 0.2])
	StrandFx.up(root, StrandFx.hoop(), _neon(colors), rings, life, {"swell": Vector2(1.0, 0.12), "taper": 0.0, "spin": 6.0})
	_haze(root, 6, 0.35 * sc, 0.7 * sc, life * 1.3, colors)


# ---------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"slip":
			_figure(root, Vector3.ZERO, FAR, 2.0 * sc, 0.7)
			_haze(root, 6, 0.35 * sc, 0.5 * sc, 0.55, FAR, 2.4)
		"blur":
			_sign(root, Vector3(0, 2.55, 0) * sc, 1.0 * sc, 0, 0.55)
			_rain(root, 26, 1.1 * sc, 2.6 * sc, 0.4)
			StrandFx.up(root, StrandFx.hoop(), PINK, [[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.12, 0)), 0.0, 0.24], [Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, 0.12, 0)), 0.08, 0.16]], 0.5, {"swell": Vector2(0.2, 1.1), "taper": 0.0})
		"recall_image", "lag_swap":
			_sign(root, Vector3(0, 1.45, -0.35) * sc, 2.7 * sc, 1, 0.6)
			_fold(root, NEAR, sc, 0.42)
			_rain(root, 16, 0.9 * sc, 2.4 * sc, 0.35, 0.05)
		"light_delay":
			_figure(root, Vector3.ZERO, FAR, 2.2 * sc, 0.6)
			_sign(root, Vector3(0, 2.6, 0) * sc, 1.1 * sc, 2, 0.6)
			_haze(root, 7, 0.5 * sc, 0.7 * sc, 0.6, FAR, 1.4)
		_:
			StrandFx.up(root, StrandFx.hoop(), TEAL, [[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, 0.4 * sc, 0)), 0.0, 0.14], [Transform3D(Basis.from_scale(Vector3(0.7, 1, 0.7) * sc), Vector3(0, 1.1 * sc, 0)), 0.05, 0.12]],
				0.4, {"swell": Vector2(0.4, 1.1), "taper": 0.0})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "light_delay":
		return
	_own()
	# The blade is thrown out ahead as a line: pink first, teal behind it.
	var from := Vector3(0, 1.2, 0)
	var here := root.global_position
	var aim := Vector3(float(ev.get("px", here.x)), 1.0, float(ev.get("pz", here.z)))
	var to := aim - here
	if not Game.viewer_sees_landing(u.team, aim):
		to = from + (to - from).limit_length(2.5)
	StrandFx.up(root, StrandFx.line(), PINK, [PilotFx.span(from, to, 0.0, 0.3)], 0.35, {"taper": 0.0, "draw_time": 0.08})
	StrandFx.up(root, StrandFx.line(), TEAL, [PilotFx.span(from + Vector3(0, 0.12, 0), to + Vector3(0, 0.12, 0), 0.06, 0.16), PilotFx.span(from - Vector3(0, 0.12, 0), to - Vector3(0, 0.12, 0), 0.1, 0.12)], 0.5, {"taper": 0.0, "draw_time": 0.1})
	PilotFx.sparks(root, Color(PINK[1]), from + AbilityFx.aim_dir(ev, u) * 0.6, AbilityFx.aim_dir(ev, u), 12, 8.0)


## Slip: one straight cut down the street. Her teal outlines stand along it,
## and crescents open off the line as she passes.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "slip":
		return false
	_own()
	var f := PilotFx.dash(u, 0.0)
	if f == null:
		return true
	StrandFx.up(f, StrandFx.line(), PINK, [PilotFx.span(Vector3(0.35, 0.95, 1.5), Vector3(0.35, 0.95, -2.6), 0.0, 0.34)], 60.0, {"taper": 0.4})
	StrandFx.up(f, StrandFx.line(), TEAL, [PilotFx.span(Vector3(-0.35, 0.6, 0.4), Vector3(-0.35, 0.6, -2.2), 0.0, 0.14), PilotFx.span(Vector3(0.1, 1.6, 0.2), Vector3(0.1, 1.6, -2.4), 0.0, 0.14)], 60.0, {"taper": 0.6})
	PilotFx.path(f, 0.8, func(root: Node3D, _way: Vector3, n: int) -> void:
		SkinKit.painting = null
		if n % 2 == 0:
			_figure(root, Vector3.ZERO, FAR, 1.85, 0.42 + 0.07 * n)
		# The line she cut stays drawn on the deck.
		StrandFx.up(root, StrandFx.line(), PINK, [PilotFx.span(Vector3(0, 0.07, -0.45), Vector3(0, 0.07, 0.45), 0.0, 0.26)], 0.55 + 0.05 * n, {"taper": 0.0})
		_cut(root, StrokeFx.at(Vector3(0, 0.95, -0.3), 1.05, 0.0, 0.9 if n % 2 == 0 else -0.9, n % 2 == 1), 0.02, 1.9, 0.34)
		_haze(root, 2, 0.15, 0.55, 0.5, FAR), 1.1)
	return true


## Blur: she runs in rain of her own. Lines stream off her back, and drops
## ring on the deck round her feet.
func aura(root: Node3D, _rec: Dictionary, life: float, _sc: float) -> void:
	_own()
	PilotFx.mortal(root, root.get_parent())
	var wind := PilotFx.Wind.new()
	root.add_child(wind)
	for c in 2:
		var lines := []
		for i in 5:
			var a := TAU * (i + 0.5 * c) / 5.0
			lines.append(PilotFx.span(Vector3(sin(a) * 0.42, 1.0 + cos(a) * 0.7, -0.05), Vector3(sin(a) * 0.5, 1.0 + cos(a) * 0.75, -1.5 - 1.3 * RiseFx.odd(i + 9 * c)), 0.0, 0.13))
		StrandFx.up(wind, StrandFx.line(), [PINK, TEAL][c], lines, life * 1.6, {"beads": 2.0, "bead_speed": -5.0, "taper": 0.8})
		AbilityFx.particles(root, {"tex": "spark", "col": Color([PINK, TEAL][c][1]), "pos": Vector3(0, 2.3, 0), "ring": [0.35, 0.85], "ring_axis": Vector3.UP, "dir": Vector3.DOWN, "spread": 2.0,
			"speed": 5.5, "gravity": Vector3.ZERO, "amount": 14, "life": 0.4, "size": 0.10})
	PilotFx.beat(root, 0.22, life, 0.5, func(at: Node3D, n: int) -> void:
		SkinKit.painting = null
		var a := n * 2.4
		StrandFx.up(at, StrandFx.hoop(), TEAL if n % 2 == 0 else PINK, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.32), Vector3(cos(a) * 0.65, 0.07, sin(a) * 0.65)), 0.0, 0.09]], 0.4, {"swell": Vector2(0.1, 1.0), "taper": 0.0}))


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	_own()
	if rec.ground == "blur":
		_figure(root, Vector3(0, 0, -0.2), NEAR, 2.2 * sc, 0.35)
	return true


## Light Delay on its target: her sign hangs over them, buzzing, while a square
## of tube light closes in on their feet. It is shut when the strike arrives.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "light_delay" or not thing is Construct:
		return false
	_own()
	var life: float = maxf(thing.delay + thing.duration, 0.2)
	_sign(root, Vector3(0, 2.75, 0), 1.0, 0, life)
	var cage := Node3D.new()
	root.add_child(cage)
	for c in 2:
		var bars := []
		for i in 4:
			var a := TAU * (i + 0.5 * c) / 4.0
			var b := a + TAU / 4.0
			bars.append(PilotFx.span(Vector3(sin(a) * 1.8, 0.1 + 0.12 * c, cos(a) * 1.8), Vector3(sin(b) * 1.8, 0.1 + 0.12 * c, cos(b) * 1.8), 0.04 * i, 0.16))
		StrandFx.up(cage, StrandFx.line(), [PINK, TEAL][c], bars, life, {"taper": 0.0})
	var tw := cage.create_tween().set_parallel()
	tw.tween_property(cage, "rotation:y", 3.2, life).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(cage, "scale", Vector3(0.28, 1.0, 0.28), life).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var waves := []
	var at := 0.0
	var gap := life * 0.24
	while at < life - 0.12:
		waves.append([Transform3D(Basis.from_scale(Vector3(1.7, 1, 1.7)), Vector3(0, 0.12, 0)), at, 0.2])
		at += gap
		gap = maxf(gap * 0.78, 0.12)
	StrandFx.up(root, StrandFx.hoop(), TEAL, waves, life * 0.3, {"swell": Vector2(1.0, 0.2), "taper": 0.0})
	return true


## The blade was there before its light: a pink cut across the body, a teal
## one after it. Light Delay lands as five from all sides, and the sign breaks.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_own()
	if rec.ground != "light_delay":
		_cut(root, StrokeFx.across(Vector3(0, 0.1, 0.2), 1.6 * sc, 0.6), 0.0, 2.0, 0.4)
		PilotFx.sparks(root, Color(PINK[1]), Vector3.ZERO, Vector3.ZERO, 10, 5.0)
		return
	for i in 5:
		_cut(root, StrokeFx.across(Vector3(0, 0.2, 0.2), (1.9 + 0.12 * i) * sc, [0.6, -0.7, 1.45, -0.1, 0.25][i], i % 2 == 1), 0.045 * i, 2.1, 0.4)
	RayFx.light(root, PINK, [[Vector3(0, -1.0 * sc, 0), Vector3(0, 3.4 * sc, 0), 0.7 * sc, 0.1]], 0.4, {"flow": 9.0, "floor": 1.0, "tip": 0.5})
	_tubes(root, 14, Vector3(0, 1.3, 0) * sc, {"deck": -0.95 * sc})
	_haze(root, 7, 0.5 * sc, 0.8 * sc, 0.55, NEAR, 1.8)


## Lag: what happens where her image stands. `root` is at its feet.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	var pe: String = ev.get("pe", "")
	_own()
	if pe == "image_pop":
		# An attack wasted: they cut a sign, and the tubes come down.
		_tubes(root, 18, Vector3(0, 1.1, 0), {"ring": 0.35})
		_figure(root, Vector3.ZERO, FAR, 2.0, 0.22)
		_sign(root, Vector3(0, 2.3, 0), 0.8, 0, 0.4)
		StrandFx.up(root, StrandFx.hoop(), TEAL, [[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1)), Vector3(0, 0.12, 0)), 0.0, 0.18]], 0.4, {"swell": Vector2(0.3, 1.2), "taper": 0.0})
		return true
	if not pe in ["afterimage", "image_swap"]:
		return false
	var swap := pe == "image_swap"
	if swap:
		_fold(root, FAR, 1.0, 0.45)
		_sign(root, Vector3(0, 1.45, -0.35), 2.6, 1, 0.5)
	_figure(root, Vector3.ZERO, NEAR if swap else FAR, 2.1, 0.5 if swap else 0.4)
	if not AbilityFx.viewer_sees(u):
		# The light must not point at her while she is out of sight.
		return true
	var way: Vector3 = u.global_position - target.global_position
	way.y = 0.0
	if way.length() > 0.4:
		var streaks := []
		for i in (5 if swap else 3):
			var y := 0.4 + (0.3 if swap else 0.5) * i
			streaks.append(PilotFx.span(Vector3(0, y, 0), way + Vector3(0, y, 0), 0.025 * i, 0.14))
		StrandFx.up(root, StrandFx.line(), PINK if swap else TEAL, streaks, 0.4, {"taper": 0.5, "draw_time": 0.12})
	return true


# ---------------------------------------------------------------- moments

## The click was half a second ago, and the pink line has already gone up.
## What is left is late light: her outline stands a moment in teal, thin lines
## follow the pink one into the sky, and the rain she stood in falls once more.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	StrandFx.up(root, StrandFx.line(), TEAL, [PilotFx.span(Vector3(0, 0.1, 0), Vector3(0, 9, 0), 0.0, 0.2), PilotFx.span(Vector3(0.14, 0.1, 0), Vector3(0.14, 8, 0), 0.08, 0.12), PilotFx.span(Vector3(-0.14, 0.1, 0), Vector3(-0.14, 8, 0), 0.14, 0.12)], 0.6, {"taper": 0.0, "draw_time": 0.1})
	_figure(root, Vector3.ZERO, FAR, 2.1 * sc, 0.9, 0.05)
	_rain(root, 30, 1.2 * sc, 2.8 * sc, 0.55, 0.1)
	StrandFx.up(root, StrandFx.hoop(), TEAL, [[Transform3D(Basis.from_scale(Vector3(1.2, 1, 1.2) * sc), Vector3(0, 0.08, 0)), 0.0, 0.18], [Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, 0.08, 0)), 0.15, 0.12]], 0.55, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
	return true


## Her neon has flickered out on the body. Only the street is left: steam off
## the wet deck, and rain ringing on it.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		_haze(root, 8, 0.55 * sc, 0.8 * sc, 1.3, FAR, 0.7)
		_rain(root, 18, 1.1 * sc, 2.4 * sc, 0.5, 0.15)
		var drops := []
		for i in 7:
			var a := i * 2.4
			drops.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.3 * sc), Vector3(cos(a), 0.0, sin(a)) * (0.3 + 0.12 * i) * sc + Vector3(0, 0.07, 0)), 0.4 + 0.07 * i, 0.08])
		StrandFx.up(root, StrandFx.hoop(), TEAL, drops, 0.45, {"swell": Vector2(0.1, 1.0), "taper": 0.0}))
	return true
