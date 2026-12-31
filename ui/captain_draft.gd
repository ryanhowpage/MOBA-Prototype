class_name CaptainDraft
extends HBoxContainer
## The Draft Tool's Captain Draft tab: start a draft against a friend, join
## one with its code, or go back to one of your own. The draft itself opens
## over the whole window (ui/captain_draft_screen.gd); the account service runs
## it (core/captain_drafts.gd).

const SERIES := {1: "Single Game", 3: "Bo3", 5: "Bo5"}
const TIMER_TEXT := {
	"tournament": "30 seconds a ban, 65 seconds a pick, and 60 extra seconds a game for your picks.",
	"fast": "20 seconds a ban and 30 seconds a pick.",
	"none": "Take as long as you like.",
}
## What a draft waits for, in Your Drafts.
const WAITING := {"room": "Waiting Room", "next": "Next Game", "result": "Who Won?"}

var drafts := CaptainDrafts.new()
var store: DraftToolStore
var screen: CaptainDraftScreen = null
var format := "t5"
var best := 1
var timer := "tournament"

var _fearless := CheckButton.new()
var _fearless_row: Control
var _timer_line: Label
var _create: Button
var _start_status: Label
var _code := LineEdit.new()
var _boxes: Array[Label] = []
var _join: Button
var _join_status: Label
var _rows: VBoxContainer
var _busy := false


func _init(tool_store: DraftToolStore = null) -> void:
	store = tool_store
	name = "CaptainPage"
	add_theme_constant_override("separation", DarkRelay.SP_4)


func _ready() -> void:
	add_child(drafts)
	drafts.changed.connect(_show_rows)
	drafts.ended.connect(_on_ended)
	_build_start()
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", DarkRelay.SP_4)
	add_child(right)
	_build_join(right)
	_build_rows(right)
	_show_code()


# ----------------------------------------------------------------- build

func _panel(parent: Control, title: String, line: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_PANEL)
	style.set_content_margin_all(DarkRelay.SP_5)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	panel.add_child(col)
	col.add_child(DarkRelay.title_label(title, DarkRelay.FS_TITLE + 2, DarkRelay.SIGNAL))
	col.add_child(_text(line))
	return col


## A small line that wraps.
func _text(text: String, color := DarkRelay.TEXT_2) -> Label:
	var l := DarkRelay.label(text, DarkRelay.FS_SMALL, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 200
	return l


## A caption over buttons of which one is on: `choices` is {value: label}.
func _choice(parent: Control, caption: String, choices: Dictionary, value: Variant, picked: Callable) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = DarkRelay.SP_1
	parent.add_child(gap)
	parent.add_child(DarkRelay.label(caption, DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	parent.add_child(row)
	var group := ButtonGroup.new()
	for key in choices:
		var b := CaptainDraftScreen._button(choices[key], func() -> void: picked.call(key))
		b.name = "%s_%s" % [caption.replace(" ", ""), key]
		b.toggle_mode = true
		b.button_group = group
		b.set_pressed_no_signal(key == value)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)


func _build_start() -> void:
	var col := _panel(self, "Start A Draft", "You get a code. Whoever you give it to is the other captain.")
	_choice(col, "Format", CaptainDrafts.FORMATS, format, func(id: String) -> void: format = id)
	_choice(col, "Series", SERIES, best, func(n: int) -> void:
		best = n
		_show_choices())
	var well := PanelContainer.new()
	var style := DarkRelay.inset_style()
	style.border_color = DarkRelay.HULL_EDGE
	style.set_border_width_all(1)
	style.content_margin_left = DarkRelay.SP_3
	style.content_margin_right = DarkRelay.SP_3
	well.add_theme_stylebox_override("panel", style)
	col.add_child(well)
	_fearless_row = well
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	well.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	var title := DarkRelay.label("Fearless", DarkRelay.FS_BODY)
	title.add_theme_font_override("font", DarkRelay.ui_font(600))
	words.add_child(title)
	words.add_child(_text("You can't pick a Voyager you already played in this series. Your opponent still can."))
	_fearless.name = "Fearless"
	_fearless.focus_mode = Control.FOCUS_NONE
	_fearless.button_pressed = true
	_fearless.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_fearless)
	_choice(col, "Pick Timer", CaptainDrafts.TIMERS, timer, func(id: String) -> void:
		timer = id
		_show_choices())
	_timer_line = _text("")
	col.add_child(_timer_line)
	var gap := Control.new()
	gap.custom_minimum_size.y = DarkRelay.SP_2
	col.add_child(gap)
	_create = CaptainDraftScreen._button("Create Draft", create)
	_create.name = "CreateDraft"
	_create.custom_minimum_size.y = DarkRelay.H_LG
	_create.add_theme_font_size_override("font_size", DarkRelay.FS_SUB - 2)
	DarkRelay.make_primary(_create)
	col.add_child(_create)
	_start_status = _text("", DarkRelay.BAD)
	col.add_child(_start_status)
	_show_choices()


func _build_join(parent: Control) -> void:
	var col := _panel(parent, "Join With A Code", "Type or paste the code you were given.")
	# The boxes show what is typed in an invisible text box over them.
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(6 * 62 + 5 * DarkRelay.SP_2, 70)
	stack.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(stack)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	stack.add_child(row)
	for i in 6:
		var box := DarkRelay.title_label("", 36, DarkRelay.SIGNAL)
		box.custom_minimum_size = Vector2(62, 70)
		box.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(box)
		_boxes.append(box)
	_code.name = "Code"
	_code.set_anchors_preset(Control.PRESET_FULL_RECT)
	_code.self_modulate.a = 0.0
	_code.context_menu_enabled = false
	_code.tooltip_text = "Type Or Paste A Draft Code"
	_code.text_changed.connect(func(_t: String) -> void: _show_code())
	_code.focus_entered.connect(_show_code)
	_code.focus_exited.connect(_show_code)
	_code.text_submitted.connect(func(_t: String) -> void: join(_code.text))
	stack.add_child(_code)
	var under := HBoxContainer.new()
	under.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(under)
	_join = CaptainDraftScreen._button("Join Draft", func() -> void: join(_code.text))
	_join.name = "JoinDraft"
	under.add_child(_join)
	_join_status = _text("")
	_join_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_join_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	under.add_child(_join_status)
	_say(_join_status, "")


func _build_rows(parent: Control) -> void:
	var col := _panel(parent, "Your Drafts", "Close the game and come back whenever you like. Open drafts are kept for 24 hours.")
	(col.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", DarkRelay.SP_2)
	scroll.add_child(_rows)


# ----------------------------------------------------------------- state

## The tab opened: read the player's drafts.
func refresh() -> void:
	_show_rows()
	if not _signed_in():
		_say(_start_status, CaptainDrafts.NO_SIGN_IN)
		_create.disabled = true
		_show_code()
		return
	var why := await drafts.look_up()
	if is_inside_tree() and why != "":
		_empty(why)


func _signed_in() -> bool:
	return AccountSession.signed_in() or drafts.stand_in.is_valid()


func _show_choices() -> void:
	_fearless.disabled = best == 1
	_fearless_row.modulate.a = 0.45 if best == 1 else 1.0
	_timer_line.text = TIMER_TEXT[timer]


func _show_code() -> void:
	var code := CaptainDrafts.clean(_code.text)
	if code != _code.text:
		_code.text = code
		_code.caret_column = code.length()
	for i in _boxes.size():
		_boxes[i].text = code[i] if i < code.length() else ""
		var style := DarkRelay.inset_style()
		style.border_color = DarkRelay.UI_LINE if _code.has_focus() and i == mini(code.length(), 5) else DarkRelay.HULL_EDGE
		style.set_border_width_all(1)
		_boxes[i].add_theme_stylebox_override("normal", style)
	_join.disabled = code.length() < 6 or _busy or not _signed_in()


## An empty line under Join says what a third person can do.
func _say(line: Label, why: String) -> void:
	var hint := line == _join_status and why == ""
	line.text = "A third person with the code can watch." if hint else why
	line.add_theme_color_override("font_color", DarkRelay.TEXT_3 if hint else DarkRelay.BAD)


func create() -> void:
	await _go(_start_status, drafts.create.bind(format, best, _fearless.button_pressed and best > 1, timer))


func join(code: String, note := "") -> void:
	if CaptainDrafts.clean(code).length() == 6:
		await _go(_join_status, drafts.join.bind(code))
		if note != "" and screen != null:
			screen.say(note, true)


func _go(line: Label, call: Callable) -> void:
	if _busy or screen != null:
		return
	_busy = true
	_say(_start_status, "")
	_say(_join_status, "")
	_create.disabled = true
	_show_code()
	var why: String = await call.call()
	_busy = false
	if not is_inside_tree():
		return
	_create.disabled = false
	if why == "":
		_code.text = ""
		_code.release_focus()
		_open_screen()
	else:
		_say(line, why)
	_show_code()


func _open_screen() -> void:
	screen = CaptainDraftScreen.new(drafts, store)
	add_child(screen)
	Audio.play_ui("ui_open")


func _on_ended(why: String) -> void:
	if screen != null:
		screen.queue_free()
		screen = null
	_say(_join_status, why)
	# The service hears about the leaving first.
	await get_tree().create_timer(0.4).timeout
	if is_inside_tree() and is_visible_in_tree() and screen == null:
		refresh()


# ----------------------------------------------------------- your drafts

func _empty(text: String) -> void:
	for c in _rows.get_children():
		c.queue_free()
	_rows.add_child(_text(text, DarkRelay.TEXT_3))


func _show_rows() -> void:
	if screen != null:
		return
	if not drafts.listed or drafts.drafts.is_empty():
		_empty("No Drafts Yet." if drafts.listed or not _signed_in() else "Loading Your Drafts…")
		return
	for c in _rows.get_children():
		c.queue_free()
	for d: Dictionary in drafts.drafts:
		_rows.add_child(_row(d))


func _row(d: Dictionary) -> Control:
	var well := PanelContainer.new()
	var style := DarkRelay.inset_style()
	style.border_color = DarkRelay.HULL_EDGE
	style.set_border_width_all(1)
	style.content_margin_left = DarkRelay.SP_3
	style.content_margin_right = DarkRelay.SP_3
	well.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	well.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	var title := DarkRelay.label("Vs " + str(d.opponent) if d.opponent != "" else "Code " + str(d.code), DarkRelay.FS_BODY)
	title.add_theme_font_override("font", DarkRelay.ui_font(600))
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(title)
	var line := DarkRelay.label(row_text(d), DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(line)
	var finished: bool = d.done
	var now: String = "Finished" if finished else WAITING.get(d.phase, "Your Turn" if d.your_turn else "Their Turn")
	var mark := DarkRelay.label(now, DarkRelay.FS_SMALL, DarkRelay.TEXT_3 if finished else DarkRelay.UI_LINE if d.your_turn else DarkRelay.TEXT_2)
	row.add_child(mark)
	var go := CaptainDraftScreen._button("Look Back" if finished else "Return", join.bind(str(d.code)))
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(go)
	return well


## "Bo5 Fearless · Game 2 · You lead 1-0", "Single Game · Yesterday".
static func row_text(d: Dictionary) -> String:
	var parts := [CaptainDrafts.series_name(int(d.best), d.fearless)]
	var mine := int(d.wins[0])
	var theirs := int(d.wins[1])
	if d.done:
		if int(d.best) > 1:
			parts.append("You %s %d-%d" % ["won" if mine > theirs else "lost", mine, theirs])
		parts.append(ago(int(d.at)))
	elif int(d.best) > 1 and d.opponent != "":
		parts.append("Game %d" % int(d.game))
		if mine + theirs > 0:
			parts.append("Tied %d-%d" % [mine, theirs] if mine == theirs else "You %s %d-%d" % ["lead" if mine > theirs else "trail", mine, theirs])
	return " · ".join(parts)


static func ago(at: int) -> String:
	var hours := int(Time.get_unix_time_from_system() - at) / 3600
	if hours < 1:
		return "Just Now"
	if hours < 24:
		return "%d Hour%s Ago" % [hours, "" if hours == 1 else "s"]
	return "Yesterday" if hours < 48 else "%d Days Ago" % (hours / 24)
