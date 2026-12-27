class_name ReplayTimeline
extends Control
## The Control Window's picture of the match so far: a mark for every kill in
## the killer's color, the moment picked for a replay in a box, and where the
## broadcast is. Click a kill to pick it, or anywhere for the ten seconds from
## there (net/instant_replay.gd).

const BAR_Y := 14.0
const BAR_H := 12.0
const NEAR := 7.0

var replay: InstantReplay


func _init() -> void:
	custom_minimum_size.y = 66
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
	draw_rect(bar, Color(DarkRelay.UI_LINE, 0.4))
	if not replay.clip.is_empty():
		var a := x_at(replay.clip.from)
		var box := Rect2(a, BAR_Y - 8, maxf(4.0, x_at(replay.clip.to) - a), BAR_H + 16)
		draw_rect(box, Color(DarkRelay.GOLD, 0.25))
		draw_rect(box, DarkRelay.GOLD, false, 2.0)
	var font := DarkRelay.ui_font()
	# The newest kills are named first; older ones only where there is room.
	var room_to := size.x
	var kills := replay.kills()
	for i in range(kills.size() - 1, -1, -1):
		var x := x_at(kills[i].at)
		draw_rect(Rect2(x - 1.5, BAR_Y - 10, 3, BAR_H + 20), Game.team_color(kills[i].team))
		var text := "%s kill" % kills[i].name
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var left := clampf(x - w / 2.0, 0.0, size.x - w)
		if left + w <= room_to:
			draw_string(font, Vector2(left, size.y - 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DarkRelay.TEXT_2)
			room_to = left - 12.0
	draw_rect(Rect2(minf(x_at(replay.at()), size.x - 3), BAR_Y - 12, 3, BAR_H + 24), DarkRelay.SIGNAL)
