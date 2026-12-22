extends FxKit
## Lumen's effects: clean surgical light. Nanites that swarm to a wound,
## crosses that rise off the mended, a halo that comes down over the body, and
## a power sign in the air when everyone restarts.

const MINT := ["129C7C", "7FFFDA", "FFFFFF"]
const LILAC := ["7A3BD0", "D7A6FF", "FFFFFF"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/lumen.gdshader")
	grounds = ["triage", "triage_glint", "nanite_mend", "halo_field", "mass_reboot"]
	shapes = ["prism_star"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"triage_glint":
			_flare(root, Vector3(0, 1.0, 0) * sc, 1.5 * sc, 0.35)
		"nanite_mend":
			_swarm(root, 0.9 * sc, 1.7 * sc, 0.7, 26)
			_hoops(root, sc, 2, 0.6)
			_wrap(root, sc, 2, 0.65)
		"halo_field":
			_halo(root, sc, 1.0)
		"mass_reboot":
			# Down for a blink, then everything comes back up.
			_power(root, Vector3(0, 2.7, -0.3) * sc, 1.5 * sc, 1.2)
			RayFx.light(root, MINT, [RayFx.column(Vector3(0, 0, -0.5) * sc, 1.15 * sc, 9.0)], 0.8, {"floor": 1.4 * sc}).power = 0.75
			_swarm(root, 1.5 * sc, 2.4 * sc, 1.0, 36)
		_:
			var reach: float = rec.get("reach", 6.0)
			WaveFx.roll(root, MINT, [[reach, 0.42, 0.0]], 0.75, {"depth": 0.0, "swell": Vector2(0.12, 1.0), "veil": 0.45, "edge": 0.1, "strength": 0.6})
			_swarm(root, 0.8 * sc, 1.3 * sc, 0.6, 16)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "mass_reboot":
		return
	var a = AbilityFx._ability_of(u, "R")
	var r := float(ev.get("ally_radius", a.ally_radius if a != null else 12.0))
	WaveFx.roll(root, MINT, [[r, 0.8, 0.15], [r, 0.55, 0.32]], 0.9, {"depth": 0.15, "swell": Vector2(0.12, 1.0), "veil": 0.6})


## Nanites: bright specks spinning up around a body.
func _swarm(root: Node3D, r: float, high: float, life: float, count: int) -> void:
	for tone in [MINT, LILAC]:
		var p := AbilityFx.particles(root, {"tex": "dot", "col": Color(tone[1]) * 1.5, "size": 0.09, "amount": count if tone == MINT else count / 3,
			"life": life, "ring": [r * 0.5, r], "pos": Vector3(0, 0.1, 0), "dir": Vector3.UP, "spread": 8.0, "speed": high / life, "once": true})
		p.explosiveness = 0.35
		p.tangential_accel_min = 5.0
		p.tangential_accel_max = 9.0


## Crosses of light that rise off someone mended.
func _crosses(root: Node3D, sc: float, count: int, size: float, life: float) -> void:
	var signs := []
	for i in count:
		var a := TAU * (i + 0.3) / count
		var near := maxf(sin(a), 0.0)
		signs.append([StrandFx.facing(Vector3(cos(a) * 0.85, 0.7 + 0.7 * RiseFx.odd(i * 3 + 2) - 0.3 * near, sin(a) * 0.6) * sc, size * sc * (0.75 + 0.5 * RiseFx.odd(i * 5))), 0.08 * i, 0.15 * sc])
	StrandFx.up(root, _cross(), MINT, signs, life, {"climb": 1.0 * sc, "taper": 0.0, "swell": Vector2(0.4, 1.0)})


## Scan lines that sweep up the body.
func _hoops(root: Node3D, sc: float, count: int, life: float) -> void:
	var hoops := []
	for i in count:
		hoops.append([Transform3D(Basis.from_scale(Vector3(0.85, 1, 0.85) * sc), Vector3(0, 0.1, 0)), 0.12 * i, 0.16 * sc])
	StrandFx.up(root, StrandFx.hoop(), MINT, hoops, life, {"climb": 1.9 * sc / life, "taper": 0.0})


## Nanite threads winding up around the body.
func _wrap(root: Node3D, sc: float, count: int, life: float) -> void:
	var wrap := []
	for i in count:
		wrap.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(0.85, 1.7, 0.85) * sc), Vector3(0, 0.1, 0)), 0.0, 0.18 * sc])
	StrandFx.up(root, StrandFx.helix(0.8, 0.5), MINT, wrap, life, {"spin": 5.0, "draw_time": 0.25, "beads": 6.0, "bead_speed": 1.5, "bead_power": 1.0})


## The halo comes down from over the head and stops around the body.
func _halo(root: Node3D, sc: float, life: float) -> void:
	var ring := Node3D.new()
	root.add_child(ring)
	ring.position.y = 2.7 * sc
	StrandFx.up(ring, StrandFx.hoop(), MINT, [[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3.ZERO), 0.0, 0.42 * sc]], life, {"taper": 0.0, "beads": 3.0, "bead_speed": 0.8, "swell": Vector2(0.75, 1.0)})
	StrandFx.up(ring, StrandFx.hoop(), LILAC, [[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3.ZERO), 0.06, 0.12 * sc]], life, {"taper": 0.0, "swell": Vector2(0.75, 1.0)})
	ring.create_tween().tween_property(ring, "position:y", 0.95 * sc, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# What it wraps around them on the way down.
	var veil := []
	for i in 10:
		var a := TAU * i / 10.0
		veil.append([Vector3(cos(a) * 1.05, 2.3 - 0.5 * maxf(sin(a), 0.0), sin(a) * 1.05) * sc, Vector3(0, -2.1 + 0.5 * maxf(sin(a), 0.0), 0) * sc, 0.2 * sc, 0.1])
	RayFx.light(root, MINT, veil, life * 0.7, {"tip": 0.6}).power = 0.5


## The power sign, standing in the air: a broken ring with a bar through the gap.
func _power(root: Node3D, at: Vector3, size: float, life: float) -> void:
	StrandFx.up(root, _switch(), MINT, [[StrandFx.facing(at, size), 0.0, 0.26 * size]], life, {"taper": 0.0, "draw_time": 0.25, "swell": Vector2(1.0, 1.1)})
	StrandFx.up(root, StrandFx.line(), LILAC, [[StrandFx.facing(at + Vector3(0, 0.12 * size, -0.08 * size), size * 0.62), 0.14, 0.24 * size]], life - 0.14, {"taper": 0.2})


## A star of light: long and short rays from one point.
func _flare(root: Node3D, at: Vector3, size: float, life: float) -> void:
	var rays := []
	for i in 8:
		var a := PI / 4.0 * i
		# Laid in the plane that faces the camera.
		var way := Basis(Vector3.RIGHT, -0.6) * Vector3(cos(a), sin(a), 0)
		rays.append([at, way * size * (1.0 if i % 2 == 0 else 0.5), size * 0.22, 0.0])
	RayFx.light(root, MINT, rays, life, {"tip": 0.9, "taper": 0.8})
	AbilityFx.flash(root, at, Color(LILAC[1]), size * 0.9, life * 0.7)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match rec.ground:
		"halo_field":
			_halo(root, sc, 1.3)
			_crosses(root, sc, 2, 0.4, 0.8)
		"mass_reboot":
			_power(root, Vector3(0, 2.6, -0.1) * sc, 1.0 * sc, 1.2)
			_hoops(root, sc, 4, 0.7)
			_crosses(root, sc, 5, 0.5, 1.1)
			RayFx.light(root, MINT, [[Vector3(0, 0, -0.2), Vector3(0, 4.5 * sc, 0), 1.2 * sc]], 0.7, {"floor": 0.9 * sc}).power = 0.8
		"nanite_mend":
			_swarm(root, 0.95 * sc, 1.9 * sc, 0.8, 34)
			_crosses(root, sc, 4, 0.55, 1.0)
			_wrap(root, sc, 3, 0.9)
		_:
			_swarm(root, 0.6 * sc, 1.3 * sc, 0.6, 10)
			_crosses(root, sc, 1, 0.38, 0.7)
	if rec.ground in ["halo_field", "nanite_mend"] and AbilityFx._ok(src) and src != u:
		var stream := StrandFx.cord(src, u, 0.6, MINT, [], 0.3)
		if stream != null:
			for l in stream.lines:
				l.mat.set_shader_parameter("beads", 9.0)
				l.mat.set_shader_parameter("bead_speed", 4.0)
				l.mat.set_shader_parameter("bead_power", 1.3)
				l.mat.set_shader_parameter("wisp", 0.6)
	return true


## Glint: a star of light with a comet's tail.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	node.add_child(AbilityFx.sprite(Color(1.5, 1.6, 1.6), w * 0.9, "dot", Vector3.ZERO))
	var spin := AbilityFx.Spin.new()
	spin.axis = Vector3.BACK
	spin.rate = 3.0
	node.add_child(spin)
	for tone in 2:
		var rays := []
		for i in 4:
			var a := PI / 2.0 * i + PI / 4.0 * tone
			rays.append([Vector3.ZERO, Vector3(cos(a), sin(a), 0) * w * (1.5 if tone == 0 else 0.85), w * 0.42, 0.0])
		RayFx.light(spin, MINT if tone == 0 else LILAC, rays, 60.0, {"tip": 0.9, "taper": 0.8})
	RayFx.light(node, MINT, [[Vector3.ZERO, Vector3(0, 0, -w * 4.2), w * 0.8, 0.0], [Vector3(0, w * 0.2, 0), Vector3(0, 0, -w * 3.0), w * 0.3, 0.0]], 60.0, {"tip": 0.9, "taper": 0.7, "flow": 5.0})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "triage_glint":
		_flare(root, Vector3.ZERO, 1.9 * sc, 0.45)
		StrandFx.up(root, StrandFx.hoop(), LILAC, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, -0.5 * sc, 0)), 0.0, 0.2 * sc]], 0.5, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


# ------------------------------------------------------------------ signs

static var _signs := {}


## The outline of a medical cross, one unit wide.
static func _cross() -> ArrayMesh:
	const A := 0.17
	const B := 0.5
	return StrandFx.sign_of("lumen_cross", [Vector2(-A, -B), Vector2(A, -B), Vector2(A, -A), Vector2(B, -A), Vector2(B, A), Vector2(A, A),
		Vector2(A, B), Vector2(-A, B), Vector2(-A, A), Vector2(-B, A), Vector2(-B, -A), Vector2(-A, -A)])


## The ring of a power sign, open at the top.
static func _switch() -> ArrayMesh:
	if not _signs.has("switch"):
		var pts := []
		for i in 33:
			var a := PI / 2.0 + 0.6 + (TAU - 1.2) * i / 32.0
			pts.append(Vector3(cos(a), sin(a), 0) * 0.5)
		_signs["switch"] = StrandFx.strip(pts)
	return _signs["switch"]


## Basic attack: a needle of light from the eye, a twinkle at its point.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	RayFx.light(node, MINT, [[Vector3(0, 0, 0.3), Vector3(0, 0, -1.6), 0.26, 0.0]], HandShots.FLIGHT, {"foot": 0.02, "tip": 0.6, "taper": 0.5, "flow": 14.0, "boil": 0.2})
	RayFx.light(node, LILAC, [[Vector3(0, 0, 0.1), Vector3(0.0, 0, -1.0), 0.42, 0.0]], HandShots.FLIGHT, {"foot": 0.1, "tip": 0.8, "taper": 0.8, "boil": 0.4})
	var rays := []
	for i in 4:
		var a := PI / 2.0 * i
		rays.append([Vector3(0, 0, 0.3), Vector3(cos(a), sin(a), 0) * 0.3, 0.1, 0.0])
	RayFx.light(HandShots.spinner(node, 5.0), MINT, rays, HandShots.FLIGHT, {"tip": 0.9, "taper": 0.8, "boil": 0.1})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, MINT, 0.3, 0.22, 0.06)
	HandShots.hoop(f, LILAC, 0.2, 0.22, 0.22, 0.09, 0.03)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_flare(root, Vector3.ZERO, 0.75, 0.28)
	HandShots.hoop(root, LILAC, 0.36, 0.28, 0.0, 0.1)
