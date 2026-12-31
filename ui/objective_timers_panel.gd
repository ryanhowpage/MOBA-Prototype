class_name ObjectiveTimersPanel
extends Control
## Top left: when the neutral objectives your team knows about come back
## (core/objective_timers.gd), one row each, soonest first: major camps,
## Salvage drones and the Relay Gate. Hidden when nothing is counting down.
## A camp's timer only shows if your team saw it cleared. The header also counts
## the relay cells your team has stored (core/team_cells.gd). Read-only.

const ROW_H := 18.0
const WIDTH := 270.0
const MAX_ROWS := 6

var champ = null


var _panel: StyleBoxFlat
var _rate := RedrawRate.new(20.0)


func _ready() -> void:
	_panel = DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.45), 1, 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if _rate.due():
		queue_redraw()


## The timers to show: the server's list online, worked out here offline.
func entries() -> Array:
	if champ == null or not is_instance_valid(champ):
		return []
	var list: Array = champ.objective_timers if "objective_timers" in champ else ObjectiveTimers.known(champ.team)
	return list.filter(func(e): return float(e.get("at", 0.0)) > Game.match_time).slice(0, MAX_ROWS)


## The text of the timer row under panel point `at` (what a smart ping
## announces, SmartPings.OBJECTIVE), or "".
func label_at(at: Vector2) -> String:
	if at.x < 0.0 or at.x > WIDTH:
		return ""
	var list := entries()
	var i := floori((at.y - 22.0) / ROW_H)
	if at.y < 22.0 or i < 0 or i >= list.size():
		return ""
	return ObjectiveTimers.label(list[i], champ.team)


## How tall the drawn panel is, 0 when there is nothing to show.
func height() -> float:
	return _height_of(entries().size())


func _height_of(rows: int) -> float:
	if rows == 0 and not _has_cells():
		return 0.0
	return 22.0 + rows * ROW_H + 4.0


func _has_cells() -> bool:
	return champ != null and is_instance_valid(champ) \
			and TeamCells.KINDS.any(func(kind: String) -> bool: return TeamCells.stored(champ.team, kind) > 0)


## The team's stored cells, right-aligned in the header: "Power 1  Signal 2".
func _draw_cells(font: Font) -> void:
	var right := WIDTH - 10.0
	for kind in ["signal", "power"]:
		var n := TeamCells.stored(champ.team, kind)
		if n == 0:
			continue
		var s := "%s %d" % [kind.capitalize(), n]
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_text(font, Vector2(right - w, 16), s, 13, TeamCells.color(kind), HORIZONTAL_ALIGNMENT_LEFT)
		right -= w + 10.0


func _draw() -> void:
	var list := entries()
	var h := _height_of(list.size())
	if h == 0.0:
		return
	var font := get_theme_default_font()
	draw_style_box(_panel, Rect2(0, 0, WIDTH, h))
	_draw_cells(font)
	_text(font, Vector2(10, 16), "Stored Cells" if list.is_empty() else "Objective Respawns", 13, DarkRelay.SIGNAL, HORIZONTAL_ALIGNMENT_LEFT)
	for i in list.size():
		var e: Dictionary = list[i]
		var y := 22.0 + i * ROW_H + 13.0
		var col := Game.team_color(int(e["side"])).lightened(0.25) if str(e.get("kind")) in ["camp", "lane_gate"] and Game.is_team(int(e.get("side", -1))) \
			else ThreeLaneMap.PIT_GLOW.lightened(0.3)
		_text(font, Vector2(10, y), ObjectiveTimers.label(e, champ.team), 13, col, HORIZONTAL_ALIGNMENT_LEFT)
		var left := float(e["at"]) - Game.match_time
		_text(font, Vector2(0, y), ObjectiveTimers.clock(left), 13, Color(1, 1, 1) if left > 10.0 else Color(1.0, 0.85, 0.4), HORIZONTAL_ALIGNMENT_RIGHT)


func _text(font: Font, pos: Vector2, s: String, fs: int, col: Color, align: HorizontalAlignment) -> void:
	var w := WIDTH - 20.0 if align == HORIZONTAL_ALIGNMENT_LEFT else WIDTH - 10.0
	draw_string_outline(font, pos, s, align, w, fs, 4, Color(0, 0, 0))
	draw_string(font, pos, s, align, w, fs, col)
