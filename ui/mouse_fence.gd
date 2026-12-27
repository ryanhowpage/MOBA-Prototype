class_name MouseFence
extends Node
## Keeps the mouse on the game's screen during a fullscreen match, whether the
## camera is locked or not, so edge panning never slides onto a second monitor.
##
## Hud confines the mouse with Input.MOUSE_MODE_CONFINED, but on Windows other
## programs (overlays, recorders, a display change) can lift that limit without
## the game being told: Godot still reports the mouse as confined, and setting
## the same mode again does nothing. So while the game is fullscreen and
## focused this node renews the limit twice a second, and if the mouse is
## already off the game's screen it brings it back the same frame.
##
## It never holds the mouse while another program has the focus (Alt+Tab), nor
## in windowed play, where it could fight someone dragging the window.
## Player HUD only: casters watching as spectators keep a free mouse.

## Seconds between renewals.
const RENEW_EVERY := 0.5

## Tests with no window manager set this to stand in for fullscreen.
var assume_fullscreen := false

var _left := RENEW_EVERY


func _ready() -> void:
	# The mouse stays in while the match is paused too.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)


func _process(delta: float) -> void:
	if not _wanted():
		_left = RENEW_EVERY
		return
	_left -= delta
	var screen := Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var at := DisplayServer.mouse_get_position()
	if not screen.has_point(at):
		renew()
		DisplayServer.warp_mouse(nearest_inside(screen, at) - screen.position)
	elif _left <= 0.0 and DisplayServer.mouse_get_button_state() == 0:
		# Not in the middle of a drag: renewing lets go of the mouse for an instant.
		renew()


## Confines the mouse again, even if Godot believes it already is.
func renew() -> void:
	_left = RENEW_EVERY
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED


## The point of `screen` closest to `at`.
static func nearest_inside(screen: Rect2i, at: Vector2i) -> Vector2i:
	return at.clamp(screen.position, screen.end - Vector2i.ONE)


func _wanted() -> bool:
	if not DisplayServer.window_is_focused():
		return false
	return assume_fullscreen or DisplayServer.window_get_mode() in [
		DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
