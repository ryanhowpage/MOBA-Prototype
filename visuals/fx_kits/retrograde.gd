extends FxKit
## Retrograde's effects: violet after-images of real bodies, a bladed ring and
## clock hands that run backward. His ring in flight and the paths he and his
## enemies see are in visuals/retrograde_fx.gd.

const LIGHT := RetrogradeFx.LIGHT
const BRASS := RetrogradeFx.BRASS
const IVORY := RetrogradeFx.IVORY


func _init() -> void:
	shader = preload("res://visuals/fx_kits/retrograde.gdshader")
	grounds = ["thrown_ring", "old_spot", "split_dial", "backward_dial", "boot_prints"]


## Twelve ticks around a circle standing up, `r` wide, facing +Z, that light up
## one after another counterclockwise over `secs`.
func _dial(root: Node3D, r: float, secs: float, life: float) -> void:
	StrandFx.up(root, StrandFx.hoop(), LIGHT, [
		[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(r, 1, r)), Vector3.ZERO), 0.0, 0.2],
		[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(r * 0.74, 1, r * 0.74)), Vector3.ZERO), 0.04, 0.09],
	], life, {"swell": Vector2(0.75, 1.0), "taper": 0.0})
	var ticks := []
	for i in 12:
		var a := TAU * i / 12.0
		var way := Vector3(-sin(a), cos(a), 0)
		ticks.append([way * r * 0.95, way * -r * (0.24 if i % 3 == 0 else 0.13), 0.14 if i % 3 == 0 else 0.09, secs * i / 12.0])
	RayFx.light(root, LIGHT, ticks, life - secs * 0.5, {"foot": 0.1, "tip": 0.2, "boil": 0.0})


## A solid clock hand on `root`'s dial, `long` m, turned `turns` times
## backward over `secs`.
func _hand(root: Node3D, long: float, turns: float, secs: float, from := 0.0) -> void:
	var arm := Node3D.new()
	root.add_child(arm)
	var lay := Node3D.new()
	lay.rotation.x = PI / 2.0
	arm.add_child(lay)
	var stick := RiseFx.cut("retrograde_hand", PackedVector2Array([Vector2(-0.05, -0.16), Vector2(-0.05, 0.6), Vector2(-0.13, 0.68), Vector2(0, 1), Vector2(0.13, 0.68), Vector2(0.05, 0.6), Vector2(0.05, -0.16)]), 0.09, 1.0)
	var body := AbilityFx._mesh(arm, stick, RetrogradeFx._solid(IVORY, 0.7), Vector3.ZERO, Vector3.ZERO)
	body.scale = Vector3(long, long, long * 0.7)
	AbilityFx._mesh(lay, AbilityFx._cyl(0.09, 0.12), RetrogradeFx._solid(BRASS, 0.4), Vector3.ZERO, Vector3.ZERO)
	var tw := arm.create_tween()
	tw.tween_property(arm, "rotation:z", from + TAU * turns, secs).from(from).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(arm, "scale", Vector3.ONE * 0.01, 0.14)
	tw.tween_callback(arm.hide)


## A dial's node standing at `at` behind someone, leaning back to the camera.
func _stand(root: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.x = -0.45
	root.add_child(n)
	return n


## Splinters of violet light.
func _splinters(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.2) -> void:
	TossFx.fling(root, RetrogradeFx.fin(), RetrogradeFx.DEEP, RetrogradeFx.VIOLET, count, at, {"size": size, "out": out, "up": up, "life": 0.6, "heat": 1.4, "metal": 0.3})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"thrown_ring":
			# The ring leaves his back: one flat whirl around him.
			StrokeFx.sweep(root, LIGHT, 3.6, 0.3, [[Transform3D(Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3(1.15, 1, 1.15) * sc), Vector3(0, 1.1 * sc, 0)), 0.0]], 0.35)
		"backward_dial":
			StrandFx.up(root, StrandFx.hoop(), LIGHT, [
				[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.1, 0)), 0.0, 0.16],
				[Transform3D(Basis.from_scale(Vector3(0.9, 1, 0.9) * sc), Vector3(0, 0.6, 0)), 0.05, 0.12],
				[Transform3D(Basis.from_scale(Vector3(0.7, 1, 0.7) * sc), Vector3(0, 1.1, 0)), 0.1, 0.1],
			], 0.45, {"swell": Vector2(1.25, 0.6), "taper": 0.0, "spin": 5.0})
		"old_spot":
			# He folds out of a hoop standing on its edge. The rest needs the
			# old spot (moment "undo").
			StrandFx.up(root, StrandFx.hoop(), LIGHT, [
				[Transform3D(Basis(Vector3.RIGHT, 1.2) * Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 1.0, 0) * sc), 0.0, 0.13],
			], 0.3, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
		"split_dial":
			# Where the cut starts, it stands open for a moment.
			RayFx.light(root, LIGHT, [[Vector3(0, 0.05, 0), Vector3(0, 1.9, 0) * sc, 0.22 * sc, 0.0]], 0.35, {"foot": 0.3, "tip": 0.4, "taper": 0.6})
		"boot_prints":
			# The step he just read lights up beside each foot.
			RiseFx.up(root, _sole(), RetrogradeFx.DEEP, RetrogradeFx.VIOLET, [
				[Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(0.36, 0.5, 0.36) * sc), Vector3(-0.55, 0.05, 0.2) * sc), 0.0],
				[Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(0.36, 0.5, 0.36) * sc), Vector3(0.55, 0.05, -0.1) * sc), 0.08],
			], 0.4, 1.8)


## Cut Ahead dashes from his kit file, so its trail starts with the cast.
func acted(_ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "split_dial":
		AbilityFx.dash_trail(u, rec)


## Cut Ahead: one long cut in the air behind him. Ticks stand up on both sides
## of it, one after another as he goes by, and two after-images stay back.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "split_dial":
		return false
	var f := PilotFx.dash(u, 0.95, 0.4)
	if f == null:
		return true
	StrokeFx.sweep(f, LIGHT, 2.4, 0.26, [
		[Transform3D(Basis.from_scale(Vector3(1.05, 1, 0.85)), Vector3(0, 0.1, 0.1)), 0.0],
		[Transform3D(Basis.from_scale(Vector3(-0.8, 1, 0.65)), Vector3(0, -0.15, 0.05)), 0.03],
	], 0.5, {"draw": 0.2})
	PathFx.dash(u, 0.5, func(root: Node3D, way: Vector3, n: int) -> void:
		var line := PilotFx.aimed(root, way)
		var long := way.length()
		StrandFx.up(line, StrandFx.line(), LIGHT, [
			PilotFx.span(Vector3(0, 0.95, -long * 0.55), Vector3(0, 0.95, long * 0.55), 0.0, 0.17),
			PilotFx.span(Vector3(0, 0.95, -long * 0.5), Vector3(0, 0.95, long * 0.5), 0.0, 0.08),
		], 0.55, {"taper": 0.0})
		var tall := 0.7 if n % 2 == 0 else 0.45
		var ticks := []
		for s in [-1.0, 1.0]:
			ticks.append([Transform3D(Basis.from_scale(Vector3(0.16, tall, 0.12)), Vector3(0.55 * s, 0, 0)), 0.0])
		RiseFx.up(line, RiseFx.plate(), RetrogradeFx.DEEP, RetrogradeFx.VIOLET, ticks, 0.45, 1.6), 0.7)
	var from: Vector3 = u.global_position
	for i in 2:
		_leave_echo(u, from, 0.07 + 0.09 * i, 0.5 - 0.09 * i)
	return true


## An after-image where `u` is `wait` seconds from now.
func _leave_echo(u, from: Vector3, wait: float, life: float) -> void:
	u.get_tree().create_timer(wait, false).timeout.connect(func() -> void:
		if not AbilityFx.viewer_sees(u) or not u.alive or Game.flat_dist(from, u.global_position) < 0.3:
			return
		var root := AbilityFx.spawn_root(u.global_position, 1.0)
		var e := RetrogradeFx.echo(root, u, u.global_position) if root != null else null
		if e != null:
			e.life = life)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	match rec.ground:
		"thrown_ring":
			# The rim saws through: two flat arcs and splinters.
			StrokeFx.sweep(f, LIGHT, 2.2, 0.3, [
				[Transform3D(Basis(Vector3.BACK, 0.35) * Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 0.05, -0.35)), 0.0],
				[Transform3D(Basis(Vector3.BACK, -0.3) * Basis.from_scale(Vector3(-0.75, 1, 0.75) * sc), Vector3(0, -0.1, -0.3)), 0.05],
			], 0.35)
			_splinters(f, 6, Vector3.ZERO, 2.8, 2.6)
		"split_dial":
			# A thin line straight through, and a tick on each side of it.
			RayFx.light(f, LIGHT, [[Vector3(0, 0.05, -1.3) * sc, Vector3(0, 0, 2.6) * sc, 0.2 * sc, 0.0]], 0.3, {"flow": 16.0, "foot": 0.3, "tip": 0.5, "taper": 0.6})
			RayFx.light(f, LIGHT, [[Vector3(-0.6, -0.3, 0) * sc, Vector3(0.35, 0.18, 0) * sc, 0.12, 0.04], [Vector3(0.6, 0.35, 0) * sc, Vector3(-0.35, -0.18, 0) * sc, 0.12, 0.12]], 0.25, {"foot": 0.1, "tip": 0.2})
		"backward_dial":
			_splinters(f, 10, Vector3.ZERO, 3.0, 3.0, 0.24)


## Retraced Steps: the prints under the target flare and stamp up at them.
func struck(_ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> bool:
	StrandFx.up(root, StrandFx.hoop(), LIGHT, [
		[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0)), Vector3(0, 0.12, 0)), 0.0, 0.18],
		[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8)), Vector3(0, 0.5, 0)), 0.05, 0.13],
	], 0.4, {"swell": Vector2(1.3, 0.3), "taper": 0.0})
	# Boot soles of light, left and right, one above the other.
	for i in 3:
		var at := Vector3(-0.2 if i % 2 == 0 else 0.2, 0.35 + 0.5 * i, 0.25)
		RiseFx.up(root, _sole(), RetrogradeFx.DEEP, RetrogradeFx.VIOLET, [[Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(0.42, 0.62, 0.42)), at), 0.05 * i]], 0.4, 1.8)
	return true


## A boot's sole standing on its heel, one unit tall.
func _sole() -> ArrayMesh:
	return RiseFx.cut("retrograde_sole", PackedVector2Array([Vector2(-0.16, 0), Vector2(-0.18, 0.24), Vector2(-0.12, 0.36), Vector2(-0.24, 0.62), Vector2(-0.2, 0.88), Vector2(0, 1.0),
		Vector2(0.18, 0.88), Vector2(0.22, 0.62), Vector2(0.12, 0.36), Vector2(0.18, 0.24), Vector2(0.16, 0)]), 0.12, 0.9)


func moment_life(what: String) -> float:
	return {"aim": 1.0, "undo": 1.4}.get(what, 2.2)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> void:
	match what:
		"undo":
			_undo(ev, u, root)
		"aim":
			if target != null:
				_aim(target, float(ev.get("dur", 0.35)))
		"walk":
			if target != null:
				_walk(ev, u, target, root)


## Take It Back: a line of after-images from where he was, each sliding back
## into the old spot, where a clock hand snaps round.
func _undo(ev: Dictionary, u, root: Node3D) -> void:
	StrandFx.up(root, StrandFx.hoop(), LIGHT, [
		[Transform3D(Basis.from_scale(Vector3(0.9, 1, 0.9)), Vector3(0, 0.15, 0)), 0.0, 0.18],
		[Transform3D(Basis.from_scale(Vector3(0.7, 1, 0.7)), Vector3(0, 1.0, 0)), 0.05, 0.14],
	], 0.4, {"swell": Vector2(1.2, 0.1), "taper": 0.0})
	_splinters(root, 5, Vector3(0, 1.0, 0), 1.6, 2.4)
	# The light must not point at him while he is out of sight.
	if not AbilityFx.viewer_sees(u):
		return
	var from := root.global_position
	var to := Vector3(float(ev.get("px", from.x)), 0.0, float(ev.get("pz", from.z)))
	var path := PackedVector3Array([from])
	var his := VoyagerKit.of(u, "retrograde") as RetrogradeKit
	var steps = his.steps.get(u) if his != null else null
	if steps != null and u.abilities.has("W"):
		var got: Array = steps.pieces(his.num("W", "seconds"))
		if not got.is_empty():
			# The jump itself is a step by now: start where it left from.
			for p in got[0]:
				if Game.flat_dist(p, to) > 0.3 or path.size() > 1:
					path.append(p)
	path.append(to)
	var count := clampi(roundi(RetrogradeKit.length_of(path) / 1.4), 1, 6)
	var spots := RetrogradeFx.along(path, count)
	for i in spots.size():
		var way: Vector3 = spots[i][1]
		var e := RetrogradeFx.echo(root, u, spots[i][0], atan2(way.x, way.z))
		if e == null:
			break
		e.from = e.global_position
		e.to = Vector3(to.x, e.global_position.y, to.z)
		e.wait = 0.025 * i
		e.life = 0.62
		e.slide = 0.22
		e.power = 0.95
	var home := AbilityFx.spawn_root(to, 1.2)
	if home == null:
		return
	var dial := _stand(home, Vector3(0, 1.15, -0.45))
	_dial(dial, 1.15, 0.3, 0.75)
	_hand(dial, 0.95, 1.0, 0.5)
	StrandFx.up(home, StrandFx.hoop(), LIGHT, [
		[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3)), Vector3(0, 0.1, 0)), 0.3, 0.2],
	], 0.45, {"swell": Vector2(0.4, 1.1), "taper": 0.0})


## Walk It Back winding up: a dial closes behind them and its hand draws back.
func _aim(target, dur: float) -> void:
	var on := PilotFx.held(target, dur + 0.25)
	if on == null:
		return
	on.top_level = false
	var up := Node3D.new()
	on.add_child(up)
	up.global_rotation = Vector3.ZERO
	var dial := _stand(up, Vector3(0, 1.2, -0.5))
	_dial(dial, 1.35, dur, dur + 0.25)
	_hand(dial, 1.1, 0.25, dur, -TAU * 0.25)


## The walk: their path lights up, after-images play it backward, and the dial
## runs back behind them until they stop.
func _walk(ev: Dictionary, u, target, root: Node3D) -> void:
	var dur := maxf(float(ev.get("dur", 1.0)), 0.2)
	var here := Vector3(target.global_position.x, 0.0, target.global_position.z)
	var end := Vector3(float(ev.get("px", here.x)), 0.0, float(ev.get("pz", here.z)))
	var on := PilotFx.held(target, dur + 0.2)
	if on != null:
		var ride := Upright.new()
		on.add_child(ride)
		var dial := _stand(ride, Vector3(0, 1.2, -0.5))
		StrandFx.up(dial, StrandFx.hoop(), LIGHT, [
			[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.35, 1, 1.35)), Vector3.ZERO), 0.0, 0.2],
			[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1, 1.0)), Vector3.ZERO), 0.0, 0.09],
		], dur + 0.2, {"taper": 0.0, "beads": 6.0, "bead_speed": 3.0})
		_hand(dial, 1.1, 2.0, dur)
	var path := PackedVector3Array([here])
	var his := VoyagerKit.of(u, "retrograde") as RetrogradeKit if is_instance_valid(u) else null
	if his != null and u.abilities.has("R"):
		path = his.route(target, his.num("R", "seconds"), his.num("R", "limit"))
	if path[-1].distance_to(end) > 0.05:
		path.append(end)
	var far := RetrogradeKit.length_of(path)
	if far < 0.5:
		return
	# The path itself: a band of light just off the deck that runs to its end.
	var spans := []
	for i in range(path.size() - 1):
		if path[i].distance_to(path[i + 1]) > 0.02:
			spans.append(PilotFx.span(path[i] - root.global_position + Vector3(0, 0.12, 0), path[i + 1] - root.global_position + Vector3(0, 0.12, 0), 0.12 * i / path.size(), 0.34))
	StrandFx.up(root, StrandFx.line(), LIGHT, spans, dur + 0.35, {"taper": 0.0})
	var spots := RetrogradeFx.along(path, clampi(roundi(far / 1.6), 1, 6))
	for i in spots.size():
		var way: Vector3 = spots[i][1]
		# They faced the other way when they walked it.
		var e := RetrogradeFx.echo(root, target, spots[i][0], atan2(way.x, way.z))
		if e == null:
			break
		# Each lights up at once and goes out as they back through it.
		e.life = maxf(0.3, dur * (i + 0.5) / spots.size() + 0.15)
		e.power = 0.8
	var stop := Node3D.new()
	root.add_child(stop)
	stop.global_position = end
	StrandFx.up(stop, StrandFx.hoop(), LIGHT, [
		[Transform3D(Basis.from_scale(Vector3(0.9, 1, 0.9)), Vector3(0, 0.1, 0)), 0.0, 0.16],
	], dur, {"taper": 0.0, "beads": 3.0})
	StrandFx.up(stop, StrandFx.hoop(), LIGHT, [
		[Transform3D(Basis.from_scale(Vector3(1.4, 1, 1.4)), Vector3(0, 0.1, 0)), dur, 0.2],
		[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1)), Vector3(0, 0.7, 0)), dur + 0.04, 0.14],
	], 0.4, {"swell": Vector2(0.4, 1.1), "taper": 0.0})


## Keeps its children facing the camera whichever way its parent turns.
class Upright extends Node3D:
	func _process(_delta: float) -> void:
		global_rotation = Vector3.ZERO
