class_name PathFx
extends Node3D
## What a shot or a dash leaves behind it: every `step` meters it asks `draw`
## to put something on the deck there. It only draws where the viewer can see,
## so it never gives away a path through the fog or a hidden unit.

var step := 0.8
## draw(root, way, n): `root` stands on the deck in the middle of the last
## step, `way` is that step and `n` counts them.
var draw := Callable()
var _skin := SkinKit.painting
## How long each spot lasts.
var life := 0.8
## A dashing unit to follow until it stops, or null to ride on the parent.
var unit = null
## Set for a dash, because a freed unit reads as null.
var _follows := false
var _team := -1
var _last := Vector3.INF
var _n := 0
var _dash_watch := AbilityFx.DashWatch.new()
var _t := 0.0


## Rides on `shot_head` (somewhere under the shot).
static func behind(shot_head: Node3D, meters: float, how: Callable, secs := 0.8) -> void:
	var w := PathFx.new()
	w.step = meters
	w.draw = how
	w.life = secs
	shot_head.add_child(w)


## Follows `u` for as long as it dashes.
static func dash(u, meters: float, how: Callable, secs := 0.8) -> void:
	var w := PathFx.new()
	w.step = meters
	w.draw = how
	w.life = secs
	w.unit = u
	w._follows = true
	AbilityFx.spawn_into_world(w, u.global_position)


func _ready() -> void:
	var n := get_parent()
	while not _follows and n != null and not "team" in n:
		n = n.get_parent()
	if not _follows and n != null:
		_team = n.team


func _process(delta: float) -> void:
	_t += delta
	if _follows:
		if not AbilityFx._ok(unit) or _t > 1.5 or (_dash_watch.over(unit, _t)):
			queue_free()
			return
		global_position = unit.global_position
	var here := Vector3(global_position.x, 0, global_position.z)
	if _last == Vector3.INF:
		_last = here
	var way := here - _last
	if way.length() < step:
		return
	_last = here
	_n += 1
	var spot := here - way * 0.5
	if _follows:
		if not AbilityFx.viewer_sees(unit):
			return
	elif not is_visible_in_tree() or (_team >= 0 and not Game.viewer_sees_landing(_team, spot)):
		return
	var root := AbilityFx.spawn_root(spot, life)
	if root != null:
		SkinKit.draw_with(_skin, draw, [root, way, _n])
