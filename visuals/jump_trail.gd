class_name JumpTrail
extends Node
## Remembers where a Voyager stood a frame ago, so Jump Drive can draw the spot
## it left: the cast's event comes after the jump and only names where it
## landed. FxDirector puts one on every Voyager. Presentation only.

var _was := Vector3.INF


func _process(_delta: float) -> void:
	var u := get_parent()
	_was = u.global_position if AbilityFx.viewer_sees(u) else Vector3.INF


## A gone and a reappearance can arrive between two process frames.
func forget() -> void:
	_was = Vector3.INF


## Use the landing itself when the departure is unknown, suppressing the streak.
## `_was` is only kept while `u` was in sight, so a jump into fog still closes
## the gate it left from.
static func left_from(u, to: Vector3) -> Vector3:
	var here: Vector3 = u.global_position
	var t = u.get_node_or_null("JumpTrail")
	if t == null or t._was == Vector3.INF:
		return to
	if Game.flat_dist(here, to) < 0.5:
		here = t._was
	return Vector3(here.x, 0.0, here.z)
