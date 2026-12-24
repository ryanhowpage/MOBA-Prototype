class_name MatchRow
extends Button
## One finished match in the Match History list (ui/match_history_screen.gd):
## the Voyager, the result, the map, K/D/A and how long ago it was.

const HEIGHT := 66.0

var entry := {}


static func make(match_entry: Dictionary) -> MatchRow:
	var b := MatchRow.new()
	b.entry = match_entry
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.clip_contents = true
	b.custom_minimum_size.y = HEIGHT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var plain := DarkRelay.inset_style()
	var lit := DarkRelay.inset_style()
	lit.bg_color = DarkRelay.HULL
	var on := DarkRelay.inset_style()
	on.bg_color = DarkRelay.HULL
	on.border_color = DarkRelay.UI_LINE
	on.set_border_width_all(1)
	for state in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, plain)
	b.add_theme_stylebox_override("hover", lit)
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, on)
	return b


func _draw() -> void:
	var font := DarkRelay.ui_font()
	var bold := DarkRelay.ui_font(700)
	var h := size.y
	var tone := MatchHistory.result_color(entry)
	draw_rect(Rect2(0, 6, 3, h - 12), tone)
	var side := h - 18.0
	var face := Rect2(12, 9, side, side)
	draw_rect(face, DarkRelay.HULL)
	var d := MatchHistory.voyager(entry.get("champion", ""))
	if d != null:
		draw_texture_rect(AbilityIcons.portrait(d), face, false)
	draw_rect(face, DarkRelay.HULL_EDGE, false, 1.0)
	var x := face.end.x + 12.0
	var right := size.x - 12.0
	var title := MatchHistory.result_text(entry)
	var ago := MatchHistory.ago(float(entry.get("finished_at", 0)), true)
	var kda := "%d / %d / %d" % [entry.kills, entry.deaths, entry.assists]
	var map := MatchSetup.map_title(entry.get("map", ""))
	var badge := "MVP" if entry.get("mvp", false) else ("ACE" if entry.get("ace", false) else "")
	var badge_color := PostGameScreen.COL_GOLD if badge == "MVP" else PostGameScreen.COL_ACE
	var up := h * 0.5 - 6.0
	var low := h * 0.5 + 15.0
	draw_string(bold, Vector2(x, up), title, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_BODY, tone)
	var after := x + bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_BODY).x + 8.0
	draw_string(bold, Vector2(after, up), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO, badge_color)
	draw_string(font, Vector2(x, up), ago, HORIZONTAL_ALIGNMENT_RIGHT, right - x, DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
	draw_string(bold, Vector2(x, low), kda, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	draw_string(font, Vector2(x, low), map, HORIZONTAL_ALIGNMENT_RIGHT, right - x, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
