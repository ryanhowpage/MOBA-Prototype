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
	return _bits(root, opts, {"tex": "petal", "col": Color(0.85, 1.12, 1.0, 0.95), "sphere": 0.3, "pos": Vector3(0, 0.9, 0), "amount": amount, "life": 1.0,
		"speed": 0.9, "spread": 180.0, "damping": 1.0, "gravity": Vector3(0, -0.9, 0), "size": 0.1, "spin": true, "once": true})


## A ring or a box to start from takes the place of the usual ball.
static func _bits(root: Node3D, opts: Dictionary, base: Dictionary) -> CPUParticles3D:
	if opts.has("ring") or opts.has("box"):
		base.erase("sphere")
	return AbilityFx.particles(root, base.merged(opts, true))


static func flakes(root: Node3D, amount: int, opts := {}) -> CPUParticles3D:
	return _bits(root, opts, {"tex": "flake", "col": Color(DOWN, 0.95), "sphere": 0.3, "pos": Vector3(0, 0.9, 0), "amount": amount, "life": 0.9,
		"speed": 1.4, "spread": 180.0, "damping": 0.8, "gravity": Vector3(0, -1.2, 0), "size": 0.2, "spin": true, "once": true})


## A pale moth: a furred body and four broad round wings, an eye on each.
static func moth() -> ArrayMesh:
	return RiseFx._made("moth", func(st: SurfaceTool) -> void:
		st.set_uv(Vector2.ZERO) # A mesh keeps UVs only if its first point has one.
		SwarmFx._bug(st, [Vector2(0.0, -0.34), Vector2(0.09, -0.2), Vector2(0.13, 0.0), Vector2(0.15, 0.14), Vector2(0.0, 0.32)], [0.2, 0.6, 0.6, 0.9])
		for s in [-1.0, 1.0]:
			# Each wing: a fan from the shoulder, [length, width, angle, height].
			for w: Array in [[0.98, 0.36, 0.42, 0.10], [0.70, 0.30, -0.62, 0.05]]:
				var rim: Array[Vector2] = []
				for k in 11:
					var a := PI * k / 10.0
					rim.append(Vector2(0.52 - 0.48 * cos(a), 0.5 + 0.5 * sin(a) * (0.55 + 0.45 * smoothstep(0.0, 0.7, 0.52 - 0.48 * cos(a)))))
				for k in 10:
					for low in [1.0, -1.0]:
						for uv: Vector2 in [Vector2(0.0, 0.5), rim[k], rim[k + 1]]:
							var at := Vector2(uv.x * w[0], (uv.y - 0.5) * low * 2.0 * w[1]).rotated(w[2])
							st.set_normal(Vector3.UP)
							st.set_color(Color(0, 0, 1))
							st.set_uv(Vector2(uv.x, 0.5 + (uv.y - 0.5) * low))
							st.add_vertex(Vector3((0.05 + at.x) * s, w[3], at.y + 0.06)))


## `count` of them turning around `root`.
static func moths(root: Node3D, count: int, r: float, size: float, life: float, look: Dictionary) -> void:
	var swarm := SwarmFx.circle(root, moth(), CREAM, Color(MINT[1]), count, r, size, life, look)
	swarm.mat.shader = preload("res://visuals/fx_kits/torpor_swarm.gdshader")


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
			moths(root, 7, 1.2 * sc, 0.30, 1.35, {"high": 0.7, "climb": 1.5, "laps": 0.5, "glow": 1.0, "wide": Vector2(0.7, 1.5) * sc})
			StrandFx.up(root, StrandFx.helix(1.5, 0.7), MINT, [[Transform3D(Basis.from_scale(Vector3(1.0, 2.3, 1.0) * sc), Vector3.ZERO), 0.0, 0.12]], 1.0,
				{"climb": 0.5, "wisp": 0.5, "draw_time": 0.4})
		_:
			snow(root, PuffFx.ring(5, 0.35 * sc, 0.4 * sc, 0.8, 0.9), 0.5, 0.35)
			scales(root, 10)


## Wingbeat: the wings clap shut and a bank of dust and frost rolls down the
## cone, thinning at the far edge.
func cone(cone_, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = cone_.length
	var half := deg_to_rad(float(cone_.angle) * 0.5)
	_clap(root, 1.75, 0.55)
	var puffs := []
	for i in 32:
		var odd := RiseFx.odd(i * 3 + 1)
		var a := half * 0.86 * (2.0 * RiseFx.odd(i * 7 + 2) - 1.0)
		var way := Vector3(sin(a), 0, cos(a))
		var start := 0.6 + far * 0.62 * odd
		puffs.append([way * start + Vector3(0, 0.35 + 0.5 * RiseFx.odd(i * 5), 0), way * far * (1.55 - 0.9 * odd) + Vector3(0, 0.4, 0), 0.65 + 0.7 * odd, 0.05 + 0.10 * odd])
	snow(root, puffs, 0.75, 0.5, {"drag": 3.2})
	# The front of the gust, one arc chasing another.
	var arcs := []
	for i in 3:
		arcs.append([Transform3D(Basis.from_scale(Vector3(far, 1, far) * (0.95 - 0.17 * i)), Vector3(0, 0.45 + 0.22 * i, 0)), 0.03 + 0.05 * i, 0.34 - 0.06 * i])
	StrandFx.up(root, StrandFx.arc(half * 1.9), MINT, arcs, 0.5, {"swell": Vector2(0.18, 1.0), "wisp": 0.55, "strength": 0.75})
	for k in 2:
		var bits := {"box": Vector3(0.5, 0.35, 0.2), "pos": Vector3(0, 1.0, 0.5), "dir": Vector3(0, 0.05, 1), "spread": rad_to_deg(half) * 0.9,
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
	AbilityFx.aura(u, rec, float(rec.get("dur", 3.0)))
	return true


## The cocoon opens: the silk comes apart upward and the light under it soaks in.
static func mend(root: Node3D, sc: float) -> void:
	StrandFx.up(root, StrandFx.helix(2.0, 1.5), SILK, [[Transform3D(Basis.from_scale(Vector3(0.8, 1.9, 0.8) * sc), Vector3(0, 0.1, 0)), 0.0, 0.1]], 0.8,
		{"climb": 1.2, "swell": Vector2(0.9, 1.15), "wisp": 0.5})
	GrowFx.shine(root, Color(MINT[1]), 1.2 * sc, 0.9, 0.5)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(0.7, 1.25, 1.05), "ring": [0.2, 0.6 * sc], "pos": Vector3(0, 0.3, 0), "amount": 18, "life": 0.9, "speed": 1.7,
		"dir": Vector3.UP, "spread": 12.0, "size": 0.12, "once": true})


## Cocoon, for as long as it holds: silk wound around the body in crossing
## turns over a thin pale shell, with one warm seam of light.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "cocoon":
		return
	root.set_meta("cocoon", true)
	# The husk: six long leaves of silk closing over them, open enough to see who it is.
	var shell := GrowFx.ring(6, 0.62 * sc, Vector3(1.25, 2.0, 1.0) * sc, -0.12, 0.08, 0.05)
	GrowFx.up(root, GrowFx.petal(), WING, CREAM, shell, life, {"soft": true, "glow": 0.5, "veins": 1.0, "bands": 0.6, "shut": 0.75, "open_time": 0.35, "sway": 0.0, "solid": 0.34,
		"heart": Color(Color(MINT[1]), 0.6)})
	var turns := []
	for i in 4:
		var tilt := Basis(Vector3.UP, TAU * i / 4.0) * Basis(Vector3.RIGHT, 0.16)
		turns.append([Transform3D(tilt * Basis.from_scale(Vector3(0.80, 1.95 - 0.12 * i, 0.80) * sc), Vector3(0, 0.1, 0)), 0.06 * i, 0.13 * sc])
	StrandFx.up(root, StrandFx.helix(2.5, 0.55), SILK, turns, life, {"spin": 0.7, "draw_time": 0.45, "taper": 0.15, "strength": 1.1})


## Drift: moth dust sifts down from where she glides.
func dash(u, _rec: Dictionary) -> bool:
	return WakeFx.behind(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var veil := []
		for i in 5:
			var odd := RiseFx.odd(n * 7 + i * 3)
			var across := (RiseFx.odd(n * 5 + i * 11) - 0.5) * 2.4
			veil.append([side * across + way * (odd - 0.5) * 0.9 + Vector3(0, 0.5 + 1.1 * RiseFx.odd(n + i * 5), 0), side * across * 0.5 + Vector3(0, -0.7, 0) + way * 1.1, 0.5 + 0.75 * odd, 0.09 * RiseFx.odd(i + n * 3)])
		snow(root, veil, 0.95, 0.36, {"rise": -0.4})
		scales(root, 14, {"box": Vector3(0.9, 0.3, 0.6), "pos": Vector3(0, 1.35, 0), "speed": 0.5, "gravity": Vector3(0, -1.5, 0), "life": 1.15, "size": 0.14})
		if n % 2 == 0:
			flakes(root, 4, {"box": Vector3(0.8, 0.2, 0.4), "pos": Vector3(0, 1.3, 0), "speed": 0.4, "life": 1.1}), 1.25) != null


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
	flakes(at, 26, {"ring": [0.2, r * 0.92], "pos": Vector3(0, 3.4, 0), "dir": Vector3.DOWN, "spread": 12.0, "speed": 3.0, "damping": 0.0, "life": secs + 0.2})
	StrandFx.up(at, StrandFx.hoop(), MINT, [[Transform3D(Basis.from_scale(Vector3(r * 0.95, 1, r * 0.95)), Vector3(0, 0.2, 0)), 0.0, 0.22]], secs + 0.25,
		{"taper": 0.0, "wisp": 0.6, "strength": 0.7, "draw_time": secs})
	moths(at, 5, r * 0.6, 0.3, secs + 0.3, {"high": 1.9, "deep": 0.6, "laps": 0.3, "glow": 1.0})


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
	VeilFx.raise(root, ["6F978E", "CFEFE4", "FFFFFF"], r * 0.97, 2.3, life + 0.3, {"spin": 0.45, "climb": -0.6, "cover": 0.42, "thick": 0.5, "flare": -0.05, "glow": 0.12, "grain": Vector2(2.4, 1.5)})
	# Drifts lying on the deck, and cold haze hanging above them.
	var bed := []
	var many := int(life * 16.0)
	for i in many:
		var odd := RiseFx.odd(i * 5 + 1)
		var a := i * 2.39996
		var high := 0.12 if i % 3 > 0 else 1.0 + 0.7 * odd
		bed.append([Vector3(sin(a), 0, cos(a)) * r * 0.86 * sqrt(RiseFx.odd(i * 3 + 2)) + Vector3(0, high, 0), Vector3(cos(a), 0, -sin(a)) * 0.8, 0.9 + 0.9 * odd, maxf(life - 1.5, 0.1) * i / many])
	snow(root, bed, 1.7, 0.32, {"rise": 0.06, "drag": 0.8})
	for k in 3:
		var down := {"ring": [0.0, r * 0.93], "pos": Vector3(0, 4.4, 0), "dir": Vector3(0.14, -1, 0.05), "spread": 8.0, "speed": [3.9, 3.1, 2.4][k], "damping": 0.0,
			"gravity": Vector3.ZERO, "life": [1.25, 1.6, 2.0][k], "once": false, "size": [0.34, 0.20, 0.13][k]}
		var p: CPUParticles3D = scales(root, 60, down) if k == 2 else flakes(root, [46, 90][k], down)
		root.get_tree().create_timer(maxf(life - 0.9, 0.1), false).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.emitting = false)
	moths(root, 12, r * 0.62, 0.3, life, {"high": 2.0, "deep": 1.0, "laps": 0.16, "glow": 1.0})


## The same storm if it arrives as a landing instead of a field.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	snow(root, PuffFx.disc(16, area.radius * 0.8, 1.4, 1.0), 1.1, 0.5)
	flakes(root, 40, {"ring": [0.0, area.radius * 0.9], "pos": Vector3(0, 3.0, 0), "dir": Vector3.DOWN, "spread": 10.0, "speed": 3.0})


# -------------------------------------------------------------- Wing Dust

## Wing Dust going off: her dust closes in a slow ring around them and the
## shut eye comes up over their head.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	snow(root, PuffFx.ring(10, 1.15 * sc, 0.6 * sc, -1.0, 0.5), 1.0, 0.45)
	scales(root, 26, {"ring": [0.6 * sc, 0.9 * sc], "pos": Vector3(0, 1.5 * sc, 0), "speed": 0.4, "life": 1.3})
	var over := Node3D.new()
	over.position.y = 3.7 * sc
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


## What sits in the air by a dusted enemy (TorporKit.DustMarks). A skin has its own.
func settled(_rec: Dictionary) -> Node3D:
	return settled_moth()


## One small moth sitting in the air by a dusted enemy, for as long as the dust lasts.
static func settled_moth() -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = moth()
	m.scale = Vector3.ONE * 0.5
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
