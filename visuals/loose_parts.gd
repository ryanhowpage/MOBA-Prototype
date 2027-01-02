class_name LooseParts
extends RefCounted
## Lets what hangs loose on a Voyager (capes, coats, scarves, straps, cables,
## antennas) swing with the body: it lags behind a start, a turn, a stop, a hop
## or a dash, swings past and settles. Model scripts give these parts their own
## sway, and this comes on top of it.
##
## Looks only, worked out from where the body is drawn, so offline matches,
## online matches, replays and menus show the same with nothing new on the wire.
## It turns pivots the models already have: no bones, no physics bodies.
##
## Each part is one weight on a spring at its far end. data/loose_parts.json
## lists them for every mesh (tools/loose_parts/bake.gd writes it).

const ROWS := "res://data/loose_parts.json"
## Kind -> how fast it swings (radians per second), how soon that dies down
## (1 is no swing at all), how much of the body's speed it keeps up with (the
## rest trails as if in wind), and the furthest it turns (radians): any way, and
## in toward the body.
const KINDS := {
	"cloth": [8.0, 0.4, 0.8, 0.55, 0.04],
	"panel": [9.0, 0.45, 0.85, 0.3, 0.01],
	"robe": [11.0, 0.5, 0.9, 0.14, 0.14],
	"strand": [9.0, 0.3, 0.75, 0.7, 0.06],
	"hang": [10.0, 0.2, 0.95, 0.55, 0.08],
	"whip": [24.0, 0.14, 1.0, 0.35, 0.35],
	"tail": [12.0, 0.45, 0.9, 0.3, 0.2],
}
## How much of the body's own moves (a step's bob, an arm's swing) a part feels.
## Model scripts sway their parts with the walk already, and all of it on top
## would have them slap against the body at every step. Runs, turns, stops and
## dashes count in full.
const OWN := 0.1
## A move this long in one frame is a jump, not a walk (meters).
const JUMP := 2.0
## Below this (meters, meters per second) a part hangs still.
const STILL := 0.0005
## The least (meters) the far end has to be off before the part is turned.
const SHOWS := 0.003
## A part whose drawn volume is below this share of its own (a body shrunk away
## in a recall) is put away: any swing would look huge on it.
const GONE := 1e-4
## Parts shorter than this (meters), such as name tags, swing in menus only: in
## a match they are a few pixels long.
const TINY := 0.22
## How far outside the picture a Voyager may stand and still be worked out.
const MARGIN := 3.0

## Off leaves the model scripts' own sway alone (speed checks, comparisons).
static var enabled := true
static var _rows := {}
## Kind -> [the frame time these are for, the four numbers of one step].
static var _steps := {}
static var _view_frame := -1
static var _view: Array[Plane] = []

var model: ChampionModel
var _parts: Array[Part] = []
## The nodes the parts hang on and everything between those and the model, each
## after its parent and after any loose part it hangs on, so every one is placed
## once a frame. `_chain_up` is each one's parent in the list (-1: the model).
var _chain: Array[Node3D] = []
var _chain_up: PackedInt32Array = []
var _placed: Array[Transform3D] = []
## Everything hangs where the model script put it.
var _rest := true


class Part:
	var node: Node3D
	var kind := ""
	## The node it hangs on, as its place in `_chain`.
	var up := -1
	## Too short to see swing from a match's camera.
	var tiny := false
	## The far end and the way out from the body, in the pivot's own space.
	var tip := Vector3.ZERO
	var out := Vector3.ZERO
	var long := 0.0
	## The far end from the pivot as it is turned at rest: the model script's
	## own sway is no push.
	var reach := Vector3.ZERO
	## Where the far end was held (world), how fast that moved, and how far
	## and how fast the far end is off it.
	var at := Vector3.INF
	## The same place in the model's own space.
	var own := Vector3.ZERO
	var pace := Vector3.ZERO
	var off := Vector3.ZERO
	var speed := Vector3.ZERO
	var base := Transform3D.IDENTITY
	## The angles the model script gave it, as it wrote them.
	var turn := Vector3.ZERO
	var written := Transform3D.IDENTITY
	var worn := false


## The loose parts of `m` in the mesh it wears now, or null if it has none.
static func attach(m: ChampionModel) -> LooseParts:
	if m.sculpted == null:
		return null
	if _rows.is_empty():
		_rows = JSON.parse_string(FileAccess.get_file_as_string(ROWS))
	var rows: Array = _rows.get(VoyagerSkins.mesh_of(m.voyager_id, m.skin_id, m.form), [])
	var l := LooseParts.new()
	l.model = m
	for r in rows:
		var n := pivot(m, r[0])
		if n == null or not m.is_ancestor_of(n):
			continue
		var p := Part.new()
		p.node = n
		p.kind = r[1]
		p.tip = Vector3(r[2], r[3], r[4])
		p.out = Vector3(r[5], r[6], r[7])
		p.long = p.tip.length()
		p.reach = n.basis.orthonormalized() * p.tip
		p.up = l._link(n.get_parent())
		p.tiny = p.long < TINY
		l._parts.append(p)
	l._placed.resize(l._chain.size())
	return l if not l._parts.is_empty() else null


## Where `n` is in `_chain`, put there with its parents if it is new.
func _link(n: Node) -> int:
	if n == model:
		return -1
	var at := _chain.find(n)
	if at < 0:
		var up := _link(n.get_parent())
		at = _chain.size()
		_chain.append(n as Node3D)
		_chain_up.append(up)
	return at


## The pivot a row names: a variable of the model script, or "name/2" in a list.
static func pivot(m: ChampionModel, called: String) -> Node3D:
	var v = m.get(called.get_slice("/", 0))
	if v is Array:
		var i := int(called.get_slice("/", 1))
		v = v[i] if i < v.size() else null
	return v as Node3D


## Puts every part back where the model script left it. ChampionModel calls
## this before anything else touches the pose.
func undo() -> void:
	for p in _parts:
		if p.worn:
			p.worn = false
			if p.node.transform == p.written:
				p.node.transform = p.base
				# A pivot turned past a right angle would read its own turn back as
				# another set of angles, and a script that sets one of them flips it.
				if not p.node.rotation.is_equal_approx(p.turn):
					p.node.rotation = p.turn


## Hangs everything still at once.
func clear() -> void:
	if _rest:
		return
	_rest = true
	for p in _parts:
		p.at = Vector3.INF
		p.pace = Vector3.ZERO
		p.off = Vector3.ZERO
		p.speed = Vector3.ZERO


## A copy swings as `o`, the Voyager it was made of, does: hanging still on the
## run would give it away.
func take_after(o: LooseParts) -> void:
	if o == null or o._parts.size() != _parts.size():
		return
	_rest = o._rest
	for i in _parts.size():
		var p := _parts[i]
		var q := o._parts[i]
		p.pace = q.pace
		p.off = q.off
		p.speed = q.speed
		p.at = Vector3.INF


## One frame, after the model is posed. `delta` is real time, never the slowed
## clock of an ultimate's impact.
func swing(delta: float) -> void:
	if not enabled or not Display.effect("loose_parts") or not _seen():
		clear()
		return
	_rest = false
	# They come to rest as a falling body does.
	var share := 1.0 - ChampionModel.ease01(model.death_t / 0.35) if model.dying else 1.0
	var root := model.global_transform
	var near := model.close_view
	var back := root.affine_inverse()
	var placed := 0
	for p in _parts:
		if p.tiny and not near:
			continue
		while placed <= p.up:
			var up := _chain_up[placed]
			_placed[placed] = (root if up < 0 else _placed[up]) * _chain[placed].transform
			placed += 1
		var hold := root if p.up < 0 else _placed[p.up]
		var n := p.node
		var was := n.transform
		var kind: Array = KINDS[p.kind]
		if delta > 0.0:
			var at := hold * (was.origin + p.reach)
			var own := back * at
			_step(p, at, root.basis * ((own - p.own) * (1.0 - OWN)), kind, delta)
			p.own = own
		var off := p.off
		if share <= 0.0 or off.length_squared() < SHOWS * SHOWS:
			continue
		var frame := hold.basis * was.basis
		if absf(frame.determinant()) < GONE:
			continue  # Put away by its scale.
		# Less the bit that doesn't show, or the part would jump by it.
		off = frame.inverse() * off * (1.0 - SHOWS / off.length())
		# Cloth may fly out, but not into the body.
		var inward := -off.dot(p.out)
		if inward > 0.0:
			var most: float = kind[4] * p.long
			off += p.out * (inward - most * tanh(inward / most))
		var axis := p.tip.cross(off) / (p.long * p.long)
		var angle := axis.length()
		if angle < 0.001:
			continue
		p.base = was
		p.turn = n.rotation
		was.basis = was.basis * Basis(axis / angle, kind[3] * tanh(angle / kind[3]) * share)
		n.transform = was
		p.written = was
		p.worn = true


## Moves the far end of `p`, now held at `at`, on by `delta`. `spared` is the
## share of the way there that it doesn't feel (OWN). The exact motion
## of a spring, so it looks the same at any frame rate and can't run away.
func _step(p: Part, at: Vector3, spared: Vector3, kind: Array, delta: float) -> void:
	if p.at == Vector3.INF:
		# Fresh, or just taken over from another body (take_after).
		p.at = at
		return
	if at.distance_squared_to(p.at) > JUMP * JUMP:
		p.at = at
		p.pace = Vector3.ZERO
		p.off = Vector3.ZERO
		p.speed = Vector3.ZERO
		return
	var pace := (at - p.at - spared) / delta
	p.at = at
	p.speed -= pace - p.pace
	p.pace = pace
	if p.off.length_squared() < STILL * STILL and p.speed.length_squared() < STILL * STILL and pace == Vector3.ZERO:
		p.off = Vector3.ZERO
		p.speed = Vector3.ZERO
		return
	var s: Array = _steps.get(p.kind, [-1.0])
	if s[0] != delta:
		var w: float = kind[0]
		var z: float = kind[1]
		var d := w * sqrt(1.0 - z * z)
		var left := exp(-z * w * delta)
		var c := cos(d * delta) * left
		var n := sin(d * delta) * left / d
		s = [delta, c + z * w * n, n, -w * w * n, c - z * w * n, -2.0 * z * (1.0 - kind[2]) / w]
		_steps[p.kind] = s
	# Where it would trail at this speed for good.
	var trail: Vector3 = pace * s[5]
	var from := p.off - trail
	p.off = trail + from * s[1] + p.speed * s[2]
	p.speed = from * s[3] + p.speed * s[4]


## Whether the Voyager may be in the picture. Only the main window is checked:
## a menu's own little scene always shows its model.
func _seen() -> bool:
	if not model.is_visible_in_tree():
		return false
	var port := model.get_viewport()
	if port != model.get_tree().root:
		return true
	if _view_frame != Engine.get_process_frames():
		_view_frame = Engine.get_process_frames()
		var cam := port.get_camera_3d()
		_view = cam.get_frustum() if cam != null else ([] as Array[Plane])
	var at := model.global_position
	for side in _view:
		if side.distance_to(at) > MARGIN:
			return false
	return true
