class_name FirstSelectionPanel
extends Control
## The First Selection window of a two-team tournament (the server's
## PHASE_SELECTION, see DedicatedServer._begin_selection), centered over the
## lobby. The team holding First Selection picks a side (Blue or Red) or the
## draft order (first or second); then the other team picks the other. The
## choosing team's players (and referees) get the buttons; everyone else,
## spectators included, sees whose turn it is and the clock.

## The player picked `choice`: "blue", "red", "first" or "second".
signal chosen(choice: String)

## Names to show instead of the teams' (captain drafts: nobody has a side yet),
## and whether the choice runs on a clock.
var names: Array = []
var timed := true

var _labels := {"blue": Game.side_name(0) + " Side", "red": Game.side_name(1) + " Side", "first": "Draft First", "second": "Draft Second"}
var _hints := {"blue": "Play from the %s base" % Game.side_name(0), "red": "Play from the %s base" % Game.side_name(1),
	"first": "Make the first pick of the draft", "second": "Pick second, and answer their first pick"}

var _title := DarkRelay.title_label("First Selection", 28, VoyagerSelectLayout.TITLE)
var _who := RichTextLabel.new()
var _prompt := DarkRelay.label("", DarkRelay.FS_BODY, VoyagerSelectLayout.SOFT)
var _clock := DarkRelay.title_label("", DarkRelay.FS_TITLE, VoyagerSelectLayout.GOLD)
var _row := HBoxContainer.new()
var _buttons := {}
var _left := 0.0
var _options: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = VoyagerSelectLayout.BG
	sb.border_color = VoyagerSelectLayout.BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(DarkRelay.R_PANEL)
	sb.corner_detail = 1
	sb.set_content_margin_all(26)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 18
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(_clock)
	_who.bbcode_enabled = true
	_who.fit_content = true
	_who.scroll_active = false
	_who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_who.add_theme_font_size_override("normal_font_size", 19)
	_who.add_theme_font_size_override("bold_font_size", 19)
	_who.add_theme_color_override("default_color", VoyagerSelectLayout.TEXT)
	col.add_child(_who)
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_prompt)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 12)
	col.add_child(_row)
	for key in ["blue", "red", "first", "second"]:
		var b := Button.new()
		b.text = _labels[key]
		b.tooltip_text = _hints[key]
		b.custom_minimum_size = Vector2(178, 64)
		VoyagerSelectLayout.style_button(b, false)
		b.custom_minimum_size.y = 64
		if key in ["blue", "red"]:
			var team_col := VoyagerSelectLayout.team_color(0 if key == "blue" else 1)
			for state in ["normal", "hover"]:
				var s := (b.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
				s.border_color = team_col
				s.bg_color = Color(team_col, 0.22 if state == "hover" else 0.1)
				b.add_theme_stylebox_override(state, s)
			b.add_theme_color_override("font_color", team_col.lightened(0.35))
			b.add_theme_color_override("font_hover_color", team_col.lightened(0.5))
		b.pressed.connect(func() -> void: chosen.emit(key))
		_row.add_child(b)
		_buttons[key] = b


## Shows the server's selection state ({holder, stage, first, left, chooser,
## options}); `can_choose`: this client may pick for the choosing team.
func display(sel: Dictionary, can_choose: bool) -> void:
	var holder := int(sel.get("holder", 0))
	var chooser := int(sel.get("chooser", holder))
	var other := 1 - holder
	_options = sel.get("options", [])
	_left = float(sel.get("left", 0.0))
	var first := str(sel.get("first", ""))
	if int(sel.get("stage", 1)) == 1:
		_who.text = "[center]%s holds First Selection[/center]" % _team_bb(holder)
		_prompt.text = ("Choose a side or the draft order. %s gets the other choice." % _name_of(other)) if can_choose \
			else "%s is choosing a side or the draft order. %s gets the other choice." % [_name_of(holder), _name_of(other)]
	else:
		var took := ("takes the %s" % _labels[first]) if first in ["blue", "red"] else ("chooses to %s" % _labels[first].to_lower())
		_who.text = "[center]%s %s[/center]" % [_team_bb(holder), took]
		var what := "the draft order" if first in ["blue", "red"] else "a side"
		_prompt.text = (("You choose %s." if not names.is_empty() else "Your team chooses %s.") % what) if can_choose else "%s is choosing %s." % [_name_of(chooser), what]
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for key in _buttons:
		var b: Button = _buttons[key]
		b.visible = key in _options
		b.disabled = not can_choose
	_draw_clock()


func _process(delta: float) -> void:
	if not visible:
		return
	_left = maxf(0.0, _left - delta)
	_draw_clock()


func _draw_clock() -> void:
	_clock.text = "0:%02d" % ceili(_left) if timed else ""


func _name_of(t: int) -> String:
	return names[t] if t < names.size() else Game.team_name(t)


func _team_bb(t: int) -> String:
	if not names.is_empty():
		return "[b]%s[/b]" % names[t].replace("[", "[lb]")
	return "[b][color=#%s]%s[/color][/b]" % [VoyagerSelectLayout.team_color(t).lightened(0.25).to_html(false), Game.team_name(t)]
