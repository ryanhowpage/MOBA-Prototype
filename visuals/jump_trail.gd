class_name JumpTrail
extends Node
## Remembers where a Voyager stood a frame ago, so Jump Drive can draw the spot
## it left: the cast's event comes after the jump and only names where it
## landed. FxDirector puts one on every Voyager. Presentation only.

var _was := Vector3.INF


func _process(_delta: float) -> void:
	_was = get_parent().global_position


## Where `u` was just before it jumped to `to` (its own place when that isn't
## known). Online, a puppet's event can arrive before its body has moved.
static func left_from(u, to: Vector3) -> Vector3:
	var here: Vector3 = u.global_position
	var t = u.get_node_or_null("JumpTrail")
	if Vector2(here.x - to.x, here.z - to.z).length() < 0.5 and t != null and t._was != Vector3.INF:
		here = t._was
	return Vector3(here.x, 0.0, here.z)
