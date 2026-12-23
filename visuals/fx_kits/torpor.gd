extends FxKit
## Torpor's effects: pale dust off a pair of great soft wings, silk wound
## around whoever she keeps, and a snowfall that puts people to sleep.
## Everything of hers falls or drifts; nothing bursts.

## Dust and snow: shaded side, lit side.
const SHADE := Color("7FA79C")
const DOWN := Color("F2FBF4")
## Cold mint light: outer glow, body, heart.
const MINT := ["2F8F7E", "BFF5E2", "FFFFFF"]
const SILK := ["8FA79A", "F3EFDF", "FFFFFF"]
const WING := Color("A9A694")
const CREAM := Color("FBF6E6")

## An eye, shut: the lid's curve and its lashes, drawn as one line.
const LID := [Vector2(-0.5, 0.12), Vector2(-0.38, -0.02), Vector2(-0.46, -0.16), Vector2(-0.38, -0.02), Vector2(-0.2, -0.12), Vector2(-0.24, -0.29),
	Vector2(-0.2, -0.12), Vector2(0, -0.16), Vector2(0, -0.35), Vector2(0, -0.16), Vector2(0.2, -0.12), Vector2(0.24, -0.29), Vector2(0.2, -0.12),
	Vector2(0.38, -0.02), Vector2(0.46, -0.16), Vector2(0.38, -0.02), Vector2(0.5, 0.12)]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/torpor.gdshader")
	grounds = ["wing_dust", "wingbeat", "cocoon", "drift", "long_winter"]
	motes = false


# ----------------------------------------------------------------- pieces

static func snow(root: Node3D, puffs: Array, life: float, thick := 0.5, look := {}) -> void:
	PuffFx.burst(root, SHADE, DOWN, puffs, life, thick, {"glow": 0.16, "dense": 0.16}.merged(look, true))


## Scales off her wings: small glints that hang, then sink.
static func scales(root: Node3D, amount: int, opts := {}) -> CPUParticles3D:
	return AbilityFx.particles(root, {"tex": "petal", "col": Color(0.85, 1.12, 1.0, 0.95), "sphere": 0.3, "pos": Vector3(0, 0.9, 0), "amount": amount, "life": 1.0,
		"speed": 0.9, "spread": 180.0, "damping": 1.0, "gravity": Vector3(0, -0.9, 0), "size": 0.1, "spin": true, "once": true}.merged(opts, true))


static func flakes(root: Node3D, amount: int, opts := {}) -> CPUParticles3D:
	return AbilityFx.particles(root, {"tex": "flake", "col": Color(DOWN, 0.95), "sphere": 0.3, "pos": Vector3(0, 0.9, 0), "amount": amount, "life": 0.9,
		"speed": 1.4, "spread": 180.0, "damping": 0.8, "gravity": Vector3(0, -1.2, 0), "size": 0.2, "spin": true, "once": true}.merged(opts, true))


## A pale moth: a furred body and four broad wings.
static func moth() -> ArrayMesh:
	return RiseFx._made("moth", func(st: SurfaceTool) -> void:
		SwarmFx._bug(st, [Vector2(0.0, -0.34), Vector2(0.09, -0.2), Vector2(0.13, 0.0), Vector2(0.15, 0.14), Vector2(0.0, 0.32)], [0.2, 0.6, 0.6, 0.9])
		for s in [-1.0, 1.0]:
			for w: Array in [[Vector3(0.05, 0.06, 0.18), Vector3(0.95, 0.1, 0.42), Vector3(0.82, 0.09, -0.06), Vector3(0.05, 0.05, -0.04)],
					[Vector3(0.05, 0.05, 0.02), Vector3(0.72, 0.07, -0.08), Vector3(0.46, 0.06, -0.5), Vector3(0.04, 0.05, -0.2)]]:
				for k: int in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3.UP)
					st.set_color(Color(0, 0, 1))
					st.add_vertex(w[k] * Vector3(s, 1, 1)))


## Two pairs of wings made of pale light, standing behind `root` and swinging
## shut toward +Z.
static func _clap(root: Node3D, tall: float, life: float) -> void:
	var pieces := []
	for s in [-1.0, 1.0]:
		for i in 2:
			var lean := Basis(Vector3.BACK, -s * (0.62 + 0.72 * i))
			pieces.append([Transform3D(lean * Basis.from_scale(Vector3(1.15, 1.0 - 0.24 * i, 1.0) * tall), Vector3(s * 0.12, 0.75, -0.1)), 0.02 * i, 1.05])
	GrowFx.up(root, GrowFx.petal(), WING, CREAM, pieces, life, {"soft": true, "glow": 0.55, "veins": 0.8, "shut": -0.95, "open_at": 0.02, "open_time": 0.16, "sprout": 0.08,
		"heart": Color(Color(MINT[1]), 0.85), "sway": 0.0, "solid": 0.7})


## The sign over a sleeper.
static func shut_eye(root: Node3D, size: float, life: float, delay := 0.0) -> void:
	StrandFx.up(root, StrandFx.sign_of("shut_eye", LID, false), MINT, [[StrandFx.facing(Vector3.ZERO, size), delay, 0.13 * size]], life, {"taper": 0.0, "draw_time": 0.25})


# ------------------------------------------------------------------ casts

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"wingbeat":
			snow(root, PuffFx.ring(6, 0.5 * sc, 0.55 * sc, 1.3, 0.7), 0.6, 0.4)
		"cocoon":
			StrandFx.up(root, StrandFx.helix(2.5, 0.5), SILK, [[Transform3D(Basis.from_scale(Vector3(0.6, 0.7, 0.6) * sc), Vector3(0, 1.0 * sc, 0)), 0.0, 0.06]], 0.6,
				{"spin": 9.0, "draw_time": 0.3, "taper": 0.3})
			scales(root, 8)
		"drift":
			snow(root, PuffFx.ring(9, 0.45 * sc, 0.7 * sc, 2.4, 0.5), 0.75, 0.5)
			scales(root, 16, {"speed": 2.0})
		"long_winter":
			# She rises out of a ring of lifted snow, moths going up with her.
			snow(root, PuffFx.ring(12, 0.8 * sc, 0.8 * sc, 1.0, 1.9), 1.1, 0.5, {"rise": 0.7})
			SwarmFx.circle(root, moth(), CREAM, Color(MINT[1]), 7, 1.2 * sc, 0.34, 1.35, {"high": 0.7, "climb": 1.5, "laps": 0.55, "glow": 0.8, "wide": Vector2(0.7, 1.5) * sc})
			StrandFx.up(root, StrandFx.helix(1.5, 0.7), MINT, [[Transform3D(Basis.from_scale(Vector3(1.0, 2.3, 1.0) * sc), Vector3.ZERO), 0.0, 0.12]], 1.0,
				{"climb": 0.5, "wisp": 0.5, "draw_time": 0.4})
		_:
			scales(root, 10)


## Wingbeat: the wings clap shut and a bank of dust and frost rolls down the
## cone, thinning at the far edge.
func cone(cone_, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = cone_.length
	var half := deg_to_rad(float(cone_.angle) * 0.5)
	_clap(root, 1.75, 0.55)
	var puffs := []
	for i in 26:
		var odd := RiseFx.odd(i * 3 + 1)
		var a := half * 0.86 * (2.0 * RiseFx.odd(i * 7 + 2) - 1.0)
		var way := Vector3(sin(a), 0, cos(a))
		var start := 0.6 + far * 0.5 * odd
		puffs.append([way * start + Vector3(0, 0.35 + 0.5 * RiseFx.odd(i * 5), 0), way * far * (1.55 - 0.9 * odd) + Vector3(0, 0.4, 0), 0.65 + 0.7 * odd, 0.05 + 0.10 * odd])
	snow(root, puffs, 0.75, 0.5, {"drag": 3.2})
	# The front of the gust, one arc chasing another.
	var arcs := []
	for i in 3:
		arcs.append([Transform3D(Basis.from_scale(Vector3(far, 1, far) * (0.95 - 0.17 * i)), Vector3(0, 0.45 + 0.22 * i, 0)), 0.03 + 0.05 * i, 0.34 - 0.06 * i])
	StrandFx.up(root, StrandFx.arc(half * 1.9), MINT, arcs, 0.5, {"swell": Vector2(0.18, 1.0), "wisp": 0.55, "strength": 0.75})
	for k in 2:
		var bits := {"box": Vector3(0.5, 0.35, 0.2), "sphere": 0.0, "pos": Vector3(0, 1.0, 0.5), "dir": Vector3(0, 0.05, 1), "spread": rad_to_deg(half) * 0.9,
			"speed": far * 1.75, "damping": far * 1.5, "life": 0.95}
		if k == 0:
			flakes(root, 26, bits)
		else:
			scales(root, 34, bits)
	return true


## What reaches an ally: a thread across the gap, then turn on turn of silk.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground == "drift":
		scales(root, 14, {"pos": Vector3(0, 0.5, 0), "speed": 1.6})
		StrandFx.up(root, StrandFx.helix(1.2, 0.8), MINT, [[Transform3D(Basis.from_scale(Vector3(0.75, 1.3, 0.75) * sc), Vector3.ZERO), 0.0, 0.1]], 0.7, {"spin": 7.0, "wisp": 0.4})
		return true
	if rec.get("cue", "") == "healed":
		mend(root, sc)
		return true
	if AbilityFx._ok(src) and src != u:
		var line := StrandFx.cord(src, u, 0.65, SILK, [], 0.2)
		if line != null:
			line.sag = 0.25
	snow(root, PuffFx.ring(7, 0.75 * sc, 0.4 * sc, -0.6, 0.6), 0.7, 0.35)
	scales(root, 14)
	return true


## The cocoon opens: the silk comes apart upward and the light under it soaks in.
static func mend(root: Node3D, sc: float) -> void:
	StrandFx.up(root, StrandFx.helix(2.0, 1.5), SILK, [[Transform3D(Basis.from_scale(Vector3(0.8, 1.9, 0.8) * sc), Vector3(0, 0.1, 0)), 0.0, 0.1]], 0.8,
		{"climb": 1.2, "swell": Vector2(0.9, 1.5), "wisp": 0.5})
	GrowFx.shine(root, Color(MINT[1]), 1.2 * sc, 0.9, 0.5)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(0.7, 1.25, 1.05), "ring": [0.2, 0.6 * sc], "pos": Vector3(0, 0.3, 0), "amount": 18, "life": 0.9, "speed": 1.7,
		"dir": Vector3.UP, "spread": 12.0, "size": 0.12, "once": true})


## Cocoon, for as long as it holds: silk wound around the body in crossing
## turns over a thin pale shell, with one warm seam of light.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "cocoon":
		return
	root.set_meta("cocoon", true)
	var shell := GrowFx.ring(5, 0.70 * sc, Vector3(1.45, 1.95, 1.0) * sc, -0.20, 0.10, 0.06)
	GrowFx.up(root, GrowFx.petal(), WING, CREAM, shell, life, {"soft": true, "glow": 0.35, "veins": 0.9, "bands": 0.5, "shut": 0.9, "open_time": 0.35, "sway": 0.0, "solid": 0.30,
		"heart": Color(Color(MINT[1]), 0.5)})
	var turns := []
	for i in 3:
		var tilt := Basis(Vector3.UP, TAU * i / 3.0) * Basis(Vector3.RIGHT, 0.14)
		turns.append([Transform3D(tilt * Basis.from_scale(Vector3(0.82, 1.75 - 0.15 * i, 0.82) * sc), Vector3(0, 0.12, 0)), 0.06 * i, 0.085 * sc])
	StrandFx.up(root, StrandFx.helix(3.0, 0.55), SILK, turns, life, {"spin": 0.8, "draw_time": 0.45, "taper": 0.2, "strength": 0.8})


## Drift: moth dust sifts down from where she glides.
func dash(u, _rec: Dictionary) -> bool:
	return WakeFx.behind(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var veil := []
		for i in 4:
			var odd := RiseFx.odd(n * 5 + i)
			veil.append([side * (i - 1.5) * 0.55 + Vector3(0, 1.0 + 0.5 * odd, 0), side * (i - 1.5) * 0.7 + Vector3(0, -0.8, 0) + way * 0.8, 0.55 + 0.35 * odd, 0.04 * i])
		snow(root, veil, 0.95, 0.42, {"rise": -0.45})
		scales(root, 12, {"box": Vector3(0.9, 0.2, 0.5), "sphere": 0.0, "pos": Vector3(0, 1.35, 0), "speed": 0.4, "gravity": Vector3(0, -1.5, 0), "life": 1.15})
		if n % 2 == 0:
			flakes(root, 4, {"box": Vector3(0.8, 0.2, 0.4), "sphere": 0.0, "pos": Vector3(0, 1.3, 0), "speed": 0.4, "life": 1.1}), 1.25) != null


## An ability reaching an enemy: dust settling on them.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "long_winter":
		return
	snow(root, PuffFx.ring(6, 0.3 * sc, 0.45 * sc, 0.9, 0.5), 0.6, 0.45)
	scales(root, 14, {"pos": Vector3(0, 0.3, 0)})


# ------------------------------------------------------------ kit moments

## What her kit file reports as it happens (abilities/kits/torpor_kit.gd).
## Long Winter's own snowfall is drawn by its zone, so r_land adds nothing.
func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	if what == "glide":
		if AbilityFx._ok(u) and AbilityFx.viewer_sees(u):
			dash(u, rec)
		return
	if target == null:
		return
	var sc := AbilityFx._scale(target)
	match what:
		"passive":
			struck(ev, u, target, root, rec)
		"wake":
			woken(root, sc)
		"dust":
			hit(root, rec, sc, target, u)
		"w_mend":
			mend(root, sc)
		"w_break":
			unwind(root, sc, target)


## The cocoon beaten open: what was wound around them goes, in torn threads.
static func unwind(root: Node3D, sc: float, u) -> void:
	for n in u.get_children():
		if n.has_meta("cocoon"):
			n.queue_free()
	StrandFx.up(root, StrandFx.helix(1.2, 1.7), SILK, [[Transform3D(Basis.from_scale(Vector3(0.9, 1.4, 0.9) * sc), Vector3(0, 0.2, 0)), 0.0, 0.1]], 0.5,
		{"climb": -0.6, "swell": Vector2(1.0, 2.0), "wisp": 0.8})
	scales(root, 18, {"speed": 2.6, "damping": 2.0})


# ------------------------------------------------------------ Long Winter

## The first flakes, and a pale ring closing, while it gets ready to fall.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	gather(tel, area.radius, area.delay)


func gather(at: Node3D, r: float, secs: float) -> void:
	if secs <= 0.0:
		return
	flakes(at, 26, {"ring": [0.2, r * 0.92], "sphere": 0.0, "pos": Vector3(0, 3.4, 0), "dir": Vector3.DOWN, "spread": 12.0, "speed": 3.0, "damping": 0.0, "life": secs + 0.2})
	StrandFx.up(at, StrandFx.hoop(), MINT, [[Transform3D(Basis.from_scale(Vector3(r * 0.95, 1, r * 0.95)), Vector3(0, 0.2, 0)), 0.0, 0.22]], secs + 0.25,
		{"taper": 0.0, "wisp": 0.6, "strength": 0.7, "draw_time": secs})
	SwarmFx.circle(at, moth(), CREAM, Color(MINT[1]), 5, r * 0.6, 0.5, secs + 0.3, {"high": 1.9, "deep": 0.6, "laps": 0.4, "glow": 0.8})


## A column of falling snow that lies on the deck, a slow wall of cold air
## around it and pale moths turning in it, until it thins to nothing.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	if field.ability == null or rec.ground != "long_winter":
		return
	var r: float = field.ability.radius
	var wait: float = field.ability.delay
	gather(zone, r, wait)
	var storm := Node3D.new()
	zone.add_child(storm)
	if wait <= 0.0:
		fall(storm, r, field.ability.duration)
	else:
		storm.get_tree().create_timer(wait, false).timeout.connect(func() -> void:
			if is_instance_valid(storm) and storm.is_inside_tree():
				fall(storm, r, field.ability.duration))


func fall(root: Node3D, r: float, life: float) -> void:
	snow(root, PuffFx.disc(16, r * 0.85, 1.5, 0.8) + PuffFx.ring(14, r * 0.55, 1.0, 2.2, 0.4), 1.2, 0.5)
	VeilFx.raise(root, ["6F978E", "CFEFE4", "FFFFFF"], r * 0.97, 2.1, life + 0.3, {"spin": 0.55, "climb": -0.55, "cover": 0.30, "thick": 0.42, "flare": -0.06, "glow": 0.1, "grain": Vector2(2.4, 1.5)})
	var bed := []
	for i in int(life * 9.0):
		var odd := RiseFx.odd(i * 5 + 1)
		var a := i * 2.39996
		bed.append([Vector3(sin(a), 0, cos(a)) * r * 0.86 * sqrt(RiseFx.odd(i * 3 + 2)) + Vector3(0, 0.12, 0), Vector3(cos(a), 0, -sin(a)) * 0.6, 1.0 + 0.6 * odd, maxf(life - 1.5, 0.1) * i / (life * 9.0)])
	snow(root, bed, 1.6, 0.34, {"rise": 0.08, "drag": 0.8})
	for k in 2:
		var fall := {"ring": [0.0, r * 0.93], "sphere": 0.0, "pos": Vector3(0, 4.6, 0), "dir": Vector3(0.12, -1, 0.05), "spread": 9.0, "speed": 3.6 - 1.2 * k, "damping": 0.0,
			"gravity": Vector3.ZERO, "life": 1.25 + 0.6 * k, "once": false, "size": 0.26 - 0.11 * k}
		var p: CPUParticles3D = flakes(root, 70, fall) if k == 0 else scales(root, 60, fall)
		p.preprocess = 0.0
		root.get_tree().create_timer(maxf(life - 0.7, 0.1), false).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.emitting = false)
	SwarmFx.circle(root, moth(), CREAM, Color(MINT[1]), 9, r * 0.62, 0.55, life, {"high": 2.0, "deep": 1.0, "laps": 0.22, "glow": 0.8})


## The same storm if it arrives as a landing instead of a field.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	snow(root, PuffFx.disc(16, area.radius * 0.8, 1.4, 1.0), 1.1, 0.5)
	flakes(root, 40, {"ring": [0.0, area.radius * 0.9], "sphere": 0.0, "pos": Vector3(0, 3.0, 0), "dir": Vector3.DOWN, "spread": 10.0, "speed": 3.0})


# -------------------------------------------------------------- Wing Dust

## Wing Dust going off: her dust closes in a slow ring around them and the
## shut eye comes up over their head.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	snow(root, PuffFx.ring(10, 1.15 * sc, 0.6 * sc, -1.0, 0.5), 1.0, 0.45)
	scales(root, 26, {"ring": [0.6 * sc, 0.9 * sc], "sphere": 0.0, "pos": Vector3(0, 1.5 * sc, 0), "speed": 0.4, "life": 1.3})
	var over := Node3D.new()
	over.position.y = 2.75 * sc
	root.add_child(over)
	shut_eye(over, 1.1 * sc, 1.2, 0.05)
	return true


## The blow that wakes a sleeper: the dust jumps off them all at once.
static func woken(root: Node3D, sc: float) -> void:
	RiseFx.up(root, RiseFx.crystal(), Color("5C9A8C"), Color("E6FFF6"), RiseFx.ring(6, 0.5 * sc, Vector3(0.18, 0.6, 0.18) * sc, 0.8), 0.45, 0.4)
	snow(root, PuffFx.ring(8, 0.4 * sc, 0.5 * sc, 2.8, 1.0), 0.6, 0.5)
	scales(root, 26, {"speed": 3.4, "damping": 3.0})
	flakes(root, 10, {"speed": 3.0, "damping": 2.0})


# ----------------------------------------------------------- basic attack

## Basic attack: one of her own small moths, flying hard and shedding dust.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	var fly := MeshInstance3D.new()
	fly.mesh = moth()
	fly.scale = Vector3.ONE * 0.52
	fly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fly.material_override = _moth_mat()
	node.add_child(fly)
	HandShots.threads(node, MINT, 3, 0.09, 1.0, 0.12, {"wisp": 0.45})
	scales(node, 14, {"sphere": 0.1, "pos": Vector3.ZERO, "life": 0.5, "speed": 0.3, "world": true, "once": false, "gravity": Vector3(0, -1.2, 0)})


## One small moth sitting in the air by a dusted enemy, for as long as the dust lasts.
static func settled_moth() -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = moth()
	m.scale = Vector3.ONE * 0.42
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = _moth_mat()
	return m


static func _moth_mat() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://visuals/fx_kits/torpor_moth.gdshader")
	return mat


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	snow(f, HandShots.puffs(5, 0.26, 0.9, 1.4), 0.4, 0.45)
	scales(f, 8, {"sphere": 0.06, "pos": Vector3.ZERO, "life": 0.5})


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	snow(root, HandShots.puffs(7, 0.34, 1.5, 0.6), 0.5, 0.5)
	scales(root, 14, {"sphere": 0.12, "pos": Vector3.ZERO, "speed": 1.6, "life": 0.7})
