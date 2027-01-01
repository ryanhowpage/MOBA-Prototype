class_name StructureAnim
extends Node
## Base of the animators that pose structures, objectives, summons and shared
## gear (BaseAnim, ObjectiveAnim, TrussAnim, WalkerAnim, GearAnim). One lives
## as a child of the model it moves, named "Anim". Presentation only: it
## reads its host (the unit or objective the model hangs on) and never changes
## it, and it does nothing on a dedicated server.
##
## A subclass fills in _pose(), which runs once per frame while the model can
## be seen. It places every pivot from scratch with pose(), measured from the
## pivot's rest transform, using:
##   t             seconds the model has existed (random start, so two of a
##                 kind never move in step)
##   level(..)     a value that eases to a target (open or shut, on or off)
##   turn(..)      an angle that grows at a rate, without jumps when it changes
##   play(..)      starts a one-off move; progress(..) runs 0 to 1 while it
##                 plays and stays at 1 afterwards
##   flinch        1 when the host has just lost health, falling to 0
##   speed         how fast the host moves over the ground (m/s)
## Pivots are looked up by path once and may be missing.

## Seconds a flinch takes to fade.
const FLINCH_TIME := 0.35

## Which model this is; each subclass lists its own.
var kind := ""
var t := randf() * 10.0
var flinch := 0.0
var speed := 0.0

var _dt := 0.0
var _parts := {}       ## Path -> Node3D or null.
var _rest := {}        ## Path -> Transform3D at rest.
var _levels := {}
var _turns := {}
var _moves := {}       ## Name -> [seconds played, seconds it takes].
var _hp := -1.0
## Seconds it rested out of the camera's view (Offstage).
var _missed := 0.0
## The part of this step that catches up on such a rest, or 0.
var _late := 0.0
var _last_pos = null   ## Vector3 of the model last frame, or null.


## Puts this animator on `model`, whose pivots must be in place and at rest.
func join(model: Node3D, called: String) -> void:
	name = "Anim"
	kind = called
	model.add_child(self)


## The animator on `model`, or null.
static func on(model) -> StructureAnim:
	if model == null or not is_instance_valid(model):
		return null
	return model.get_node_or_null("Anim") as StructureAnim


func _ready() -> void:
	set_process(Game.presentation)


func _process(delta: float) -> void:
	var model := get_parent() as Node3D
	if model == null or not model.is_visible_in_tree():
		_last_pos = null
		return
	if Offstage.away(model.global_position) and Offstage.in_match(self) or Offstage.skips_turn(self):
		_missed += delta
		return
	if _missed > FLINCH_TIME:
		# A hit nobody saw is over by now.
		var h = host()
		if h is Unit:
			_hp = h.hp
	_late = _missed
	_missed = 0.0
	step(delta + _late)
	_late = 0.0


## One frame of `delta` seconds (tests and the film tool call it too).
func step(delta: float) -> void:
	_dt = delta
	t += delta
	for m in _moves.values():
		m[0] = minf(m[0] + delta, m[1])
	flinch = maxf(0.0, flinch - delta / FLINCH_TIME)
	var h = host()
	if h is Unit:
		if _hp >= 0.0 and h.hp < _hp - 0.5:
			flinch = 1.0
		_hp = h.hp
	var model := get_parent() as Node3D
	if model.is_inside_tree():
		var at := model.global_position
		if _last_pos != null and delta > 0.0:
			speed = lerpf(speed, Game.flat_dist(at, _last_pos) / delta, 1.0 - exp(-14.0 * delta))
		_last_pos = at
	_pose()


## What the model hangs on: a Unit, a CaptureReactor, an effect's root.
func host() -> Node:
	return get_parent().get_parent()


func _pose() -> void:
	pass


## The pivot at `path` under the model, or null.
func part(path: String) -> Node3D:
	if not _parts.has(path):
		var n := get_parent().get_node_or_null(path) as Node3D
		_parts[path] = n
		_rest[path] = n.transform if n != null else Transform3D.IDENTITY
	return _parts[path] if is_instance_valid(_parts[path]) else null


## Places the pivot at `path`: turned by `rot` (radians), moved by `move` (m)
## and sized by `size`, all along its own axes at rest.
func pose(path: String, rot := Vector3.ZERO, move := Vector3.ZERO, size := Vector3.ONE) -> void:
	var n = _parts.get(path)
	if n == null:
		n = part(path)
		if n == null:
			return
	elif not is_instance_valid(n):
		return
	var basis := Basis.from_euler(rot)
	if size != Vector3.ONE:
		basis *= Basis.from_scale(size)
	n.transform = (_rest[path] as Transform3D) * Transform3D(basis, move)


## The eased value `called`, on its way to `target`. It starts at `start`
## and takes `secs` to cross from 0 to 1.
func level(called: String, target: float, secs: float, start := 0.0) -> float:
	var v: float = move_toward(_levels.get(called, start), target, _dt / maxf(secs, 0.001))
	_levels[called] = v
	return v


## The angle `called`, turning at `rate` rad/s.
func turn(called: String, rate: float) -> float:
	_turns[called] = fposmod(_turns.get(called, t) + rate * _dt, TAU * 100.0)
	return _turns[called]


## Starts the one-off move `called`, `secs` long. If _pose() only notices the
## reason after a rest, the move is that far along already, or over. If the
## move starts during a rest, the seconds rested before it don't count.
func play(called: String, secs: float) -> void:
	_moves[called] = [minf(_late, secs) - _missed, secs]


## How far the move `called` has come, 0 to 1 (1 when it isn't playing).
func progress(called: String) -> float:
	return _moves[called][0] / _moves[called][1] if _moves.has(called) else 1.0


## A quick out-and-back over the move `called`: 0, up to 1 at `peak`, then 0.
func pulse(called: String, peak := 0.2) -> float:
	var p := progress(called)
	return smoothstep(0.0, peak, p) * (1.0 - smoothstep(peak, 1.0, p))


## Slow in, slow out, for a value from 0 to 1.
static func ease_in_out(v: float) -> float:
	return smoothstep(0.0, 1.0, v)
