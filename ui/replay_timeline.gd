class_name ReplayTimeline
extends Control
## The Control Window's picture of the match so far: a mark for every kill in
## the killer's color, the moment picked for a replay in a box, where the
## viewers are and where the match is. What the viewers haven't seen yet is
## gray. Click a kill to pick it, or anywhere for the ten seconds from there
## (net/instant_replay.gd).

const BAR_Y := 28.0
const BAR_H := 14.0
const NEAR := 7.0

var replay: InstantReplay


func _init() -> void:
	custom_minimum_size.y = 72
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# For the kills' names (_get_tooltip).
	tooltip_text = " "


func _process(_delta: float) -> void:
	queue_redraw()


func x_at(t: float) -> float:
	return size.x * clampf(inverse_lerp(replay.start(), maxf(replay.live(), replay.start() + 0.01), t), 0.0, 1.0)


func time_at(x: float) -> float:
	return lerpf(replay.start(), replay.live(), clampf(x / maxf(size.x, 1.0), 0.0, 1.0))


## The kill marked nearest to `x`, or {}.
func kill_at(x: float) -> Dictionary:
	var best := {}
	var off := NEAR
	for kill in replay.kills():
		var d := absf(x_at(kill.at) - x)
		if d <= off:
			off = d
			best = kill
	return best


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or not replay.ready_to_play():
		return
	accept_event()
	var kill := kill_at(event.position.x)
	if kill.is_empty():
		replay.pick_at(time_at(event.position.x))
	else:
		replay.pick_kill(kill)


func _get_tooltip(at: Vector2) -> String:
	var kill := kill_at(at.x) if replay != null and replay.ready_to_play() else {}
	return "" if kill.is_empty() else replay.kill_line(kill)


func _draw() -> void:
	var bar := Rect2(0, BAR_Y, size.x, BAR_H)
	draw_rect(bar, DarkRelay.HULL_EDGE)
	if replay == null or not replay.ready_to_play():
		return
	var airing := replay.on_air()
	var here := x_at(replay.at())
	draw_rect(Rect2(0, BAR_Y, here, BAR_H), Color(DarkRelay.UI_LINE, 0.4))
	if not airing:
		here = size.x
	# What the viewers haven't seen yet is striped.
	var x := here + 4.0
	while x < size.x - 6.0:
		draw_line(Vector2(x, bar.end.y), Vector2(x + 6.0, BAR_Y), DarkRelay.TEXT_3, 2.0)
		x += 9.0
	if not replay.clip.is_empty():
		var a := x_at(replay.clip.from)
		var box := Rect2(a, BAR_Y - 6, maxf(4.0, x_at(replay.clip.to) - a), BAR_H + 12)
		draw_rect(box, Color(DarkRelay.GOLD, 0.25))
		draw_rect(box, DarkRelay.GOLD, false, 2.0)
	var font := DarkRelay.ui_font(600)
	# The newest kills are named first; older ones only where there is room.
	var room_to := size.x
	var kills := replay.kills()
	var hidden := false
	for i in range(kills.size() - 1, -1, -1):
		var kill: Dictionary = kills[i]
		var unseen: bool = airing and kill.at > replay.at()
		var col := Game.team_color(kill.team)
		var mark := Rect2(x_at(kill.at) - 1.5, BAR_Y - 6, 3, BAR_H + 12)
		draw_rect(mark, DarkRelay.TEXT_3 if unseen else col)
		var text := "Not seen yet" if unseen else "%s kill" % (kill.player if str(kill.player) != "" else kill.name)
		if unseen and hidden:
			continue
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var left := clampf(mark.get_center().x - w / 2.0, 0.0, size.x - w)
		if left + w <= room_to:
			draw_string(font, Vector2(left, size.y - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DarkRelay.TEXT_2 if unseen else col.lightened(0.35))
			room_to = left - 12.0
			hidden = hidden or unseen
	var live_w := _flag(font, "Live Now", size.x, size.x, DarkRelay.BAD)
	if airing:
		_flag(font, "Viewers Are Here", here, minf(here + 1.5, size.x - live_w - 4.0), DarkRelay.GOLD)
	else:
		draw_string(font, Vector2(0, 15), "Viewers are here too", HORIZONTAL_ALIGNMENT_RIGHT, size.x - live_w - 8.0, 13, DarkRelay.TEXT_2)


## A named line on the bar at `x`, its words to the left of `right`. Returns
## how wide they are.
func _flag(font: Font, text: String, x: float, right: float, col: Color) -> float:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16.0
	var left := maxf(0.0, right - w)
	draw_rect(Rect2(clampf(x - 1.5, 0.0, size.x - 3.0), 0, 3, BAR_Y + BAR_H + 6), col)
	draw_rect(Rect2(left, 0, w, 20), col)
	draw_string(font, Vector2(left + 8, 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DarkRelay.VOID)
	return w
