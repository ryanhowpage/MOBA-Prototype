extends "res://visuals/fx_kits/redshift.gd"
## Faster Than Light: everything she does is seen twice. Violet is the light
## already on its way, amber is the light she left behind, a half step late.
## Form 1 has pale copies close together, form 2 three colors that don't line
## up, form 3 two whole lights.

const Burning := preload("res://visuals/fx_kits/skins/burning.gd")
## The light ahead of her and the light behind, for each form.
const AHEAD := [["7A68B8", "D8CCFF", "FFFFFF"], ["6E22CC", "B070FF", "F6ECFF"], ["6A18D8", "A850FF", "F6ECFF"]]
const BEHIND := [["A87C3C", "FFE0A4", "FFFFFF"], ["B45A08", "FFB840", "FFF4DC"], ["C06206", "FFA822", "FFF4DC"]]
const WHITE := ["9890B0", "F4F0FF", "FFFFFF"]
const HAZE := [Color("2A2238"), Color("8C80A4")]
## How far apart the two pictures are, and how late the amber one is.
const APART := [0.07, 0.12, 0.17]
const LATE := [0.05, 0.08, 0.11]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/redshift_faster_than_light.gdshader")


# ---------------------------------------------------------------- pieces

## StrandFx pieces drawn in both lights: violet a step to one side, amber to
## the other and late. Form 2 has the white one still between them.
func _twice(root: Node3D, f: int, mesh: Mesh, pieces: Array, life: float, look := {}, way := Vector3.RIGHT) -> void:
	for k in 2:
		var off := way * float(APART[f]) * (1.0 if k == 0 else -1.0)
		var moved := pieces.map(func(p: Array) -> Array: return [Transform3D(p[0].basis, p[0].origin + off), float(p[1]) + (0.0 if k == 0 else float(LATE[f])), p[2]])
		StrandFx.up(root, mesh, AHEAD[f] if k == 0 else BEHIND[f], moved, life, look)
	if f == 1:
		StrandFx.up(root, mesh, WHITE, pieces.map(func(p: Array) -> Array: return [p[0], float(p[1]) + 0.03, float(p[2]) * 0.6]), life * 0.8, look)


## The same for rays.
func _rays_twice(root: Node3D, f: int, rays: Array, life: float, look := {}, way := Vector3.RIGHT) -> void:
	for k in 2:
		var off := way * float(APART[f]) * (1.0 if k == 0 else -1.0)
		RayFx.light(root, AHEAD[f] if k == 0 else BEHIND[f], rays.map(func(r: Array) -> Array: return [r[0] + off, r[1], r[2], float(r[3]) + (0.0 if k == 0 else float(LATE[f]))]), life, look)


func _rings(root: Node3D, f: int, rows: Array, life: float, swell := Vector2(0.2, 1.0), look := {}) -> void:
	_twice(root, f, StrandFx.hoop(), rows.map(func(r: Array) -> Array: return [Transform3D(Basis.from_scale(Vector3(r[1], 1, r[1])), Vector3(0, r[0], 0)), r[2], r[3]]), life, {"swell": swell, "taper": 0.0}.merged(look, true))


## Her own outline, running, drawn in one light. `lean` tips it the way she goes.
func _runner(root: Node3D, cols: Array, at: Vector3, tall: float, life: float, delay := 0.0, flip := false) -> void:
	var turn := root.global_basis.orthonormalized().inverse() if root.is_inside_tree() else Basis.IDENTITY
	var side := -1.0 if flip else 1.0
	var here := Transform3D(turn * Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3(tall * side, tall, 1)), at)
	var look := {"taper": 0.0, "swell": Vector2.ONE, "wriggle": 0.012, "wriggle_size": 9.0}
	StrandFx.up(root, StrandFx.sign_of("ftl_body", [Vector2(0.16, 0.74), Vector2(0.05, 0.73), Vector2(-0.10, 0.46), Vector2(-0.24, 0.30), Vector2(-0.44, 0.24), Vector2(-0.42, 0.18), Vector2(-0.16, 0.20), Vector2(0.0, 0.40),
		Vector2(0.18, 0.28), Vector2(0.12, 0.02), Vector2(0.22, 0.02), Vector2(0.28, 0.32), Vector2(0.10, 0.50)]), cols, [[here, delay, 0.12]], life, look)
	StrandFx.up(root, StrandFx.sign_of("ftl_head", [Vector2(0.15, 0.77), Vector2(0.28, 0.80), Vector2(0.29, 0.90), Vector2(0.18, 0.95), Vector2(-0.06, 0.92), Vector2(0.08, 0.84)]), cols, [[here, delay, 0.11]], life, look)
	StrandFx.up(root, StrandFx.sign_of("ftl_arms", [Vector2(0.36, 0.70), Vector2(0.30, 0.54), Vector2(0.10, 0.66), Vector2(-0.10, 0.52), Vector2(-0.24, 0.62)], false), cols, [[here, delay, 0.10]], life, look)


## Both pictures of her, the late one where she was a moment ago.
func _pictures(root: Node3D, f: int, tall: float, life: float, at := Vector3.ZERO) -> void:
	var step := float(APART[f]) * 1.6
	_runner(root, AHEAD[f], at + Vector3(step, 0, 0), tall, life)
	_runner(root, BEHIND[f], at - Vector3(step, 0, 0), tall, life * 1.15, LATE[f])
	if f == 1:
		_runner(root, WHITE, at, tall, life * 0.6, 0.03)


func _mist(root: Node3D, count: int, r: float, size: float, life: float, out := 0.5) -> void:
	PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(count, r, size, out, 0.4), life, 0.26, {"glow": 0.4, "rise": 0.3})


# -------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Burning.form(rec)
	match rec.ground:
		"slip":
			# She has gone; now you see her leave.
			_runner(root, BEHIND[f], Vector3.ZERO, 2.0 * sc, 0.55, 0.12)
			_mist(root, 7, 0.35 * sc, 0.55 * sc, 0.55, 2.4)
		"blur":
			_pictures(root, f, 2.1 * sc, 0.45)
			_twice(root, f, StrandFx.helix(0.8, 0.45), range(3 + f).map(func(i: int) -> Array: return [Transform3D(Basis(Vector3.UP, TAU * i / (3.0 + f)) * Basis.from_scale(Vector3(0.85, 2.0, 0.85) * sc), Vector3.ZERO), 0.05 * i, 0.2]), 0.6, {"spin": 9.0, "draw_time": 0.25, "swell": Vector2(1.0, 1.25)})
		"recall_image", "lag_swap":
			_rings(root, f, [[0.15, 1.3 * sc, 0.06, 0.2], [0.75 * sc, 1.2 * sc, 0.0, 0.2], [1.4 * sc, 1.1 * sc, 0.06, 0.18]], 0.42, Vector2(1.0, 0.1), {"spin": 5.0})
			_pictures(root, f, 2.1 * sc, 0.4)
			_mist(root, 6, 0.35 * sc, 0.7 * sc, 0.55)
		"light_delay":
			_pictures(root, f, 2.2 * sc, 0.5)
			_rings(root, f, [[0.3 * sc, 1.1 * sc, 0.0, 0.2], [1.2 * sc, 1.1 * sc, 0.08, 0.16]], 0.45, Vector2(0.35, 1.1))
		_:
			_rings(root, f, [[0.5 * sc, 0.8 * sc, 0.0, 0.14], [1.2 * sc, 0.7 * sc, 0.05, 0.12]], 0.38, Vector2(0.4, 1.1))


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "light_delay":
		return
	# Violet gets there at once. The amber that will strike sets out after it.
	var f := Burning.form(rec)
	var from := Vector3(0, 1.2, 0)
	var here := root.global_position
	var aim := Vector3(float(ev.get("px", here.x)), 1.0, float(ev.get("pz", here.z)))
	var to := aim - here
	if not Game.viewer_sees_landing(u.team, aim):
		to = from + (to - from).limit_length(2.5)
	var side := (to - from).cross(Vector3.UP).normalized() * 0.16
	RayFx.light(root, AHEAD[f], [[from + side, to - from, 0.42, 0.0]], 0.35, {"flow": 20.0, "tip": 0.15, "taper": 0.4})
	RayFx.light(root, BEHIND[f], [[from - side, to - from, 0.30, 0.22], [from - side * 2.2, to - from, 0.14, 0.28]], 0.5, {"flow": 6.0, "tip": 0.15, "taper": 0.4})
	PilotFx.sparks(root, Color(AHEAD[f][1]), from + AbilityFx.aim_dir(ev, u) * 0.6, AbilityFx.aim_dir(ev, u), 10 + 4 * f, 8.0)


## Slip: violet fronts crushed together ahead of her, long amber behind, and
## her late pictures still running along the path after she has stopped.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "slip":
		return false
	var f := Burning.form(rec)
	var ride := PilotFx.dash(u, 0.0)
	if ride == null:
		return true
	StrandFx.up(ride, StrandFx.hoop(), AHEAD[f], [_front(1.00, 0.30, 0.0, 0.2, 1.0), _front(0.86, 0.55, 0.0, 0.18, 1.0), _front(0.66, 0.78, 0.0, 0.16, 1.0)], 60.0, {"taper": 0.0, "beads": 3.0, "bead_speed": 4.0})
	StrandFx.up(ride, StrandFx.hoop(), BEHIND[f], [_front(-0.3, 0.9, 0.0, 0.16, 1.0), _front(-1.2, 0.7, 0.0, 0.13, 1.0), _front(-2.4, 0.5, 0.0, 0.1, 1.0)], 60.0, {"taper": 0.0})
	for k in 2:
		var lines := []
		for i in 4 + f:
			var a := TAU * (i + 0.5 * k) / (4.0 + f)
			lines.append([Vector3(sin(a) * 0.5, 1.0 + cos(a) * 0.75, 0.25 - 0.5 * k), Vector3(sin(a) * 0.1, 0, -1.6 - 1.8 * k - RiseFx.odd(i)), 0.2, 0.0])
		RayFx.light(ride, AHEAD[f] if k == 0 else BEHIND[f], lines, 60.0, {"flow": 16.0, "foot": 0.05, "tip": 0.7, "taper": 0.7})
	PilotFx.path(ride, 0.85, func(root: Node3D, way: Vector3, n: int) -> void:
		# Seen from the side she runs, the picture faces where she went.
		_runner(root, BEHIND[f], Vector3.ZERO, 1.85, 0.40, 0.10 + 0.05 * n, way.x < 0.0)
		if f > 0:
			_runner(root, AHEAD[f] if f == 2 else WHITE, Vector3.ZERO, 1.85, 0.18, 0.0, way.x < 0.0)
		StrandFx.up(root, StrandFx.line(), BEHIND[f], [PilotFx.span(Vector3(-0.12, 0.07, -0.45), Vector3(-0.12, 0.07, 0.45), 0.08, 0.18)], 0.55 + 0.05 * n, {"taper": 0.0})
		StrandFx.up(root, StrandFx.line(), AHEAD[f], [PilotFx.span(Vector3(0.12, 0.07, -0.45), Vector3(0.12, 0.07, 0.45), 0.0, 0.18)], 0.3, {"taper": 0.0}), 1.4)
	return true


## Blur: the two lights stream off either side of her for as long as she runs.
func aura(root: Node3D, rec: Dictionary, life: float, _sc: float) -> void:
	var f := Burning.form(rec)
	PilotFx.mortal(root, root.get_parent())
	var wind := PilotFx.Wind.new()
	root.add_child(wind)
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		var cols: Array = AHEAD[f] if k == 0 else BEHIND[f]
		var lines := []
		for i in 5 + f:
			var y := 0.35 + 1.3 * i / (4.0 + f)
			lines.append([Vector3(0.34 * s, y, -0.05), Vector3(0.22 * s, 0.05, -1.4 - 1.2 * RiseFx.odd(i + 5 * k)), 0.17 + 0.03 * f, 0.0])
		RayFx.light(wind, cols, lines, life * 1.6, {"flow": 13.0, "foot": 0.08, "tip": 0.75, "taper": 0.75})
		AbilityFx.particles(root, {"tex": "spark", "col": Color(cols[1]), "pos": Vector3(0.3 * s, 0.1, 0), "ring": [0.2, 0.5], "ring_axis": Vector3.UP, "dir": Vector3.UP, "spread": 6.0,
			"speed": 3.2, "amount": 9 + 4 * f, "life": 0.55, "size": 0.15})
	StrandFx.up(wind, StrandFx.hoop(), AHEAD[f], [_front(0.45, 0.6, 0.0, 0.13, 1.0), _front(0.65, 0.4, 0.0, 0.13, 1.0)], life * 1.6, {"taper": 0.0, "beads": 2.0, "bead_speed": 3.0})
	PilotFx.beat(root, 0.32, life, 0.6, func(at: Node3D, _n: int) -> void:
		_rings(at, f, [[0.10, 0.75, 0.0, 0.16]], 0.4, Vector2(0.4, 1.1)))


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground == "blur":
		_pictures(root, Burning.form(rec), 2.1 * sc, 0.35, Vector3(0, 0, -0.2))
	return true


## Light Delay on its target: her violet picture is already there, frozen at
## the end of the cut. Amber fronts fall in, and when the last one arrives so
## does she.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "light_delay" or not thing is Construct:
		return false
	var f := Burning.form(rec)
	var life: float = maxf(thing.delay + thing.duration, 0.2)
	StrandFx.up(root, StrandFx.hoop(), AHEAD[f], [[Transform3D(Basis.from_scale(Vector3(1.7, 1, 1.7)), Vector3(0, 0.12, 0)), 0.0, 0.2]], life, {"taper": 0.0, "beads": 2.0, "bead_speed": 2.0})
	for i in 1 + f:
		_runner(root, AHEAD[f], Vector3([1.25, -1.25, 0.0][i], 0, [0.0, 0.0, -1.1][i]), 1.8, life, 0.1 * i, i == 0)
	var cage := Node3D.new()
	root.add_child(cage)
	var shafts := []
	for i in 6 + f:
		var a := TAU * i / (6.0 + f)
		shafts.append([Vector3(sin(a) * 1.75, 0, cos(a) * 1.75), Vector3(sin(a) * 0.15, 1.8 - 0.8 * maxf(cos(a), 0.0), cos(a) * 0.15), 0.5, 0.05 * i])
	var light := RayFx.light(cage, BEHIND[f], shafts, 60.0, {"flow": 4.0, "foot": 0.06, "tip": 0.65, "taper": 0.4})
	light.power = 0.6
	var tw := cage.create_tween().set_parallel()
	tw.tween_property(cage, "rotation:y", 3.4, life).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(cage, "scale", Vector3(0.3, 1.15, 0.3), life).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(light, "power", 1.4, life).set_ease(Tween.EASE_IN)
	var waves := []
	var at := 0.0
	var gap := life * 0.22
	while at < life - 0.12:
		waves.append([Transform3D(Basis.from_scale(Vector3(1.9, 1, 1.9)), Vector3(0, 0.15 + 0.35 * (waves.size() % 3), 0)), at, 0.26])
		at += gap
		gap = maxf(gap * 0.8, 0.12)
	StrandFx.up(root, StrandFx.hoop(), BEHIND[f], waves, life * 0.3, {"swell": Vector2(1.0, 0.25), "taper": 0.0})
	return true


## The cut lands, and then the light of it does.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var f := Burning.form(rec)
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var on := PilotFx.aimed(root, way)
	var big: bool = rec.ground == "light_delay"
	var cuts := []
	for i in (4 + f if big else 2 + mini(f, 1)):
		var tilt := (float(i) - (1.5 if big else 0.5)) * 0.36
		cuts.append([Vector3(-tilt * 0.5, tilt * 0.9, -1.1) * sc, Vector3(tilt, -tilt * 1.4, 2.6) * sc, (0.30 if big else 0.22) * sc, 0.03 * i])
	_rays_twice(on, f, cuts, 0.38, {"flow": 15.0, "foot": 0.3, "tip": 0.55, "taper": 0.5}, Vector3(1.0, 0.6, 0))
	PilotFx.sparks(on, Color(AHEAD[f][1]), Vector3.ZERO, Vector3(0, 0.3, 1), 14 if big else 7, 7.0)
	PilotFx.sparks(on, Color(BEHIND[f][1]), Vector3.ZERO, Vector3(0, 0.3, -1), 10 if big else 4, 4.0)
	if big:
		_rays_twice(root, f, [[Vector3(0, -1.0 * sc, 0), Vector3(0, 3.2 * sc, 0), 0.8 * sc, 0.0]], 0.45, {"flow": 9.0, "floor": 1.0, "tip": 0.5})
		_rings(root, f, [[-0.7 * sc, 1.6 * sc, 0.0, 0.3], [0.0, 1.2 * sc, 0.05, 0.2]], 0.45)
		_mist(root, 7, 0.6 * sc, 0.8 * sc, 0.55, 2.0)


## Lag: what happens where her image stands. `root` is at its feet.
func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := Burning.form(rec)
	var pe: String = ev.get("pe", "")
	if pe == "image_pop":
		# They hit yesterday: the picture comes apart into its colors.
		var step := float(APART[f]) * 4.0
		_runner(root, AHEAD[f], Vector3(step, 0, 0), 2.0, 0.35)
		_runner(root, BEHIND[f], Vector3(-step, 0, 0), 2.0, 0.45, 0.04)
		for k in 2:
			TossFx.fling(root, TossFx.shard(), Color("4A4060"), Color((AHEAD if k == 0 else BEHIND)[f][1]), 6 + 2 * f, Vector3(0.2 * (1 - 2 * k), 1.0, 0), {"size": 0.28, "ring": 0.35, "out": 2.6, "up": 3.0, "life": 0.75, "heat": 1.4, "metal": 0.0, "gravity": 5.0})
		_rings(root, f, [[0.4, 1.0, 0.0, 0.14], [1.0, 1.1, 0.03, 0.16]], 0.42, Vector2(0.3, 1.2))
		return true
	if not pe in ["afterimage", "image_swap"]:
		return false
	var swap := pe == "image_swap"
	if swap:
		_rings(root, f, [[0.15, 1.2, 0.05, 0.2], [0.9, 1.1, 0.0, 0.2]], 0.42, Vector2(1.0, 0.1), {"spin": 5.0})
	_pictures(root, f, 2.1, 0.5 if swap else 0.4)
	if not AbilityFx.viewer_sees(u):
		# The light must not point at her while she is out of sight.
		return true
	var way: Vector3 = u.global_position - target.global_position
	way.y = 0.0
	if way.length() > 0.4:
		var lines := []
		for i in (4 if swap else 2):
			lines.append([Vector3(0, 0.45 + (0.35 if swap else 0.6) * i, 0), way, 0.26 if swap else 0.16, 0.025 * i])
		_rays_twice(root, f, lines, 0.4, {"flow": 18.0, "foot": 0.1, "tip": 0.2, "taper": 0.3}, Vector3(0, 0.8, 0))
	return true


# ---------------------------------------------------------------- moments

## She has left twice already. What is left is the line she went up by, first
## in violet, then the amber of it, and the rings running after.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Burning.form(rec)
	RayFx.light(root, AHEAD[f], [[Vector3(0.1, 0.2, 0), Vector3(0, 11.0, 0), 0.34 + 0.08 * f, 0.0]], 0.4, {"flow": 22.0, "foot": 0.1, "tip": 0.2, "taper": 0.5})
	RayFx.light(root, BEHIND[f], [[Vector3(-0.1, 0.2, 0), Vector3(0, 11.0, 0), 0.34 + 0.08 * f, 0.28]], 0.6, {"flow": 6.0, "foot": 0.1, "tip": 0.2, "taper": 0.5})
	_rings(root, f, [[0.10, 1.2 * sc, 0.0, 0.18], [0.7 * sc, 0.9 * sc, 0.12, 0.14], [1.4 * sc, 0.7 * sc, 0.24, 0.12]], 0.45, Vector2(0.2, 1.0), {"climb": 2.0})
	_mist(root, 7, 0.5 * sc, 0.6 * sc, 0.7, 1.4)
	return true


## All of her is in one place at last. The two lights close to a single white
## line on the deck and go out together.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Burning.form(rec)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		for k in 2:
			var s := 1.0 if k == 0 else -1.0
			var line_ := Node3D.new()
			line_.position = Vector3(0, 0.12, 0.45 * s) * sc
			root.add_child(line_)
			StrandFx.up(line_, StrandFx.line(), AHEAD[f] if k == 0 else BEHIND[f], [PilotFx.span(Vector3(-0.8, 0, 0) * sc, Vector3(0.8, 0, 0) * sc, 0.0, 0.2)], 1.15, {"taper": 0.5})
			line_.create_tween().tween_property(line_, "position:z", 0.0, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		StrandFx.up(root, StrandFx.line(), WHITE, [PilotFx.span(Vector3(-0.8, 0.13, 0) * sc, Vector3(0.8, 0.13, 0) * sc, 0.58, 0.26)], 0.65, {"taper": 0.5})
		_mist(root, 6, 0.5 * sc, 0.7 * sc, 0.9, 0.6))
	return true
