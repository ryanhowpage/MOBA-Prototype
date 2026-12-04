extends Node
## Headless test for minimap clicks. Offline (both maps):
##   godot --headless --path . res://tests/minimap_smoke.tscn
## Online, against a running server (the move must go through it):
##   godot --headless --path . res://net/server.tscn -- --port=7790 --quick-draft &
##   godot --headless --path . res://tests/minimap_smoke.tscn -- --port=7790
## Sends real mouse events at the minimap and checks: a left-click moves the
## camera there and a drag follows the mouse; a locked camera goes back to the
## champion on release and an unlocked one stays; a left-click while picking a
## base teleport destination doesn't move the camera; a right-click orders a
## move there (online: the server moves us) without moving the camera; right
## dragging steers; and the world under the minimap isn't steered toward.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _net: DedicatedServer = null


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().root.size = Vector2i(1280, 720)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	var port := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	if port > 0:
		await _run_online(port)
	else:
		for size in [1, 5]:
			await _run_offline(size)
	_finish()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run_offline(team_size: int) -> void:
	print("\n== Offline %dv%d" % [team_size, team_size])
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = team_size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	var main = get_tree().current_scene
	var hud: Hud = null
	for c in main.get_children():
		if c is Hud:
			hud = c
	await _exercise(Game.player, hud, false)


func _run_online(port: int) -> void:
	print("\n== Online")
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	if _net.my_champ_id == 0:
		_check(false, "the server gave us a Voyager")
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(1.0)
	await _exercise(world.player, world._hud, true)


func _mouse(pos: Vector2, button: int, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	e.button_mask = (1 << (button - 1)) if pressed else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _motion(pos: Vector2, button: int) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.button_mask = 1 << (button - 1)
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## Camera focus: the ground point at the middle of the screen.
func _focus(cam: CameraRig) -> Vector3:
	return cam._focus


func _exercise(me, hud: Hud, online: bool) -> void:
	var cam: CameraRig = Game.camera
	_check(me != null and hud != null and cam != null, "Voyager, HUD and camera are up")
	if me == null or hud == null or cam == null:
		return
	var mm: Minimap = hud._minimap
	var r := mm.get_global_rect()
	_check(r.size.x > 50.0, "the minimap is laid out (%s)" % r)
	await _frames(2)
	var home := Vector3(me.global_position)
	_check(Game.flat_dist(_focus(cam), home) < 0.5, "the camera starts locked on the Voyager")

	# Left-click the far side of the map: the camera looks there while held.
	var far_px := r.position + Vector2(r.size.x * 0.8, r.size.y * 0.5)
	var far := Game.clamp_to_map(mm.from_map(far_px - r.position))
	_mouse(far_px, MOUSE_BUTTON_LEFT, true)
	await _frames(2)
	_check(Game.flat_dist(_focus(cam), far) < 0.5, "left-click on the minimap moves the camera there")
	var drag_px := r.position + Vector2(r.size.x * 0.6, r.size.y * 0.3)
	_motion(drag_px, MOUSE_BUTTON_LEFT)
	await _frames(2)
	var drag := Game.clamp_to_map(mm.from_map(drag_px - r.position))
	_check(Game.flat_dist(_focus(cam), drag) < 0.5, "dragging on the minimap follows the mouse")
	_check(hud.minimap_busy(), "the HUD knows a minimap drag is going on")
	_mouse(drag_px, MOUSE_BUTTON_LEFT, false)
	# Settings > Camera "Smooth camera return" glides it back over a few frames.
	for i in 240:
		await _frames(1)
		if Game.flat_dist(_focus(cam), me.global_position) < 0.5:
			break
	_check(Game.flat_dist(_focus(cam), me.global_position) < 0.5, "locked: letting go puts the camera back on the Voyager")
	_check(not hud.minimap_busy(), "the drag ends on release")

	# Unlocked: the camera stays where the minimap put it.
	cam.locked = false
	_mouse(far_px, MOUSE_BUTTON_LEFT, true)
	await _frames(1)
	_mouse(far_px, MOUSE_BUTTON_LEFT, false)
	await _frames(3)
	_check(Game.flat_dist(_focus(cam), far) < 1.0, "unlocked: the camera stays where the minimap click put it")
	cam.locked = true
	await _frames(2)

	# Picking a teleport destination: the click is the pick, the camera stays.
	mm.show_teleports = true
	var picked := []
	mm.world_clicked.connect(func(p): picked.append(p), CONNECT_ONE_SHOT)
	_mouse(far_px, MOUSE_BUTTON_LEFT, true)
	await _frames(2)
	_check(picked.size() == 1, "the click still reaches the teleport picker")
	_check(Game.flat_dist(_focus(cam), me.global_position) < 0.5, "a teleport pick doesn't move the camera")
	_mouse(far_px, MOUSE_BUTTON_LEFT, false)
	mm.show_teleports = false
	await _frames(2)

	# Right-click a nearby spot on the minimap: the champion walks there.
	var start := Vector3(me.global_position)
	var dest := Game.clamp_to_map(start + Vector3(8.0 if start.x < 0.0 else -8.0, 0, 0))
	var dest_px := r.position + mm.to_map(dest)
	_mouse(dest_px, MOUSE_BUTTON_RIGHT, true)
	await _frames(1)
	_mouse(dest_px, MOUSE_BUTTON_RIGHT, false)
	await _wait(2.5)
	var target := mm.from_map(dest_px - r.position)
	var before := Game.flat_dist(start, target)
	var after := Game.flat_dist(me.global_position, target)
	_check(after < before - 3.0, "right-click on the minimap moves the Voyager toward it (%.1f -> %.1f m%s)" % [before, after, ", from the server" if online else ""])
	_check(Game.flat_dist(_focus(cam), me.global_position) < 0.5, "a minimap move doesn't move the camera")

	# Right-drag steers; the order follows the mouse.
	start = Vector3(me.global_position)
	var a := Game.clamp_to_map(start + Vector3(0, 0, 6.0 if start.z < 0.0 else -6.0))
	var b := home # Steer back along the path the champion just walked.
	_mouse(r.position + mm.to_map(a), MOUSE_BUTTON_RIGHT, true)
	await _frames(2)
	_motion(r.position + mm.to_map(b), MOUSE_BUTTON_RIGHT)
	await _wait(2.0)
	_mouse(r.position + mm.to_map(b), MOUSE_BUTTON_RIGHT, false)
	var tb := mm.from_map(mm.to_map(b))
	_check(Game.flat_dist(me.global_position, tb) < Game.flat_dist(start, tb) - 2.0, "right-dragging on the minimap steers toward the new point")
	await _frames(2)
	_check(not hud.minimap_busy(), "steering ends on release")
