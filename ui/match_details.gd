class_name MatchDetails
extends VBoxContainer
## One match in Match History: the result over your Voyager's splash art, with
## Watch Replay, then the scoreboard (MatchTable). A wide window shows every
## number in one table; otherwise two buttons switch between the scoreboard with
## builds and the other stats.

signal replay_pressed

## The width from which every column fits in one table.
const WIDE := 1216.0

var details := {}
var hero := Control.new()
var table := MatchTable.new()
var replay := Button.new()
var _view := 0
var _wide := false
var _views: Array[Button] = []
var _scroll := ScrollContainer.new()
var _head := HBoxContainer.new()


func _ready() -> void:
	add_theme_constant_override("separation", DarkRelay.SP_2)
	hero.custom_minimum_size.y = 108
	hero.draw.connect(_draw_hero)
	add_child(hero)
	replay.focus_mode = Control.FOCUS_NONE
	replay.custom_minimum_size = Vector2(170, DarkRelay.H_LG)
	replay.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	replay.pressed.connect(func() -> void: replay_pressed.emit())
	replay.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	replay.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	replay.grow_vertical = Control.GROW_DIRECTION_BEGIN
	replay.offset_right = -DarkRelay.SP_4
	replay.offset_bottom = -DarkRelay.SP_4
	hero.add_child(replay)
	_head.add_theme_constant_override("separation", DarkRelay.SP_2)
	add_child(_head)
	var group := ButtonGroup.new()
	for i in 2:
		var b := Button.new()
		b.text = ["Scoreboard And Builds", "More Stats"][i]
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(190, DarkRelay.H_MD)
		b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
		b.pressed.connect(show_view.bind(i))
		_head.add_child(b)
		_views.append(b)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(table)
	_scroll.resized.connect(_refit)
	show_replay("No Replay", "Pick a match first.")


## `m` is the list's entry, with the scoreboard once it has arrived.
func show_match(m: Dictionary) -> void:
	details = m
	hero.queue_redraw()
	show_view(_view)


## The replay button: "" plays, anything else is why it can't.
func show_replay(text: String, why := "") -> void:
	replay.text = text
	replay.tooltip_text = why
	replay.disabled = why != ""
	if why == "":
		DarkRelay.make_primary(replay)
	else:
		for part in ["normal", "hover", "pressed", "hover_pressed"]:
			replay.remove_theme_stylebox_override(part)


func show_view(i: int) -> void:
	_view = i
	for v in _views.size():
		_views[v].set_pressed_no_signal(v == i)
	_wide = _scroll.size.x >= WIDE
	_head.visible = not _wide
	table.room = _scroll.size.y
	table.show_match(details, MatchTable.ALL if _wide else [MatchTable.SCORES, MatchTable.STATS][i])


## Follows the window: other columns past WIDE, taller rows with more room.
func _refit() -> void:
	if _wide != (_scroll.size.x >= WIDE):
		show_view(_view)
	else:
		table.room = _scroll.size.y
		table.fit()


func _draw_hero() -> void:
	if details.is_empty():
		return
	var w := hero.size.x
	var h := hero.size.y
	var tone := MatchHistory.result_color(details)
	hero.draw_rect(Rect2(0, 0, w, h), DarkRelay.INSET)
	var d := MatchHistory.voyager(details.get("champion", ""))
	var tex: Texture2D = AbilityIcons.splash(d, details.get("skin", "")) if d != null else null
	var left := w * 0.36
	if tex != null:
		var span := h / (w - left) * float(tex.get_width()) / float(tex.get_height())
		hero.draw_texture_rect_region(tex, Rect2(left, 0, w - left, h), Rect2(0, tex.get_height() * clampf(0.36 - span * 0.5, 0.0, 1.0), tex.get_width(), tex.get_height() * span))
	var bg := DarkRelay.INSET
	var clear := Color(bg, 0.0)
	hero.draw_polygon(PackedVector2Array([Vector2(left - 1, 0), Vector2(left + 260, 0), Vector2(left + 260, h), Vector2(left - 1, h)]), PackedColorArray([bg, clear, clear, bg]))
	hero.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(left, 0), Vector2(left, h), Vector2(0, h)]), PackedColorArray([Color(tone, 0.2), Color(tone, 0), Color(tone, 0), Color(tone, 0.1)]))
	hero.draw_rect(Rect2(0, 0, 4, h), tone)
	var font := DarkRelay.ui_font()
	hero.draw_string(DarkRelay.display_font(true), Vector2(20, 42), MatchHistory.result_text(details), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, tone)
	hero.draw_string(font, Vector2(20, 67), "%s   ·   %s   ·   %s" % [MatchHistory.mode_text(details), PostGameScreen.clock(details.duration_seconds), MatchHistory.ago(details.finished_at)], HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	hero.draw_string(DarkRelay.ui_font(700), Vector2(20, 93), "%s   %d / %d / %d" % [d.display_name if d != null else "", details.kills, details.deaths, details.assists], HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SUB, DarkRelay.SIGNAL)
