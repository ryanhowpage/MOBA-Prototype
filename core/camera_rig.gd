class_name CameraRig
extends Camera3D
## Fixed-angle camera. Locked to the player by default (Y toggles; keys are
## the defaults, remappable in Settings > Key bindings).
## When unlocked, move the mouse to a screen edge to pan (Settings > Gameplay >
## Camera > Edge Pan Speed). The arrow keys and a middle-button drag pan too
## (Camera keys in Settings > Key bindings); while locked they look away the
## way the minimap does and the camera comes back when let go. Hold Space to
## center on your champion. Mouse wheel zooms (spectators: Ctrl+Shift+wheel
## zooms further, see key_pan).
## Left-click or drag on the minimap to look somewhere else: while locked the
## camera goes back to your champion when you let go; while unlocked it stays.
## When you respawn, an unlocked camera jumps to your champion once and stays
## unlocked (if you are holding a look somewhere else, as soon as you let go).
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
## Whether the mouse at the edge of the screen moves the camera.
var edge_pan := true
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
## The followed champion was dead last frame.
var _was_dead := false
## They respawned: an unlocked camera still has to jump to them.
var _respawn_snap := false
## Locked camera held away by the pan keys or a drag, or null.
var _pan_look = null
## Mouse position at the last frame of a camera drag (middle button), or null.
var _drag_last = null
## Seconds this camera has run, and when an ultimate of yours last hit and last
## kicked it on that clock (visuals/ult_impact.gd).
var clock := 0.0
var hit_at := -INF
var impact_at := -INF
## A kick swings out at once and settles in about this long (seconds).
const KICK_TIME := 0.3
## Kicks and shakes together never move the picture further than this (meters).
const SWAY_MAX := 0.35
## How often a shake changes direction (seconds).
const SHAKE_STEP := 0.045
var _kick := Vector2.ZERO
var _kick_t := KICK_TIME
var _shake := 0.0
var _shake_time := 0.0
var _shake_left := 0.0
var _shake_next := 0.0
var _shake_from := Vector2.ZERO
var _shake_to := Vector2.ZERO
## Moves the camera to look at ground point `p` (spectator camera jumps).
func look_at_point(p: Vector3) -> void:
	_focus = Game.clamp_to_map(p)
	_apply()


func looking_at() -> Vector3:
	return _focus


## Moves the camera as if the ground were pulled by `m` (meters).
func drag_by(m: Vector2) -> void:
	look_at_point(_focus - Vector3(m.x, 0.0, m.y))


## Puts ground point `p` at screen point `spot`, at zoom `z` (Top Plays, which
## show in one part of the screen).
func frame(p: Vector3, spot: Vector2, z: float) -> void:
	zoom = z
	_focus = p
	_apply()
	# The camera's angle never changes, so moving it moves the picture as much.
	_focus += p - _ground_at(spot)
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


func _replay_controls_active() -> bool:
	return key_pan and get_tree().has_group(&"referee_match_replay")


func _unhandled_input(event: InputEvent) -> void:
	if _replay_controls_active():
		return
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


## Knocks the camera once so that the picture jumps by `push` (meters, right and
## up) and settles. Looks only: the mouse keeps aiming where it did.
func kick(push: Vector2) -> void:
	_kick = push
	_kick_t = 0.0


## Makes the kick that is playing `by` times as big.
func grow_kick(by: float) -> void:
	_kick *= by


## Shakes the camera by up to `strength` meters, fading over `secs`.
func shake(strength: float, secs: float) -> void:
	if strength >= _shake * _shake_left / maxf(_shake_time, 0.001):
		_shake = strength
		_shake_time = secs
		_shake_left = secs


func _sway(delta: float) -> void:
	clock += delta
	if _kick_t >= KICK_TIME and _shake_left <= 0.0:
		if h_offset != 0.0 or v_offset != 0.0:
			h_offset = 0.0
			v_offset = 0.0
		return
	var at := Vector2.ZERO
	if _kick_t < KICK_TIME:
		var t := _kick_t / KICK_TIME
		at -= _kick * (1.0 - t) * (1.0 - t) * cos(t * TAU * 0.75)
		_kick_t += delta
	if _shake_left > 0.0:
		_shake_next -= delta
		if _shake_next <= 0.0:
			_shake_next = SHAKE_STEP
			_shake_from = _shake_to
			_shake_to = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
		at += _shake_to.lerp(_shake_from, _shake_next / SHAKE_STEP) * _shake * _shake_left / _shake_time
		_shake_left -= delta
	at = at.limit_length(SWAY_MAX)
	h_offset = at.x
	v_offset = at.y


## Where the ray through screen point `m` starts, as if no kick or shake were
## moving the picture. Everything that aims with the mouse uses this, so an
## impact never moves an order.
func steady_ray(m: Vector2) -> Vector3:
	return project_ray_origin(m) - global_basis.x * h_offset - global_basis.y * v_offset


func _process(delta: float) -> void:
	_sway(delta)
	var has_follow: bool = follow != null and is_instance_valid(follow)
	if watch != null:
		watch.champ = follow
	if _preview_left > 0.0:
		_preview_left -= delta
		if _preview_left <= 0.0:
			_preview = null
	_note_respawn(has_follow)
	if _peek != null:
		_look(_peek, has_follow)
		return
	var shift = _player_pan(delta)
	if locked and has_follow and not key_pan:
		if shift != null:
			if _pan_look == null:
				_pan_look = _focus
			_pan_look = Game.clamp_to_map(_pan_look + shift)
		elif not _panning():
			_pan_look = null
		if _pan_look != null:
			_look(_pan_look, has_follow)
			return
	else:
		_pan_look = null
	var away = look_target()
	if away != null:
		_look(away, has_follow)
		return
	if _respawn_snap:
		_respawn_snap = false
		if not locked:
			_focus = follow.global_position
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
	elif not locked and not _replay_controls_active():
		_glide_left = 0.0
		var vp := get_viewport()
		var m := vp.get_mouse_position()
		var vsize := vp.get_visible_rect().size
		var pan := Vector3.ZERO
		if not edge_pan:
			pass
		elif m.x <= EDGE_PAN_MARGIN:
			pan.x -= 1.0
		elif m.x >= vsize.x - EDGE_PAN_MARGIN:
			pan.x += 1.0
		if not edge_pan:
			pass
		elif m.y <= EDGE_PAN_MARGIN:
			pan.z -= 1.0
		elif m.y >= vsize.y - EDGE_PAN_MARGIN:
			pan.z += 1.0
		if key_pan and not typing:
			pan.x += float(_held("spectate_pan_right")) - float(_held("spectate_pan_left"))
			pan.z += float(_held("spectate_pan_down")) - float(_held("spectate_pan_up"))
			pan = pan.limit_length(1.0)
		var speed := EDGE_PAN_SPEED * (1.0 if key_pan else Display.edge_pan_speed)
		_focus += pan * speed * delta
		if shift != null:
			_focus += shift
		_focus = Game.clamp_to_map(_focus)
	_looked_away = false
	if has_follow:
		_last_follow_pos = follow.global_position
	_apply()


## Sets _respawn_snap on the frame the player's champion comes back to life.
## Spectators keep their camera where they put it.
func _note_respawn(has_follow: bool) -> void:
	if not has_follow or key_pan:
		_was_dead = false
		_respawn_snap = false
		return
	var dead: bool = not follow.alive
	if dead:
		_respawn_snap = false
	elif _was_dead:
		_respawn_snap = true
	_was_dead = dead


## A player's (not a spectator's) arrow-key and middle-drag pan this frame,
## as a ground offset, or null when neither is in use.
func _player_pan(delta: float):
	if key_pan or _replay_controls_active():
		_drag_last = null
		return null
	var out := Vector3.ZERO
	var used := false
	if not _typing():
		var keys := Vector3(float(_held("camera_pan_right")) - float(_held("camera_pan_left")), 0.0,
			float(_held("camera_pan_down")) - float(_held("camera_pan_up")))
		if keys != Vector3.ZERO:
			out += keys.limit_length(1.0) * EDGE_PAN_SPEED * Display.edge_pan_speed * delta
			used = true
	var m := get_viewport().get_mouse_position()
	if _dragging():
		if _drag_last is Vector2 and m != _drag_last:
			# The ground under the cursor stays under it (grab and drag).
			out += _ground_at(_drag_last) - _ground_at(m)
		_drag_last = m
		used = true
	else:
		_drag_last = null
	return out if used else null


func _dragging() -> bool:
	if not _held("camera_drag"):
		return false
	if not _typing():
		return true
	# Keep mouse drag available when a letter is also bound.
	for event in InputMap.action_get_events("camera_drag"):
		if event is InputEventMouseButton and Input.is_mouse_button_pressed(event.button_index):
			return true
	return false


## True while a pan key or the drag button is held.
func _panning() -> bool:
	if _dragging():
		return true
	for d in ["up", "down", "left", "right"]:
		if _held("camera_pan_" + d):
			return true
	return false


## The ground point (y = 0) under screen point `m`.
func _ground_at(m: Vector2) -> Vector3:
	var origin := steady_ray(m)
	var dir := project_ray_normal(m)
	if absf(dir.y) < 0.0001:
		return _focus
	var g := origin + dir * (-origin.y / dir.y)
	return Vector3(g.x, 0.0, g.z)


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
	var focus := get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit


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


## How far the mouse's ground point shifts per meter of height along the
## cursor ray (ground plane only): the ray crosses height h at
## mouse_ground_point() + mouse_ray_lean() * h. A click on a tall unit's head
## lands on the ground behind it, so picking follows the ray up its body
## (HoverOutline.pick_distance).
func mouse_ray_lean() -> Vector3:
	var dir := project_ray_normal(get_viewport().get_mouse_position())
	if dir.y > -0.05:
		return Vector3.ZERO
	return Vector3(dir.x / dir.y, 0.0, dir.z / dir.y)


## Point on the ground (y = 0) under the mouse cursor.
func mouse_ground_point() -> Vector3:
	var m := get_viewport().get_mouse_position()
	var origin := steady_ray(m)
	var dir := project_ray_normal(m)
	if absf(dir.y) < 0.0001:
		return _focus
	var t := -origin.y / dir.y
	return origin + dir * t
