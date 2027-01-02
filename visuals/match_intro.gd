class_name MatchIntro
extends CanvasLayer
## The start of a match: the camera flies from the other side of the map over
## the middle to the player's team, passes low by their own Voyager and rises
## into the match camera. The map's name shows on the way, then the team's.
##
## Presentation only. The match is already running and the first wave leaves
## the bases at five seconds, so it is short and never in the way: any key or
## click ends it. A key also does what it always does (the shop opens at once);
## only Space, Esc and clicks are used up, because a click would aim at a spot
## in the moving picture.
##
## Players only, at the start of a match (wanted): not for spectators and
## replays, in the Practice Range and the tutorials, or after a late join. The
## fog's darkness is lifted on the way, but units stay hidden by the same
## rules as ever, so it shows nothing a player couldn't know.

signal finished

const LENGTH := 4.4
## When the camera passes low by the player, as a share of LENGTH.
const LOW := 0.74
## The camera from the ground point it looks at: at the start, over the middle
## and low by the player. From the match camera's side: maps are built for it.
const FAR_OFF := Vector3(0, 25, 24)
const MID_OFF := Vector3(0, 19, 18)
const LOW_OFF := Vector3(0, 5.5, 9.5)
## Low by the player it stands to one side if their fountain's turret would be
## in the way: these turns are tried (radians around the player).
const TURNS := [0.0, -0.6, 0.6, -0.9, 0.9]
## Room the turret needs beside the line from the camera to the player (meters).
const CLEAR := 2.6
const FOV := 50.0
## Someone who gets in later than this (seconds on the match clock) plays at once.
const LATE := 4.0
## It starts this far out on the line from the middle to the other fountain: by the core.
const IN_BASE := 0.88
const DIP := 0.3
## When the map's name goes and the team's comes, as shares of LENGTH.
const NAMES := 0.55

## Off without a picture, and in test scenes, which look at the match itself.
static var enabled := DisplayServer.get_name() != "headless" and not _in_test()
## The intro on screen, or null.
static var playing: MatchIntro = null

var hud: Hud
var _t := 0.0
var _over := false
var _cam: Camera3D
var _from := Vector3.ZERO
var _low := LOW_OFF
## Bars and name plates in the world, hidden meanwhile: node -> was shown.
var _plates := {}
var _view: View


static func _in_test() -> bool:
	for a in OS.get_cmdline_args():
		if a.begins_with("res://tests/"):
			return true
	return false


## Whether the match that just started gets an intro.
static func wanted(match_hud: Hud) -> bool:
	if not enabled or not Display.effect("match_intro") or playing != null or match_hud == null:
		return false
	if Game.practice != null or match_hud.lesson_match or Game.spectating or Game.game_over or Game.paused:
		return false
	if not is_instance_valid(Game.world) or not Game.camera is CameraRig or not is_instance_valid(Game.player) or not Game.player.alive:
		return false
	return Game.match_time < LATE


## Starts it in the match world, or returns null when there is none to show.
static func begin(match_hud: Hud) -> MatchIntro:
	if not wanted(match_hud):
		return null
	var m := MatchIntro.new()
	m.name = "MatchIntro"
	m.hud = match_hud
	playing = m
	Game.world.add_child(m)
	return m


func _ready() -> void:
	layer = 24
	# After the units, the match camera and the snapshots have had their turn.
	process_priority = 110
	_from = _start_point()
	_low = _clear_view()
	_cam = Camera3D.new()
	_cam.fov = FOV
	add_child(_cam)
	_cam.make_current()
	# It waits at the player: unlocked, a mouse at the screen's edge would move it away unseen.
	Game.camera.set_process(false)
	FogOverlay.lifted = true
	hud.hide()
	_view = View.new()
	_view.intro = self
	add_child(_view)
	for u in Game.units:
		if not is_instance_valid(u):
			continue
		for key in ["_bar_root", "_name_label", "_cd_label", "_mana_root"]:
			var n = u.get(key)
			if n is Node3D and is_instance_valid(n):
				_plates[n] = n.visible
	_place()


func _exit_tree() -> void:
	# Left in the middle.
	if playing == self:
		playing = null
		FogOverlay.lifted = false
		FogOverlay.share = 1.0


## The base of another team, or the middle of the map. From the map itself:
## online the buildings may not have arrived yet.
func _start_point() -> Vector3:
	# Holdout has no second base: from where the enemies land to the Core.
	if Game.holdout != null and not Game.map_info.get("landings", []).is_empty():
		return Game.map_info.landings[0][2] * Vector3(1, 0, 1)
	for t in Game.teams():
		var base = Game.map_info.get(t)
		if t != Game.player.team and base is Dictionary and base.get("fountain") is Vector3:
			return base.fountain * IN_BASE * Vector3(1, 0, 1)
	return Vector3.ZERO


## LOW_OFF, turned until the turret in the middle of the fountain doesn't hide the player.
func _clear_view() -> Vector3:
	var base = Game.map_info.get(Game.player.team)
	if not base is Dictionary or not base.get("fountain") is Vector3:
		return LOW_OFF
	var turret := Vector2(base.fountain.x, base.fountain.z)
	var me := Vector2(Game.player.global_position.x, Game.player.global_position.z)
	var best := LOW_OFF
	var most := -1.0
	for turn: float in TURNS:
		var off := LOW_OFF.rotated(Vector3.UP, turn)
		var room := turret.distance_to(Geometry2D.get_closest_point_to_segment(turret, me, me + Vector2(off.x, off.z)))
		if room >= CLEAR:
			return off
		if room > most:
			most = room
			best = off
	return best


func _process(delta: float) -> void:
	if _over:
		return
	# The first frames of a match can be slow; they don't skip the flight.
	_t += minf(delta, 0.1)
	if _t >= LENGTH or Game.paused or Game.game_over or not is_instance_valid(Game.player) or not Game.player.alive \
			or Audio.settings_open() or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		finish()
		return
	_place()
	_view.queue_redraw()


func _place() -> void:
	for n in _plates:
		if is_instance_valid(n):
			n.visible = false
	var at: Vector3 = Game.player.global_position
	(Game.camera as CameraRig).look_at_point(at)
	var k := _t / LENGTH
	var focus := at
	var off: Vector3
	if k < LOW:
		# One curve over the middle of the map, leaving and arriving softly.
		var s := k / LOW
		var e := smoothstep(0.0, 1.0, s)
		focus = _from.lerp(Vector3.ZERO, e).lerp(Vector3.ZERO.lerp(at, e), e) + Vector3(0, 1.2 * e, 0)
		off = FAR_OFF.lerp(MID_OFF, e).lerp(MID_OFF.lerp(_low, e), e)
	else:
		var e := smoothstep(0.0, 1.0, (k - LOW) / (1.0 - LOW))
		focus.y += 1.2 * (1.0 - e)
		FogOverlay.lifted = false
		FogOverlay.share = e
		off = _low.lerp(CameraRig.BASE_OFFSET * (Game.camera as CameraRig).zoom, e)
	_cam.look_at_from_position(focus + off, focus)


func _input(event: InputEvent) -> void:
	if _over or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		# Alt+Tab and the like aren't meant for the match.
		if event.keycode in [KEY_ALT, KEY_SHIFT, KEY_CTRL, KEY_META, KEY_TAB]:
			return
		if event.physical_keycode == KEY_SPACE or event.is_action_pressed("main_menu"):
			get_viewport().set_input_as_handled()
		finish()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			finish()


## Hands the picture to the match camera and brings the HUD back.
func finish() -> void:
	if _over:
		return
	_over = true
	playing = null
	FogOverlay.lifted = false
	FogOverlay.share = 1.0
	for n in _plates:
		if is_instance_valid(n):
			n.visible = _plates[n]
	_cam.clear_current(false)
	if is_instance_valid(Game.camera):
		Game.camera.set_process(true)
		Game.camera.make_current()
	if is_instance_valid(hud):
		hud.show()
	queue_free()
	finished.emit()


## The bars above and below, the map's name, then the team and its Voyagers.
class View extends Control:
	var intro: MatchIntro
	var _team := ""
	var _names := ""
	var _map := ""

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mine: int = Game.player.team
		_map = Game.map_name()
		_team = Game.team_name(mine)
		if _team == Game.side_name(mine):
			_team += " Team"
		var team := Game.units.filter(func(u) -> bool: return is_instance_valid(u) and u is Champion and u.team == mine and u.data != null)
		_names = "  ·  ".join(team.map(func(c) -> String: return c.data.display_name))

	func _draw() -> void:
		var s := size.y / 720.0
		var t := intro._t
		var left := LENGTH - t
		var bar := 58.0 * s * smoothstep(0.0, 0.5, left)
		draw_rect(Rect2(0, 0, size.x, bar), Color.BLACK)
		draw_rect(Rect2(0, size.y - bar, size.x, bar), Color.BLACK)
		var swap := LENGTH * NAMES
		var first := smoothstep(0.25, 0.6, t) * (1.0 - smoothstep(swap - 0.3, swap, t))
		if first > 0.0:
			_line(DarkRelay.display_font(true), 620.0 * s, _map, roundi(52.0 * s), Color(1, 1, 1, first))
		var second := smoothstep(swap, swap + 0.3, t) * smoothstep(0.0, 0.4, left)
		if second > 0.0:
			_line(DarkRelay.display_font(true), 608.0 * s, _team, roundi(46.0 * s), Color(Game.team_color(Game.player.team).lightened(0.25), second))
			_line(DarkRelay.ui_font(700), 642.0 * s, _names, roundi(19.0 * s), Color(1, 1, 1, second))
		_line(DarkRelay.ui_font(), size.y - 22.0 * s, "Press Any Key To Skip", roundi(15.0 * s), Color(DarkRelay.TEXT_2, smoothstep(0.3, 0.6, t) * smoothstep(0.2, 0.6, left)))
		if t < DIP:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 1.0 - t / DIP))

	## `text` centered at height `y`, smaller if the window is too narrow for it.
	func _line(font: Font, y: float, text: String, px: int, col: Color) -> void:
		while px > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x * 0.92:
			px -= 1
		var at := Vector2((size.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) * 0.5, y)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(4, px / 5), Color(0, 0, 0, 0.75 * col.a))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
