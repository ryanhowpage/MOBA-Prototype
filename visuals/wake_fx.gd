class_name WakeFx
extends Node3D
## What a dash (or a shot) leads with and leaves behind. Like every trail it
## never draws where the viewer can't see, so it gives nobody away in the fog.

const MAX_TIME := 1.5

## Who leaves it, how many meters apart, and what: drop(root, way, n), where
## `root` stands on the deck at that spot, `way` is the direction of travel and
## `n` counts up from 0.
var mover: Node3D
var step := 0.8
var drop: Callable
var _skin := SkinKit.painting
## How long each piece's root lives.
var life := 1.0
var team := -1
var _dash := false
var _last := Vector3.INF
var _n := 0
var _dash_watch := AbilityFx.DashWatch.new()
var _t := 0.0


## Drops something every `step` meters while `u` dashes.
static func behind(u, step_m: float, what: Callable, secs := 1.0) -> WakeFx:
	var w := WakeFx.new()
	w.mover = u
	w._dash = true
	w.step = step_m
	w.drop = what
	w.life = secs
	w.team = int(u.team)
	return w if AbilityFx.spawn_into_world(w, Vector3(u.global_position.x, 0.0, u.global_position.z)) else null


## The same behind a shot, from its head() node: it stops when the head does.
static func after(head: Node3D, step_m: float, what: Callable, secs := 1.0) -> WakeFx:
	var w := WakeFx.new()
	w.step = step_m
	w.drop = what
	w.life = secs
	head.add_child(w)
	return w


func _ready() -> void:
	if not _dash:
		var n := get_parent()
		while n != null and not "team" in n:
			n = n.get_parent()
		if n != null:
			team = int(n.team)


func _process(delta: float) -> void:
	_t += delta
	if _dash and (not AbilityFx._ok(mover) or _t > MAX_TIME or (_dash_watch.over(mover, _t))):
		queue_free()
		return
	var from := mover.global_position if _dash else global_position
	var here := Vector3(from.x, 0.0, from.z)
	if _last == Vector3.INF:
		_last = here
	var way := here - _last
	var far := way.length()
	if far < step:
		return
	way /= far
	# A fast dash can cover several steps in one frame. A jump is not a dash.
	var count := int(far / step) if far < 6.0 else 0
	for i in count:
		_put(_last + way * step * (i + 0.5), way)
	_last = here if count == 0 else _last + way * step * count


func _put(at: Vector3, way: Vector3) -> void:
	_n += 1
	if not (AbilityFx.viewer_sees(mover) if _dash else is_visible_in_tree()):
		return
	if team >= 0 and not Game.viewer_sees_landing(team, at):
		return
	var root := AbilityFx.spawn_root(at, life)
	if root != null:
		SkinKit.draw_with(_skin, drop, [root, way, _n - 1])


## A node that rides `height` above `u` while it dashes, with +Z pointing the
## way it goes, for what the dash leads with. Null without a world.
static func lead(u, height := 0.0) -> Node3D:
	var f := Lead.new()
	f.target = u
	f.offset = Vector3(0, height, 0)
	f.until_not_dashing = true
	f.max_time = MAX_TIME
	f.linger = 0.6
	f.face_motion = true
	f.visible = AbilityFx.viewer_sees(u)
	return f if AbilityFx.spawn_into_world(f, u.global_position + f.offset) else null


class Lead extends AbilityFx.Follow:
	var _seen := true

	func _process(delta: float) -> void:
		super(delta)
		if _done:
			return
		var seen := AbilityFx.viewer_sees(target)
		visible = seen
		if seen == _seen:
			return
		_seen = seen
		# Sparks stay where they were thrown, so none may be thrown while the
		# viewer can't see: they would show the hidden part of the path later.
		for p: CPUParticles3D in find_children("*", "CPUParticles3D", true, false):
			if not p.one_shot:
				p.emitting = seen
				if seen:
					p.restart()
