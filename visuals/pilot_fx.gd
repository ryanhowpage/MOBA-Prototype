class_name PilotFx
## What the Pilots' effect kits (Beepis, Redshift, Strafe, Parsec, Goobler,
## Sharkbite, Stowaway) share: something that flies along with a dash, marks
## dropped along its path, wind that streams off a fast runner, and lightning.
## Everything here hides wherever the viewer can't see the Voyager.


## Shows its parent only while the viewer can see `unit`.
class Seen extends Node:
	var unit

	func _process(_delta: float) -> void:
		get_parent().visible = AbilityFx.viewer_sees(unit)


## Calls `mark.call(root, way, n)` every `step` meters its parent moves.
## `root` stands on the deck at that spot for `last` seconds, with +Z along
## the path, and `n` counts up from 0.
class Path extends Node:
	var unit
	var step := 0.7
	var last := 1.0
	var mark := Callable()
	var _from := Vector3.INF
	var _n := 0

	func _process(_delta: float) -> void:
		var here: Vector3 = get_parent().global_position
		here.y = 0.0
		if _from == Vector3.INF:
			_from = here
		var way := here - _from
		var far := way.length()
		if far < step:
			return
		way /= far
		# A quick dash covers more than one step in a frame. A blink leaves none.
		var steps := mini(int(far / step), 12)
		for i in steps:
			if AbilityFx.viewer_sees(unit):
				var root := AbilityFx.spawn_root(_from + way * step * (i + 1), last)
				if root != null:
					root.basis = Basis(Vector3.UP, atan2(way.x, way.z))
					mark.call(root, way, _n)
			_n += 1
		_from = here if steps == 12 else _from + way * step * steps


## Turns so +Z is the way its parent unit moves, and shows only on the move.
class Wind extends Node3D:
	var _was := Vector3.INF
	var _still := 1.0

	func _process(delta: float) -> void:
		var here: Vector3 = get_parent().global_position
		if _was == Vector3.INF:
			_was = here
		var way := here - _was
		way.y = 0.0
		_was = here
		_still = 0.0 if way.length() > 0.8 * delta else _still + delta
		visible = _still < 0.12
		if way.length() > 0.001:
			global_basis = Basis(Vector3.UP, atan2(way.x, way.z))


## Rides on `u` for as long as its dash lasts, `height` off the deck, with +Z
## the way it goes. What hangs on it is gone the moment the dash ends; loose
## particles fade over `linger`. Null without a world.
static func dash(u, height := 0.75, linger := 0.9) -> AbilityFx.Follow:
	var f := AbilityFx.Follow.new()
	f.target = u
	f.offset = Vector3(0, height, 0)
	f.until_not_dashing = true
	f.face_motion = true
	f.max_time = 2.0
	f.linger = linger
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return null
	f.basis = Basis(Vector3.UP, u.global_rotation.y)
	var seen := Seen.new()
	seen.unit = u
	f.add_child(seen)
	return f


## Drops `mark` (see Path) every `step` meters along the dash `f` rides.
static func path(f: AbilityFx.Follow, step: float, mark: Callable, last := 1.0) -> void:
	var p := Path.new()
	p.unit = f.target
	p.step = step
	p.mark = mark
	p.last = last
	f.add_child(p)


## A node under `root` whose +Z points along `way`.
static func aimed(root: Node3D, way: Vector3) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.global_basis = Basis(Vector3.UP, atan2(way.x, way.z))
	return n


## A StrandFx piece for a straight line from `a` to `b`.
static func span(a: Vector3, b: Vector3, delay := 0.0, width := 0.14) -> Array:
	var way := b - a
	var far := maxf(way.length(), 0.01)
	var turn := Basis(Quaternion(Vector3.UP, way / far)) if way.y > -0.999 * far else Basis(Vector3.RIGHT, PI)
	return [Transform3D(turn * Basis.from_scale(Vector3(1, far, 1)), a), delay, width]


## Lightning along `spans`, jumping about until it dies.
static func arcs(root: Node3D, colors: Array, spans: Array, life: float, jump := 0.22) -> StrandFx.Strands:
	return StrandFx.up(root, StrandFx.line(), colors, spans, life, {"wriggle": jump, "wriggle_size": 3.2, "taper": 1.0})


## Hot sparks thrown from `at` toward `way` (all around when it is zero).
static func sparks(root: Node3D, col: Color, at: Vector3, way: Vector3, count := 14, speed := 6.0, size := 0.16) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": col, "pos": at, "dir": way.normalized() if way != Vector3.ZERO else Vector3.UP,
		"spread": 38.0 if way != Vector3.ZERO else 180.0, "speed": speed, "damping": 6.0, "gravity": Vector3(0, -7, 0),
		"amount": count, "life": 0.55, "size": size, "once": true})
