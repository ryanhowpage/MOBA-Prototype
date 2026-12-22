extends FxKit
## Redshift's effects: she outruns her own light. Wave fronts bunch up ahead
## of her and stretch out behind, and the light she leaves standing goes from
## white-hot pink to deep red as it falls away.

## Halo, body and heart of light that is still close to her.
const NEAR := ["A3105C", "FF5AB8", "FFEAF5"]
## The same light, stretched red by distance.
const FAR := ["6B0B34", "D92C78", "FFB9D2"]
const SHARD := Color("7A1C50")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/redshift.gdshader")
	grounds = ["slip", "blur", "recall_image", "light_delay", "lag", "lag_image", "lag_swap"]


## Light left standing where she was: a soft upright figure of it.
func _figure(root: Node3D, at: Vector3, colors: Array, tall: float, life: float, delay := 0.0) -> void:
	RayFx.light(root, colors, [[at, Vector3(0, tall, 0), 0.85, delay], [at + Vector3(0.12, 0.1, 0), Vector3(0.04, tall * 0.72, 0), 0.4, delay], [at + Vector3(-0.14, 0.1, 0), Vector3(-0.04, tall * 0.78, 0), 0.4, delay]],
		life, {"flow": 5.0, "foot": 0.12, "tip": 0.4, "taper": 0.35, "boil": 1.2})


## A glow that hangs in the air for a moment, so the light has a body.
func _haze(root: Node3D, count: int, r: float, size: float, life: float, colors := NEAR, out := 0.5) -> void:
	PuffFx.burst(root, Color(colors[0]), Color(colors[1]), PuffFx.ring(count, r, size, out, 0.7), life, 0.3, {"glow": 0.9, "rise": 0.5})


## A wave front standing across +Z at `z`.
func _front(z: float, r: float, delay := 0.0, width := 0.16, high := 0.0) -> Array:
	return [Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high, z)), delay, width]


## Rings that fall in on a body standing at `root`.
func _fold(root: Node3D, colors: Array, sc: float, life: float) -> void:
	var rings := []
	for i in 4:
		rings.append([Transform3D(Basis.from_scale(Vector3(1.25, 1, 1.25) * sc), Vector3(0, (0.15 + 0.55 * i) * sc, 0)), 0.05 * absf(i - 1.5), 0.3])
	StrandFx.up(root, StrandFx.hoop(), colors, rings, life, {"swell": Vector2(1.0, 0.12), "taper": 0.0, "spin": 6.0, "wisp": 0.5})
	_haze(root, 7, 0.35 * sc, 0.8 * sc, life * 1.4, colors)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"slip":
			_figure(root, Vector3.ZERO, FAR, 1.9 * sc, 0.6)
			PuffFx.burst(root, Color("3A1830"), Color("C987A8"), PuffFx.ring(7, 0.35 * sc, 0.55 * sc, 2.6, 0.4), 0.6, 0.35)
		"blur":
			# She spins up: light winds off her like thread.
			var coils := []
			for i in 5:
				coils.append([Transform3D(Basis(Vector3.UP, TAU * i / 5.0) * Basis.from_scale(Vector3(0.8, 2.0, 0.8) * sc), Vector3.ZERO), 0.05 * i, 0.3])
			_haze(root, 8, 0.5 * sc, 0.8 * sc, 0.7, NEAR, 1.6)
			StrandFx.up(root, StrandFx.helix(0.8, 0.45), NEAR, coils, 0.65, {"spin": 9.0, "draw_time": 0.25, "wisp": 0.35, "swell": Vector2(1.0, 1.25)})
		"recall_image", "lag_swap":
			_fold(root, NEAR, sc, 0.45)
			_figure(root, Vector3.ZERO, NEAR, 2.2 * sc, 0.5, 0.1)
		"light_delay":
			_figure(root, Vector3.ZERO, FAR, 2.3 * sc, 0.55)
			var rings := []
			for i in 3:
				rings.append([Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, (0.3 + 0.6 * i) * sc, 0)), 0.06 * i, 0.26])
			_haze(root, 8, 0.5 * sc, 0.9 * sc, 0.75, FAR, 1.4)
			StrandFx.up(root, StrandFx.hoop(), FAR, rings, 0.5, {"swell": Vector2(0.35, 1.1), "taper": 0.0})
		_:
			StrandFx.up(root, StrandFx.hoop(), NEAR, [[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, 0.5 * sc, 0)), 0.0, 0.15], [Transform3D(Basis.from_scale(Vector3(0.7, 1, 0.7) * sc), Vector3(0, 1.2 * sc, 0)), 0.05, 0.13]],
				0.4, {"swell": Vector2(0.4, 1.1), "taper": 0.0})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "light_delay":
		return
	# The light that will strike in two seconds sets out now.
	var from := Vector3(0, 1.2, 0)
	var here := root.global_position
	var aim := Vector3(float(ev.get("px", here.x)), 1.0, float(ev.get("pz", here.z)))
	var to := aim - here
	if not Game.viewer_sees_landing(u.team, aim):
		to = from + (to - from).limit_length(2.5)
	var side := (to - from).cross(Vector3.UP).normalized() * 0.16
	RayFx.light(root, FAR, [[from, to - from, 0.5, 0.0], [from + side, to - from, 0.18, 0.05], [from - side, to - from, 0.18, 0.09]], 0.5, {"flow": 18.0, "tip": 0.15, "taper": 0.4})
	var way: Vector3 = AbilityFx.aim_dir(ev, u)
	PilotFx.sparks(root, Color(NEAR[1]), from + way * 0.6, way, 12, 8.0)


## Slip: wave fronts crushed together ahead of her, speed lines behind, and
## the light she shed standing along the path, redder the older it is.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "slip":
		return false
	var f := PilotFx.dash(u, 0.0)
	if f == null:
		return true
	StrandFx.up(f, StrandFx.hoop(), NEAR, [_front(0.95, 0.35, 0.0, 0.2, 1.0), _front(0.78, 0.62, 0.0, 0.18, 1.0), _front(0.55, 0.85, 0.0, 0.16, 1.0), _front(0.2, 1.0, 0.0, 0.14, 1.0)], 60.0, {"taper": 0.0, "beads": 3.0, "bead_speed": 4.0})
	var lines := []
	for i in 9:
		var a := TAU * i / 9.0
		lines.append([Vector3(sin(a) * 0.5, 1.0 + cos(a) * 0.75, 0.25), Vector3(sin(a) * 0.1, 0, -2.4 - 1.2 * RiseFx.odd(i)), 0.2 + 0.12 * RiseFx.odd(i + 4), 0.0])
	RayFx.light(f, NEAR, lines, 60.0, {"flow": 16.0, "foot": 0.05, "tip": 0.7, "taper": 0.7})
	PilotFx.path(f, 0.75, func(root: Node3D, _way: Vector3, n: int) -> void:
		var old := n < 2
		_figure(root, Vector3.ZERO, FAR if old else NEAR, 1.75 + 0.12 * n, 0.42 + 0.07 * n)
		_haze(root, 2, 0.15, 0.8, 0.6, FAR if old else NEAR)
		StrandFx.up(root, StrandFx.hoop(), FAR if old else NEAR, [_front(0.0, 1.0, 0.0, 0.12, 1.0)], 0.4 + 0.05 * n, {"swell": Vector2(0.6, 1.15), "taper": 0.0}), 1.1)
	return true


## Blur: light streams off her back for as long as she keeps moving.
func aura(root: Node3D, _rec: Dictionary, life: float, _sc: float) -> void:
	PilotFx.mortal(root, root.get_parent())
	var wind := PilotFx.Wind.new()
	root.add_child(wind)
	var lines := []
	for i in 11:
		var a := TAU * i / 11.0
		lines.append([Vector3(sin(a) * 0.42, 1.0 + cos(a) * 0.7, -0.05), Vector3(sin(a) * 0.12, 0.05, -1.5 - 1.3 * RiseFx.odd(i)), 0.16 + 0.12 * RiseFx.odd(i + 4), 0.0])
	RayFx.light(wind, NEAR, lines, life * 1.6, {"flow": 13.0, "foot": 0.08, "tip": 0.75, "taper": 0.75})
	StrandFx.up(wind, StrandFx.hoop(), NEAR, [_front(0.45, 0.6, 0.0, 0.13, 1.0), _front(0.65, 0.4, 0.0, 0.13, 1.0)], life * 1.6, {"taper": 0.0, "beads": 2.0, "bead_speed": 3.0})
	# Around her, moving or not.
	AbilityFx.particles(root, {"tex": "spark", "col": Color(NEAR[1]), "pos": Vector3(0, 0.1, 0), "ring": [0.45, 0.7], "ring_axis": Vector3.UP, "dir": Vector3.UP, "spread": 6.0,
		"speed": 3.2, "amount": 22, "life": 0.55, "size": 0.16})
	var steps := []
	for i in maxi(int(life / 0.3), 1):
		steps.append([Transform3D(Basis.from_scale(Vector3(0.75, 1, 0.75)), Vector3(0, 0.12, 0)), 0.3 * i, 0.26])
	StrandFx.up(root, StrandFx.hoop(), NEAR, steps, 0.6, {"swell": Vector2(0.5, 1.15), "taper": 0.0, "climb": 0.8})


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground == "blur":
		_figure(root, Vector3(0, 0, -0.2), NEAR, 2.1 * sc, 0.35)
	return true


## Light Delay on its target: fronts of late light close in from all sides
## until the strike arrives.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "light_delay" or not thing is Construct:
		return false
	var life: float = maxf(thing.delay + thing.duration, 0.2)
	var cage := Node3D.new()
	root.add_child(cage)
	var shafts := []
	for i in 7:
		var a := TAU * i / 7.0
		shafts.append([Vector3(sin(a) * 1.75, 0, cos(a) * 1.75), Vector3(sin(a) * 0.15, 2.0 - 0.9 * maxf(cos(a), 0.0), cos(a) * 0.15), 0.6, 0.05 * i])
	var light := RayFx.light(cage, FAR, shafts, 60.0, {"flow": 4.0, "foot": 0.06, "tip": 0.65, "taper": 0.4})
	light.power = 0.8
	var tw := cage.create_tween().set_parallel()
	tw.tween_property(cage, "rotation:y", 3.4, life).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(cage, "scale", Vector3(0.3, 1.15, 0.3), life).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(light, "power", 1.5, life).set_ease(Tween.EASE_IN)
	# One wave after another falls in, faster and faster.
	var waves := []
	var at := 0.0
	var gap := life * 0.22
	while at < life - 0.12:
		waves.append([Transform3D(Basis.from_scale(Vector3(1.9, 1, 1.9)), Vector3(0, 0.15 + 0.35 * (waves.size() % 3), 0)), at, 0.34])
		at += gap
		gap = maxf(gap * 0.8, 0.12)
	StrandFx.up(root, StrandFx.hoop(), FAR, waves, life * 0.3, {"swell": Vector2(1.0, 0.25), "taper": 0.0, "wisp": 0.4})
	return true


## Her blade arrives after its light: streaks run through and stay a moment.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	var big: bool = rec.ground == "light_delay"
	var cuts := []
	for i in (5 if big else 3):
		var tilt := (float(i) - (2.0 if big else 1.0)) * 0.32
		cuts.append([Vector3(-tilt * 0.5, tilt * 0.9, -1.1) * sc, Vector3(tilt, -tilt * 1.4, 2.6) * sc, (0.34 if big else 0.26) * sc, 0.03 * i])
	RayFx.light(f, NEAR, cuts, 0.4, {"flow": 15.0, "foot": 0.3, "tip": 0.55, "taper": 0.5})
	PilotFx.sparks(f, Color(NEAR[1]), Vector3.ZERO, Vector3(0, 0.3, 1), 16 if big else 9, 7.0)
	if big:
		RayFx.light(root, NEAR, [[Vector3(0, -1.0 * sc, 0), Vector3(0, 3.0 * sc, 0), 1.0 * sc, 0.0]], 0.45, {"flow": 9.0, "floor": 1.0, "tip": 0.5})
		PuffFx.burst(root, Color(NEAR[0]), Color(NEAR[1]), PuffFx.disc(8, 0.6 * sc, 0.9 * sc, 2.0), 0.6, 0.35, {"glow": 0.9})
		TossFx.fling(root, TossFx.shard(), SHARD, Color(NEAR[1]), 10, Vector3.ZERO, {"size": 0.26, "out": 3.4, "up": 3.6, "life": 0.7, "heat": 1.2, "metal": 0.1, "gravity": 7.0, "deck": -0.95 * sc})


## Lag: what happens where her image stands. `root` is at its feet.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	var pe: String = ev.get("pe", "")
	if pe == "image_pop":
		# An attack wasted: the image breaks up into slivers of light.
		TossFx.fling(root, TossFx.shard(), SHARD, Color(NEAR[1]), 16, Vector3(0, 1.0, 0), {"size": 0.34, "ring": 0.35, "out": 2.6, "up": 3.0, "life": 0.8, "heat": 1.4, "metal": 0.0, "gravity": 5.0})
		StrandFx.up(root, StrandFx.hoop(), NEAR, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0)), Vector3(0, 0.4, 0)), 0.0, 0.15], [Transform3D(Basis.from_scale(Vector3(1.15, 1, 1.15)), Vector3(0, 1.0, 0)), 0.03, 0.18],
			[Transform3D(Basis.from_scale(Vector3(0.9, 1, 0.9)), Vector3(0, 1.6, 0)), 0.06, 0.15]], 0.45, {"swell": Vector2(0.3, 1.2), "taper": 0.0})
		_figure(root, Vector3.ZERO, FAR, 1.9, 0.3)
		return true
	if not pe in ["afterimage", "image_swap"]:
		return false
	var swap := pe == "image_swap"
	if swap:
		_fold(root, FAR, 1.0, 0.45)
	_figure(root, Vector3.ZERO, NEAR if swap else FAR, 2.1, 0.5 if swap else 0.4)
	if not AbilityFx.viewer_sees(u):
		# The light must not point at her while she is out of sight.
		return true
	var way: Vector3 = u.global_position - target.global_position
	way.y = 0.0
	if way.length() > 0.4:
		var streaks := []
		for i in (5 if swap else 3):
			streaks.append([Vector3(0, 0.4 + (0.3 if swap else 0.5) * i, 0), way, 0.3 if swap else 0.18, 0.025 * i])
		RayFx.light(root, NEAR, streaks, 0.4, {"flow": 18.0, "foot": 0.1, "tip": 0.2, "taper": 0.3})
	return true
