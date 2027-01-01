class_name Offstage
extends Node
## Lets what the camera can't see rest: jungle camps, minions, structures and
## wards with their health bars and status signs, and drifting particles, used
## to be posed and simulated every frame for nobody. Presentation only, and
## nothing on screen looks different. Voyagers never rest.
##
## Animators ask away() and skip the frame, keeping the seconds they missed;
## back in view they catch up in one step. Looping particles (NpcFx._emit)
## are handed to rest_loop() and stand still until the view reaches them.
## A minion's model doesn't follow it there either (Minion._park).
##
## The view is the ground the match camera shows, taken from the corners of
## the screen, plus MARGIN for tall bodies and long shadows. A camera that
## sees the horizon, and any world without the match camera (menus, tests),
## rests nothing.
##
## With Settings > Video > Full-Rate Animation off, the same animators also rest
## on every other frame on screen (skips_turn), half of them on each.
##
## One lives in each match world with a display (FxDirector.attach).

## Meters past the edge of the visible ground where things still move.
const MARGIN := 10.0
## The deepest ground the view is measured on (pits and ledges).
const BELOW := -3.0
## Past this distance a corner of the screen counts as the horizon (meters).
const FAR := 250.0
## The particles are looked at again after this long, or at once when the view has moved AHEAD.
const LOOK := 0.1
## Particles wake this many meters before the view reaches them, so they need no look on every frame it moves.
const AHEAD := 4.0
## The looping particles that may rest.
const LOOPS := &"offstage_loops"

## Off in tests and tools that watch a model the match camera isn't on.
static var enabled := true

## Minions whose model was left behind out of view (Minion._park), with the
## spot on the ground where it stands.
static var parked := {}

static var _frame := -1
static var _on := false
static var _view := Rect2()
static var _seen_from := Transform3D()
static var _seen_with := Vector3.ZERO

## Instance ids of the particles that rest now.
var _resting := {}
var _until_look := 0.0
var _looked_at := Rect2()
var _looked_on := false


func _ready() -> void:
	# After the camera has moved this frame (CameraRig, 100).
	process_priority = 102
	# A paused match stands still, but its camera may still move.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	_frame = -1
	_on = false
	for m in parked.keys():
		if is_instance_valid(m):
			m.unpark()
	parked.clear()
	StatusFx._skipped.clear()


static func ground(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


## Whether `at` is too far outside the match camera's view to matter.
static func away(at: Vector3) -> bool:
	if _frame != Engine.get_process_frames():
		_frame = Engine.get_process_frames()
		_find_view()
	return enabled and _on and not _view.has_point(Vector2(at.x, at.z))


## Whether `n` is drawn by the main window. Models in the shop's and the
## menus' own little worlds are not where they seem to be.
static func in_match(n: Node) -> bool:
	return n.is_inside_tree() and n.get_viewport() == n.get_tree().root


## Whether `n`, in view, sits this frame out because Full-Rate Animation is off.
static func skips_turn(n: Node) -> bool:
	return not Display.effect("full_motion") and (Engine.get_process_frames() + n.get_instance_id()) % 2 == 0 and in_match(n)


## Lets the looping particles `p` stand still while they are out of view.
## Not for particles that leave a trail in the world: those would hang there.
static func rest_loop(p: CPUParticles3D) -> void:
	if Game.presentation and not p.one_shot:
		p.add_to_group(LOOPS)


func _process(delta: float) -> void:
	_until_look -= delta
	# Measured again here: the camera has moved since the animators asked.
	_frame = Engine.get_process_frames()
	_find_view()
	_fetch_parked()
	StatusFx.look_again()
	var on := enabled and _on
	if _until_look > 0.0 and on == _looked_on and _looked_at.encloses(_view):
		return
	_until_look = LOOK
	_looked_on = on
	_looked_at = _view.grow(AHEAD)
	var resting := {}
	for p: CPUParticles3D in get_tree().get_nodes_in_group(LOOPS):
		var id := p.get_instance_id()
		var at := p.global_position
		if on and p.emitting and p.local_coords and not _looked_at.has_point(Vector2(at.x, at.z)) and in_match(p):
			# Showing hidden particles starts them again, so say it each time.
			p.set_process_internal(false)
			resting[id] = true
		elif _resting.has(id):
			p.set_process_internal(true)
	_resting = resting


## The camera may just have jumped: the models of minions it now sees go back
## to them before this frame is drawn, and a model it would find at its old
## spot leaves it.
static func _fetch_parked() -> void:
	for m in parked.keys():
		if not is_instance_valid(m):
			parked.erase(m)
		elif not enabled or not _on or _view.has_point(parked[m]) or _view.has_point(ground(m.global_position)):
			m.unpark()


static func _find_view() -> void:
	var cam = Game.camera
	if cam == null or not is_instance_valid(cam) or not cam.is_inside_tree() or not cam.current \
			or cam.projection != Camera3D.PROJECTION_PERSPECTIVE:
		_on = false
		return
	var size: Vector2 = cam.get_viewport().get_visible_rect().size
	var with := Vector3(size.x, size.y, cam.fov)
	var from: Transform3D = cam.global_transform
	if _on and from == _seen_from and with == _seen_with:
		return
	_seen_from = from
	_seen_with = with
	var at := from.origin
	var first := true
	for corner in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		var ray: Vector3 = cam.project_ray_normal(corner)
		var reach := (at.y - BELOW) / maxf(-ray.y, 0.0001)
		if reach < 0.0 or reach > FAR:
			_on = false
			return
		var ground := Vector2(at.x + ray.x * reach, at.z + ray.z * reach)
		_view = Rect2(ground, Vector2.ZERO) if first else _view.expand(ground)
		first = false
	_view = _view.grow(MARGIN)
	_on = true
