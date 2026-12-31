class_name ReplayBar
extends Control
## The replay player's controls along the bottom (net/replay_player.gd): play
## or pause, the clock, a bar of the whole match to drag or click, a star for
## each Top Play, and the speed. The keys for them are written on it.

const PAD := 12.0
const TRACK_H := 6.0
## Space for the clock left of the bar and the speed and keys right of it.
const LEFT := 150.0
const RIGHT := 330.0
const STAR := 8.0

var player: ReplayPlayer
## Where the handle is while it's dragged, or -1.
var _drag := -1.0
var _hover := Vector2(-1, -1)
var _rate := RedrawRate.new(30.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Playback runs through Engine.time_scale; the bar works while it's 0.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_exited.connect(func() -> void: _hover = Vector2(-1, -1))


func _process(_delta: float) -> void:
	if _rate.due(_drag >= 0.0):
		queue_redraw()


func track() -> Rect2:
	return Rect2(LEFT, size.y * 0.5 - TRACK_H * 0.5, maxf(40.0, size.x - LEFT - RIGHT), TRACK_H)


func button_rect() -> Rect2:
	return Rect2(PAD, size.y * 0.5 - 14.0, 28.0, 28.0)


func time_at(x: float) -> float:
	var t := track()
	return lerpf(player.start_time(), player.length(), clampf((x - t.position.x) / t.size.x, 0.0, 1.0))


func x_at(time: float) -> float:
	var t := track()
	return t.position.x + t.size.x * clampf(inverse_lerp(player.start_time(), maxf(player.length(), player.start_time() + 0.01), time), 0.0, 1.0)


func star_center(play: Dictionary) -> Vector2:
	return Vector2(x_at(play.at), size.y * 0.5 - 14.0)


## The Top Play whose star is under `at`, or {}.
func play_at(at: Vector2) -> Dictionary:
	for p in player.plays:
		if star_center(p).distance_to(at) <= STAR + 4.0:
			return p
	return {}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = event.position
		if _drag >= 0.0:
			_drag = time_at(event.position.x)
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not event.pressed:
			if _drag >= 0.0:
				player.seek(_drag)
			_drag = -1.0
			return
		var star := play_at(event.position)
		if button_rect().grow(4.0).has_point(event.position):
			player.set_paused(not player.is_paused())
		elif not star.is_empty():
			player.show_play(star)
		elif track().grow_individual(6.0, 14.0, 6.0, 14.0).has_point(event.position):
			_drag = time_at(event.position.x)


func _get_tooltip(at: Vector2) -> String:
	var p := play_at(at)
	if not p.is_empty():
		return play_line(p)
	if button_rect().grow(4.0).has_point(at):
		return "Play (K)" if player.is_paused() else "Pause (K)"
	return ""


## "14:32 Triple Kill: Coil. Won A 1 On 3"
static func play_line(p: Dictionary) -> String:
	var line := "%s  %s: %s" % [ReplayPlayer._clock(p.clock), p.title, p.name]
	return line + (". " + p.detail if str(p.detail) != "" else "")


func _draw() -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), Color(DarkRelay.VOID, 0.86))
	draw_line(Vector2.ZERO, Vector2(size.x, 0), Color(DarkRelay.HULL_EDGE, 0.9), 1.0)
	var mid := size.y * 0.5
	var b := button_rect()
	var tint := DarkRelay.UI_LINE if b.grow(4.0).has_point(_hover) else DarkRelay.SIGNAL
	if player.is_paused():
		DrawShapes.corners(self, PackedVector2Array([b.position + Vector2(8, 5), b.position + Vector2(23, 14), b.position + Vector2(8, 23)]), tint)
	else:
		draw_rect(Rect2(b.position + Vector2(7, 6), Vector2(5, 16)), tint)
		draw_rect(Rect2(b.position + Vector2(16, 6), Vector2(5, 16)), tint)
	var now := _drag if _drag >= 0.0 else player.time()
	draw_string(font, Vector2(50, mid + 5), "%s / %s" % [ReplayPlayer._clock(now), ReplayPlayer._clock(player.length())],
		HORIZONTAL_ALIGNMENT_LEFT, LEFT - 56, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	var t := track()
	draw_rect(t, DarkRelay.HULL_EDGE)
	var x := x_at(now)
	draw_rect(Rect2(t.position, Vector2(x - t.position.x, t.size.y)), DarkRelay.UI_LINE)
	for p in player.plays:
		var c := star_center(p)
		var near := c.distance_to(_hover) <= STAR + 4.0
		draw_line(Vector2(c.x, t.position.y), Vector2(c.x, t.end.y), DarkRelay.GOLD, 2.0)
		draw_colored_polygon(star(c, STAR + (2.0 if near else 0.0)), DarkRelay.GOLD)
	DrawShapes.circle(self, Vector2(x, mid), 7.0, DarkRelay.SIGNAL)
	draw_string(font, Vector2(t.end.x + 16, mid + 5), "%sx" % player.speed_text() if not player.is_paused() else "Paused",
		HORIZONTAL_ALIGNMENT_LEFT, 60, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	draw_string(font, Vector2(t.end.x + 88, mid + 5), "J  L  10 s     [  ]  Speed     K  Pause", HORIZONTAL_ALIGNMENT_LEFT,
		RIGHT - 94, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)


static func star(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10:
		out.append(c + Vector2.UP.rotated(i * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	return out
