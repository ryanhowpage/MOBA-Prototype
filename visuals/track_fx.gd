class_name TrackFx
extends Node3D
## Leaves something standing every few meters behind a dash or a shot, only
## where the viewer can see it: a path through the fog stays hidden.

## Meters between drops.
var step := 1.0
## Called as drop(root, way, n): `root` stands on the deck where it passed and
## frees itself, `way` is the direction of travel, `n` counts up from 1.
var drop := Callable()
var life := 0.9
## The dashing unit it follows; null follows the shot it is a child of.
var unit: Node3D
var _team := -1
var _last := Vector3.INF
var _n := 0
var _t := 0.0
var _dashed := false
## The skin it is drawn in: a drop comes long after ToneKit has let go of it.
var _skin := SkinKit.painting


## Behind `u` until its dash ends.
static func dash(u, every: float, leave: Callable, lasts := 0.9) -> void:
	var w := TrackFx.new()
	w.step = every
	w.drop = leave
	w.life = lasts
	w.unit = u
	w._team = int(u.get("team"))
	AbilityFx.spawn_into_world(w, u.global_position)


## Behind the shot whose head `node` is.
static func shot(node: Node3D, every: float, leave: Callable, lasts := 0.9) -> void:
	var w := TrackFx.new()
	w.step = every
	w.drop = leave
	w.life = lasts
	node.add_child(w)


func _ready() -> void:
	var n := get_parent()
	while unit == null and n != null and not "team" in n:
		n = n.get_parent()
	if unit == null and n != null:
		_team = int(n.team)


func _process(delta: float) -> void:
	_t += delta
	if unit != null or _team < 0 and _t > 3.0:
		_dashed = _dashed or is_instance_valid(unit) and unit.get("dashing") == true
		if not is_instance_valid(unit) or not unit.is_inside_tree() or _t > 1.5 or AbilityFx.dash_over(unit, _t, _dashed):
			queue_free()
			return
		global_position = unit.global_position
	var here := Vector3(global_position.x, 0, global_position.z)
	if _last == Vector3.INF:
		_last = here
	var way := here - _last
	var far := way.length()
	if far < step:
		return
	way /= far
	# A fast one can cover more than one step in a frame.
	var count := mini(int(far / step), 6)
	for i in count:
		_n += 1
		_leave(_last + way * step * (i + 1), way)
	_last = here if count == 6 else _last + way * step * count


func _leave(at: Vector3, way: Vector3) -> void:
	if unit != null and not AbilityFx.viewer_sees(unit) or unit == null and not is_visible_in_tree():
		return
	if _team >= 0 and not Game.viewer_sees_landing(_team, at):
		return
	var root := AbilityFx.spawn_root(at, life)
	if root != null:
		var was := SkinKit.painting
		SkinKit.painting = _skin
		drop.call(root, way, _n)
		SkinKit.painting = was
