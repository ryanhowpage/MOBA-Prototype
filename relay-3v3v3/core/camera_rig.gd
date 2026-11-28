class_name CameraRig
extends Camera3D
## Fixed-angle camera. Locked to the player by default (Y toggles).
## When unlocked, move the mouse to a screen edge to pan. Hold Space to
## centre on your champion. Mouse wheel zooms.

const BASE_OFFSET := Vector3(0, 17, 11)
const EDGE_PAN_MARGIN := 12.0
const EDGE_PAN_SPEED := 22.0

var follow = null
var locked := true
var zoom := 1.0
var _focus := Vector3.ZERO


func _ready() -> void:
	fov = 50.0
	# Update after the units have moved this frame, so following never lags a frame behind.
	process_priority = 100
	current = true
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom - 0.08, 0.6, 1.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom + 0.08, 0.6, 1.5)
	elif event.is_action_pressed("toggle_camera_lock"):
		locked = not locked


func _process(delta: float) -> void:
	var has_follow: bool = follow != null and is_instance_valid(follow)
	# Jumping between the map and the Relay gate arena takes the camera along.
	if has_follow and Game.in_arena(follow.global_position) != Game.in_arena(_focus):
		_focus = follow.global_position
	if has_follow and (locked or Input.is_action_pressed("center_camera")):
		_focus = follow.global_position
	elif not locked:
		var vp := get_viewport()
		var m := vp.get_mouse_position()
		var vsize := vp.get_visible_rect().size
		var pan := Vector3.ZERO
		if m.x <= EDGE_PAN_MARGIN:
			pan.x -= 1.0
		elif m.x >= vsize.x - EDGE_PAN_MARGIN:
			pan.x += 1.0
		if m.y <= EDGE_PAN_MARGIN:
			pan.z -= 1.0
		elif m.y >= vsize.y - EDGE_PAN_MARGIN:
			pan.z += 1.0
		_focus += pan * EDGE_PAN_SPEED * delta
		_focus = Game.clamp_to_map(_focus)
	_apply()


func _apply() -> void:
	position = _focus + BASE_OFFSET * zoom
	look_at_from_position(position, _focus, Vector3.UP)


## Point on the ground (y = 0) under the mouse cursor.
func mouse_ground_point() -> Vector3:
	var m := get_viewport().get_mouse_position()
	var origin := project_ray_origin(m)
	var dir := project_ray_normal(m)
	if absf(dir.y) < 0.0001:
		return _focus
	var t := -origin.y / dir.y
	return origin + dir * t
