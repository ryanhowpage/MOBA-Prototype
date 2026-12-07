class_name CameraRig
extends Camera3D
## Fixed-angle camera. Locked to the player by default (Y toggles; keys are
## the defaults, remappable in Settings > Key bindings).
## When unlocked, move the mouse to a screen edge to pan. Hold Space to
## center on your champion. Mouse wheel zooms (spectators: Ctrl+Shift+wheel
## zooms further, see key_pan).
## Left-click or drag on the minimap to look somewhere else: while locked the
## camera goes back to your champion when you let go; while unlocked it stays.
##
## Settings (F10) > Camera extras, each switchable (Display.camera_option):
## hold an ally camera key (Alt + 1-4) or an ally portrait to look at that
## ally; hold the alert key (Backspace) to look at the newest alert (AllyWatch);
## while channeling a teleport the camera previews the landing; and a locked
## camera glides back (GLIDE_TIME, off by default) after a long move or a look elsewhere
## instead of snapping. Looking works the same as the minimap: locked, the
## camera comes back when you let go; unlocked, it stays where it looked.

const BASE_OFFSET := Vector3(0, 17, 11)
const EDGE_PAN_MARGIN := 12.0
const EDGE_PAN_SPEED := 22.0

var follow = null
var locked := true
## Spectators (and replays): the spectate pan keys move the camera (WASD and
## the arrows by default, Settings > Key bindings > Spectator; a player's WASD
## is bound to other actions, so only spectators get it), and Ctrl+Shift+wheel
## zooms over the much wider SPECTATOR_ZOOM range.
var key_pan := false
var zoom := 1.0
## The mouse wheel's zoom range, and the spectators' Ctrl+Shift+wheel range.
const ZOOM_RANGE := Vector2(0.6, 1.5)
const SPECTATOR_ZOOM := Vector2(0.35, 2.4)
var _focus := Vector3.ZERO
## Seconds a locked camera takes to glide back to the champion.
const GLIDE_TIME := 0.3
## A followed champion moving this far in one frame (teleport, respawn,
## long jump) makes the camera glide instead of snap.
const JUMP_DISTANCE := 8.0
## The followed champion's allies, their trouble and the newest alert.
var watch: AllyWatch = null
## Ally whose portrait is held down (ui/ally_portraits.gd), or null.
var portrait_look = null
## Teleport landing being previewed, or null, and how long it stays.
var _preview = null
var _preview_left := 0.0
var _glide_left := 0.0
var _glide_from := Vector3.ZERO
var _last_follow_pos = null
## The camera looked somewhere else last frame (peek, ally, alert, preview).
var _looked_away := false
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
	watch = AllyWatch.new()
	watch.name = "AllyWatch"
	watch.champ = follow
	add_child(watch)
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var step := wheel_zoom_step(event)
		if step != 0:
			zoom = zoom_after(zoom, step, key_pan and event.ctrl_pressed and event.shift_pressed)
			return
	if not key_pan and Keybinds.pressed(event, "toggle_camera_lock"):
		locked = not locked


## -1 for a wheel notch in (up), 1 out (down), 0 for anything else. Some
## systems turn Shift+wheel into a sideways wheel, so with Shift held the
## sideways wheel counts too (left in, right out).
static func wheel_zoom_step(event: InputEventMouseButton) -> int:
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			return -1
		MOUSE_BUTTON_WHEEL_DOWN:
			return 1
		MOUSE_BUTTON_WHEEL_LEFT:
			return -1 if event.shift_pressed else 0
		MOUSE_BUTTON_WHEEL_RIGHT:
			return 1 if event.shift_pressed else 0
	return 0


## The zoom after one wheel notch (`step` -1 in, 1 out). `wide` (a spectator's
## Ctrl+Shift+wheel) steps 10% at a time over SPECTATOR_ZOOM; the plain wheel
## keeps to ZOOM_RANGE but never snaps a wide zoom back, it just steps from it.
static func zoom_after(current: float, step: int, wide: bool) -> float:
	if wide:
		return clampf(current * (1.1 if step > 0 else 1.0 / 1.1), SPECTATOR_ZOOM.x, SPECTATOR_ZOOM.y)
	var lo := minf(ZOOM_RANGE.x, current)
	var hi := maxf(ZOOM_RANGE.y, current)
	return clampf(current + 0.08 * step, lo, hi)


func _process(delta: float) -> void:
	var has_follow: bool = follow != null and is_instance_valid(follow)
	if watch != null:
		watch.champ = follow
	if _preview_left > 0.0:
		_preview_left -= delta
		if _preview_left <= 0.0:
			_preview = null
	if _peek != null:
		_look(_peek, has_follow)
		return
	var away = look_target()
	if away != null:
		_look(away, has_follow)
		return
	# Jumping between the map and the Relay gate arena takes the camera along.
	if has_follow and Game.in_arena(follow.global_position) != Game.in_arena(_focus):
		_focus = follow.global_position
		_glide_left = 0.0
		_looked_away = false
	# Space typed into a text box (the shop search) must not grab the camera.
	var typing := _typing()
	if has_follow and (locked or (not key_pan and Input.is_action_pressed("center_camera") and not typing)):
		var target: Vector3 = follow.global_position
		var jumped: bool = _last_follow_pos is Vector3 and Game.flat_dist(target, _last_follow_pos) > JUMP_DISTANCE
		if Display.camera_option("smooth_return") and (jumped or _looked_away) \
				and Game.flat_dist(_focus, target) > 0.5:
			_glide_from = _focus
			_glide_left = GLIDE_TIME
		elif not Display.camera_option("smooth_return"):
			_glide_left = 0.0
		if _glide_left > 0.0:
			_glide_left = maxf(_glide_left - delta, 0.0)
			var t := 1.0 - _glide_left / GLIDE_TIME
			_focus = _glide_from.lerp(target, 1.0 - pow(1.0 - t, 3.0))
		else:
			_focus = target
	elif not locked:
		_glide_left = 0.0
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
			pan.x += float(_held("spectate_pan_right")) - float(_held("spectate_pan_left"))
			pan.z += float(_held("spectate_pan_down")) - float(_held("spectate_pan_up"))
			pan = pan.limit_length(1.0)
		_focus += pan * EDGE_PAN_SPEED * delta
		_focus = Game.clamp_to_map(_focus)
	_looked_away = false
	if has_follow:
		_last_follow_pos = follow.global_position
	_apply()


## Looks at `p` this frame (minimap peek, ally, alert or landing preview).
func _look(p: Vector3, has_follow: bool) -> void:
	_focus = Game.clamp_to_map(p)
	_glide_left = 0.0
	_looked_away = true
	if has_follow:
		_last_follow_pos = follow.global_position
	_apply()


## True while a key bound to `action` is held (false for an unknown action).
static func _held(action: String) -> bool:
	return InputMap.has_action(action) and Input.is_action_pressed(action)


func _typing() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit


## Where the Settings > Camera extras want the camera this frame, or null:
## a held ally portrait or ally key, the held alert key, then a teleport
## landing preview.
func look_target():
	# A spectator camera reads only the Spectator keys, never the player's
	# ally / alert keys.
	if follow == null or not is_instance_valid(follow) or watch == null or key_pan:
		return null
	if portrait_look != null:
		if is_instance_valid(portrait_look) and (Display.camera_option("ally_portraits") or AllyPortraits.distress_call()):
			return portrait_look.global_position
		portrait_look = null
	var typing := _typing()
	if Display.camera_option("ally_keys") and not typing:
		for i in 4:
			if Input.is_action_pressed("camera_ally_%d" % (i + 1), true):
				var a = watch.ally(i)
				if a != null:
					return a.global_position
	if Display.camera_option("alert_key") and not typing and Input.is_action_pressed("camera_alert"):
		var p = watch.alert_point()
		if p != null:
			return p
	if _preview != null and Display.camera_option("travel_preview"):
		return _preview
	return null


## A teleport channel started (FxDirector "teleport_start"): if it is the
## followed champion's, show the landing at `p` for `seconds`.
func preview_travel(unit, p: Vector3, seconds: float) -> void:
	if unit == null or unit != follow:
		return
	_preview = p
	_preview_left = maxf(seconds, 0.0)


## The followed champion's teleport was canceled: stop previewing.
func end_travel_preview(unit = null) -> void:
	if unit != null and unit != follow:
		return
	_preview = null
	_preview_left = 0.0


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
## How far the mouse's ground point shifts per metre of height along the
## cursor ray (ground plane only): the ray crosses height h at
## mouse_ground_point() + mouse_ray_lean() * h. A click on a tall unit's head
## lands on the ground behind it, so picking follows the ray up its body
## (HoverOutline.pick_distance).
func mouse_ray_lean() -> Vector3:
	var dir := project_ray_normal(get_viewport().get_mouse_position())
	if dir.y > -0.05:
		return Vector3.ZERO
	return Vector3(dir.x / dir.y, 0.0, dir.z / dir.y)


func mouse_ground_point() -> Vector3:
	var m := get_viewport().get_mouse_position()
	var origin := project_ray_origin(m)
	var dir := project_ray_normal(m)
	if absf(dir.y) < 0.0001:
		return _focus
	var t := -origin.y / dir.y
	return origin + dir * t
