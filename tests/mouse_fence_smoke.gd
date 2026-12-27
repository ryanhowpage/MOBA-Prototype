extends Node
## Test for ui/mouse_fence.gd (the mouse stays on the game's screen in
## fullscreen matches):
##   godot --headless --path . res://tests/mouse_fence_smoke.tscn
## With a display it also lifts the limit behind the game's back, puts the
## mouse outside the window and checks it is brought back.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	# The game on the right-hand monitor of two.
	var right := Rect2i(1920, 0, 2560, 1440)
	_check(MouseFence.nearest_inside(right, Vector2i(1500, 700)) == Vector2i(1920, 700), "off the left edge comes back to the left edge")
	_check(MouseFence.nearest_inside(right, Vector2i(5000, 2000)) == Vector2i(4479, 1439), "off the bottom right corner comes back to the last pixel")
	_check(MouseFence.nearest_inside(right, Vector2i(2000, 10)) == Vector2i(2000, 10), "a mouse on the game's screen isn't moved")
	# A monitor left of the main one has negative coordinates.
	_check(MouseFence.nearest_inside(Rect2i(-1920, 0, 1920, 1080), Vector2i(30, 500)) == Vector2i(-1, 500), "works on a monitor left of the main one")
	if DisplayServer.get_name() != "headless":
		await _with_display()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _with_display() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(300, 200))
	DisplayServer.window_set_position(Vector2i(100, 50))
	DisplayServer.window_move_to_foreground()
	await _frames(20)
	_check(DisplayServer.window_is_focused(), "the test window has the focus")
	var screen := Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var outside := Vector2i(screen.size.x + 60, 40)
	var fence := MouseFence.new()
	add_child(fence)

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DisplayServer.warp_mouse(outside)
	await _frames(5)
	_check(not screen.has_point(DisplayServer.mouse_get_position()), "windowed: the fence leaves the mouse alone")

	fence.assume_fullscreen = true
	await _frames(5)
	_check(screen.has_point(DisplayServer.mouse_get_position()), "fullscreen: an escaped mouse is brought back (%s in %s)" % [DisplayServer.mouse_get_position(), screen])
	_check(Input.mouse_mode == Input.MOUSE_MODE_CONFINED, "and confined again")

	DisplayServer.warp_mouse(outside)
	await _frames(5)
	_check(screen.has_point(DisplayServer.mouse_get_position()), "a second try is stopped too")

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DisplayServer.warp_mouse(screen.size / 2)
	await get_tree().create_timer(MouseFence.RENEW_EVERY + 0.3).timeout
	_check(Input.mouse_mode == Input.MOUSE_MODE_CONFINED, "a lifted limit is renewed before the mouse leaves")
	fence.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
