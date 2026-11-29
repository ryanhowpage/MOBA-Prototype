class_name CameraRig
extends Camera3D
## Fixed-angle camera. Locked to the player by default (Y toggles; keys are
## the defaults, remappable in Settings > Key bindings).
## When unlocked, move the mouse to a screen edge to pan. Hold Space to
## center on your champion. Mouse wheel zooms.
## Left-click or drag on the minimap to look somewhere else: while locked the
## camera goes back to your champion when you let go; while unlocked it stays.

const BASE_OFFSET := Vector3(0, 17, 11)
const EDGE_PAN_MARGIN := 12.0
const EDGE_PAN_SPEED := 22.0

var follow = null
var locked := true
## Spectators: the arrow keys and WASD pan too (a player's WASD may be bound
## to other actions, so only spectators get it).
var key_pan := false
var zoom := 1.0
var _focus := Vector3.ZERO
## Moves the camera to look at ground point `p` (spectator camera jumps).
func look_at_point(p: Vector3) -> void:
	_focus = Game.clamp_to_map(p)
	_apply()


## Ground point the minimap is holding the camera on (left button down), or null.
var _peek = null


func _ready() -> void:
	fov = 50.0
	# Update after the units have moved this frame, so following never lags a frame behind.
	process_priority = 100
	current = true
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoom = clampf(zoom - 0.08, 0.6, 1.5)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom = clampf(zoom + 0.08, 0.6, 1.5)
	elif Keybinds.pressed(event, "toggle_camera_lock"):
		locked = not locked


func _process(delta: float) -> void:
	var has_follow: bool = follow != null and is_instance_valid(follow)
	if _peek != null:
		_focus = _peek
		_apply()
		return
	# Jumping between the map and the Relay gate arena takes the camera along.
	if has_follow and Game.in_arena(follow.global_position) != Game.in_arena(_focus):
		_focus = follow.global_position
	# Space typed into a text box (the shop search) must not grab the camera.
	var typing := get_viewport().gui_get_focus_owner() is LineEdit
	if has_follow and (locked or (Input.is_action_pressed("center_camera") and not typing)):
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
		if key_pan and not typing:
			pan.x += float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) \
				- float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
			pan.z += float(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)) \
				- float(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W))
			pan = pan.limit_length(1.0)
		_focus += pan * EDGE_PAN_SPEED * delta
		_focus = Game.clamp_to_map(_focus)
	_apply()


func _apply() -> void:
	position = _focus + BASE_OFFSET * zoom
	look_at_from_position(position, _focus, Vector3.UP)


## Minimap left-click / drag: look at ground point `p` until end_peek().
func peek_at(p: Vector3) -> void:
	_peek = Game.clamp_to_map(p)


## Minimap button released. Unlocked, the camera stays where it was looking;
## locked, it goes back to following the champion on the next frame.
func end_peek() -> void:
	_peek = null


## Point on the ground (y = 0) under the mouse cursor.
func mouse_ground_point() -> Vector3:
	var m := get_viewport().get_mouse_position()
	var origin := project_ray_origin(m)
	var dir := project_ray_normal(m)
	if absf(dir.y) < 0.0001:
		return _focus
	var t := -origin.y / dir.y
	return origin + dir * t
