extends Node
## Headless test for three HUD/camera fixes. Run from the project folder:
##   godot --headless --path . res://tests/hud_camera_fixes_smoke.tscn
## 1. Off-screen ally arrows (ui/offscreen_arrows.gd): an ally behind the
##    camera (far south of it) gets an arrow on the bottom edge pointing down,
##    not a mirrored one on the top edge; on-screen allies get none.
## 2. The minimap (ui/minimap.gd) draws the river only on Relay Prime: not on
##    The Spire (whose Beacon is also a pit) and not on The Delta.
## 3. A held ally portrait (ui/ally_portraits.gd) lets go of the camera when
##    the left button is up, even if the release happened outside the window
##    or after Alt+Tab, and on focus loss; it keeps looking while held.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _load_match(MatchSetup.Mode.CLASSIC, 2)
	_check(Game.map_id == MatchSetup.MAP_SPIRE, "loaded The Spire")
	_check(not Minimap.draws_river(Game.map_info), "The Spire minimap draws no river")
	await _arrows()
	await _portraits()
	await _load_match(MatchSetup.Mode.CLASSIC, 5)
	_check(Game.map_id == MatchSetup.MAP_PRIME, "loaded Relay Prime")
	_check(Minimap.draws_river(Game.map_info), "Relay Prime minimap draws its river")
	await _load_match(MatchSetup.Mode.THREE_TEAMS, 3)
	_check(not Minimap.draws_river(Game.map_info), "The Delta minimap draws its deck, not a river")
	Game.eliminate_team(Game.TEAM_RED, Game.TEAM_BLUE)
	_check(Scoreboard.respawn_label(Game.TEAM_RED, 4.2) == "Eliminated", "Tab shows an eliminated Voyager has no respawn")
	_check(Scoreboard.respawn_label(Game.TEAM_RED, 0.0, "s") == "Eliminated", "follow panel keeps the eliminated label at zero")
	_check(Scoreboard.respawn_label(Game.TEAM_GREEN, 4.2) == "respawn 5", "Tab keeps the surviving team's countdown")
	_check(Scoreboard.respawn_label(Game.TEAM_GREEN, 4.2, "s") == "respawn 5s", "follow panel keeps the surviving team's countdown")
	_finish()


func _finish() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _load_match(mode: MatchSetup.Mode, size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = mode
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	await _frames(1)


func _arrows() -> void:
	var cam = Game.camera
	_check(cam is CameraRig, "match has a camera rig")
	if not (cam is CameraRig):
		return
	# Headless windows are tiny; give the viewport a real screen size.
	get_tree().root.size = Vector2i(1280, 720)
	await _frames(2)
	var rect: Rect2 = get_viewport().get_visible_rect()
	var focus: Vector3 = Game.player.global_position
	var center := rect.size / 2.0
	_check(OffscreenArrows.edge_arrow(cam, focus, rect).is_empty(), "no arrow for an ally on screen")
	# Far south (+Z): behind the tilted camera.
	var south := focus + Vector3(0, 0, 200)
	_check(cam.is_position_behind(south), "a point far south is behind the camera")
	var a := OffscreenArrows.edge_arrow(cam, south, rect)
	_check(not a.is_empty() and a.dir.y > 0.9 and a.at.y > center.y,
		"ally behind the camera: arrow on the bottom edge pointing down (%s)" % [a])
	# Far north (-Z), in front of the camera but past the top edge.
	var b := OffscreenArrows.edge_arrow(cam, focus + Vector3(0, 0, -200), rect)
	_check(not b.is_empty() and b.dir.y < -0.9 and b.at.y < center.y, "ally far north: arrow on the top edge pointing up (%s)" % [b])
	# Behind and to the east: arrow points down and right.
	var c := OffscreenArrows.edge_arrow(cam, focus + Vector3(120, 0, 200), rect)
	_check(not c.is_empty() and c.dir.x > 0.0 and c.dir.y > 0.0, "ally behind and east: arrow points down-right")
	# In front of the camera but nearer than its near plane, and to the east:
	# unproject_position isn't usable there, so the arrow still points right.
	var basis: Basis = cam.global_transform.basis
	var near_east: Vector3 = cam.global_position - basis.z * (cam.near * 0.5) + basis.x * 2.0
	var n := OffscreenArrows.edge_arrow(cam, near_east, rect)
	_check(not n.is_empty() and n.dir.x > 0.9, "ally inside the near plane to the east: arrow points right (%s)" % [n])
	var on_axis := OffscreenArrows.edge_arrow(cam, cam.global_position - basis.z * (cam.near * 0.5), rect)
	_check(not on_axis.is_empty() and on_axis.dir.length() > 0.99, "a point on the camera axis inside the near plane still gets an arrow")


func _portraits() -> void:
	var cam = Game.camera
	var strip: AllyPortraits = null
	for n in get_tree().root.find_children("*", "", true, false):
		if n is AllyPortraits:
			strip = n
	_check(strip != null, "HUD has the ally portrait strip")
	var ally = null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u != Game.player and u.team == Game.player.team:
			ally = u
	_check(ally != null, "the player has an ally")
	if strip == null or ally == null or not (cam is CameraRig):
		return
	var was_on: bool = Display.camera_option("ally_portraits")
	Display.set_camera_option("ally_portraits", true)
	# Held: the left button is down, so the camera keeps looking.
	_mouse(true)
	strip._hold(ally)
	await _frames(3)
	_check(cam.portrait_look == ally, "holding a portrait looks at that ally")
	# Released outside the window: the strip never gets the release event.
	_mouse(false)
	await _frames(2)
	_check(cam.portrait_look == null, "releasing the button outside the strip lets the camera go")
	# Alt+Tab while held: focus loss lets go at once.
	_mouse(true)
	strip._hold(ally)
	strip.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(cam.portrait_look == null, "losing window focus lets the camera go")
	_mouse(false)
	await _frames(1)
	Display.set_camera_option("ally_portraits", was_on)


## Presses or lets go of the left mouse button at a spot away from the HUD.
func _mouse(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = Vector2(-50, -50)
	e.global_position = e.position
	Input.parse_input_event(e)
	Input.flush_buffered_events()
