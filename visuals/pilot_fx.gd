class_name PilotFx
## What the Pilots' effect kits (Beepis, Redshift, Strafe, Parsec, Goobler,
## Sharkbite, Stowaway) share: something that flies along with a dash, marks
## dropped along its path, wind that streams off a fast runner, and lightning.
## Everything here hides wherever the viewer can't see the Voyager.


## Shows its parent only while the viewer can see `unit`. Loose particles stop
## for good once the unit is out of sight.
class Seen extends Node:
	var unit

	func _ready() -> void:
		_process(0.0)

	func _process(_delta: float) -> void:
		var on: Node3D = get_parent()
		on.visible = AbilityFx.viewer_sees(unit)
		if not on.visible:
			for c in on.get_children():
				if c is CPUParticles3D:
					c.emitting = false


## Takes its parent away the moment `unit` dies, for the next `left` seconds.
class Alive extends Node:
	var unit
	var left := INF

	func _process(delta: float) -> void:
		left -= delta
		if left <= 0.0:
			queue_free()
		elif not AbilityFx._ok(unit) or not unit.alive:
			get_parent().queue_free()


## Calls `play.call(root, n)` every `gap` seconds for `left` seconds, on a
## fresh node under its parent that lasts `last` seconds. Rests out of sight.
class Beat extends Node:
	var gap := 0.5
	var left := 3.0
	var last := 1.0
	var play := Callable()
	var _skin := SkinKit.painting
	var _wait := 0.0
	var _n := 0

	func _process(delta: float) -> void:
		left -= delta
		_wait -= delta
		if left <= 0.0:
			queue_free()
			return
		if _wait > 0.0:
			return
		_wait += gap
		var on: Node3D = get_parent()
		if on.is_visible_in_tree():
			var root := Node3D.new()
			on.add_child(root)
			get_tree().create_timer(last, false).timeout.connect(root.queue_free)
			SkinKit.draw_with(_skin, play, [root, _n])
		_n += 1


## Calls `mark.call(root, way, n)` every `step` meters its parent moves.
## `root` stands on the deck at that spot for `last` seconds, with +Z along
## the path, and `n` counts up from 0.
class Path extends Node:
	var unit
	var step := 0.7
	var last := 1.0
	var mark := Callable()
	var _skin := SkinKit.painting
	var _from := Vector3.INF
	var _n := 0

	func _process(_delta: float) -> void:
		var here: Vector3 = get_parent().global_position
		here.y = 0.0
		if _from == Vector3.INF or not AbilityFx.viewer_sees(unit):
			# Nothing is laid where the viewer can't see, then or later.
			_from = here
			return
		var way := here - _from
		var far := way.length()
		if far < step:
			return
		if far > 6.0:
			# A blink, or a unit that came back into sight elsewhere.
			_from = here
			return
		way /= far
		# A quick dash covers more than one step in a frame.
		var steps := int(far / step)
		for i in steps:
			var spot := _from + way * step * (i + 1)
			if Game.viewer_sees_landing(unit.team, spot):
				var root := AbilityFx.spawn_root(spot, last)
				if root != null:
					root.basis = Basis(Vector3.UP, atan2(way.x, way.z))
					SkinKit.draw_with(_skin, mark, [root, way, _n])
			_n += 1
		_from += way * step * steps


## Turns so +Z is the way its parent unit moves, and shows only on the move.
class Wind extends Node3D:
	var _was := Vector3.INF
	var _still := 1.0

	func _ready() -> void:
		visible = false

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


## A node on `u` for `life` seconds that is gone at once if `u` dies.
static func held(u, life: float) -> Node3D:
	var on := AbilityFx.attach_root(u, life)
	if on != null:
		mortal(on, u)
	return on


## Takes `root` away if `u` dies within `left` seconds.
static func mortal(root: Node3D, u, left := INF) -> void:
	var a := Alive.new()
	a.unit = u
	a.left = left
	root.add_child(a)


## Plays `play` over and over on `root` (see Beat), first after `delay`.
static func beat(root: Node3D, gap: float, life: float, last: float, play: Callable, delay := 0.0) -> void:
	var b := Beat.new()
	b.gap = gap
	b.left = life
	b.last = last
	b.play = play
	b._wait = delay
	root.add_child(b)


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
