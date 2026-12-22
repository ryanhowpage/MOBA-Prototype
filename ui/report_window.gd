class_name ReportWindow
extends PanelContainer
## The small window behind the flag beside a player on the scoreboard, the
## post-game screen and the friends list: pick what went wrong, add a note,
## maybe block them too. The report goes to the account service
## (tools/accounts/reports.go), where a person reads it: nothing happens to
## the player by itself, and they are never told who sent it.

signal closed

const WIDTH := 440.0
const MAX_NOTE := 300
## Sent id, button text, tooltip.
const REASONS := [
	["chat", "Abusive Chat", "Insults, slurs, threats or spam in chat."],
	["away", "Left Or Went AFK", "They left, or stood still and didn't play."],
	["griefing", "Losing On Purpose", "Feeding, blocking teammates or helping the other team."],
	["cheating", "Cheating", "Scripts, map hacks or anything else the game doesn't allow."],
	["name", "Offensive Name", "Their player name is insulting or hateful."],
	["other", "Something Else", "Tell us what happened in the note."],
]

## {name, voyager (ChampionData or null), team (-1 for none), already_blocked}
var who := {}
var reason := ""
var _note: TextEdit
var _count: Label
var _block: CheckBox
var _send: Button
var _status: Label


func _init(player := {}) -> void:
	who = player
	name = "ReportWindow"


func _ready() -> void:
	theme = DarkRelay.ui_theme()
	custom_minimum_size.x = WIDTH
	var style := DarkRelay.window_style()
	style.bg_color.a = 1.0
	style.set_content_margin_all(DarkRelay.SP_4)
	add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	add_child(col)
	_build_head(col)

	col.add_child(DarkRelay.label("What happened?", DarkRelay.FS_BODY, DarkRelay.TEXT_2))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	grid.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	col.add_child(grid)
	var group := ButtonGroup.new()
	for r in REASONS:
		var b := Button.new()
		b.name = "Reason_" + r[0]
		b.text = r[1]
		b.tooltip_text = r[2]
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = DarkRelay.H_MD
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggled.connect(func(on: bool) -> void:
			if on:
				choose(r[0]))
		grid.add_child(b)

	_note = TextEdit.new()
	_note.placeholder_text = "Add a note (optional)"
	_note.custom_minimum_size.y = 72
	_note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_note.text_changed.connect(_on_note)
	col.add_child(_note)

	_block = CheckBox.new()
	_block.text = "Block This Player Too"
	_block.tooltip_text = "Hides their chat and friend requests. Undo it in Friends."
	_block.focus_mode = Control.FOCUS_NONE
	_block.visible = not who.get("already_blocked", false)
	col.add_child(_block)

	_status = DarkRelay.label("A person reads every report. They won't be told who sent it.", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.x = WIDTH - 2.0 * DarkRelay.SP_4
	col.add_child(_status)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(row)
	row.add_child(_button("Cancel", func() -> void: closed.emit()))
	_send = _button("Send Report", func() -> void: pass)
	DarkRelay.make_primary(_send)
	_send.disabled = true
	row.add_child(_send)


func _build_head(col: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(head)
	var d = who.get("voyager")
	if d is ChampionData:
		var face := TextureRect.new()
		face.texture = AbilityIcons.portrait(d)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.custom_minimum_size = Vector2(48, 48)
		head.add_child(face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	head.add_child(words)
	var title := DarkRelay.title_label("Report %s" % who.get("name", ""))
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(title)
	if d is ChampionData:
		var team := int(who.get("team", -1))
		words.add_child(DarkRelay.label("%s  ·  %s Team" % [d.display_name, Game.team_name(team)], DarkRelay.FS_BODY, Game.team_color(team).lightened(0.3)))


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(120, DarkRelay.H_MD)
	b.pressed.connect(action)
	return b


func choose(id: String) -> void:
	reason = id
	_send.disabled = false


func _on_note() -> void:
	if _note.text.length() > MAX_NOTE:
		_note.text = _note.text.left(MAX_NOTE)
		_note.set_caret_line(_note.get_line_count() - 1)
		_note.set_caret_column(MAX_NOTE)


## The flag drawn beside a player who can be reported. `done`: already sent.
static func draw_flag(on: CanvasItem, r: Rect2, hover := false, done := false) -> void:
	var col := DarkRelay.TEXT_3 if done else DarkRelay.UI_LINE if hover else DarkRelay.TEXT_2
	if hover:
		on.draw_rect(r, Color(DarkRelay.UI_LINE, 0.14))
		on.draw_rect(r, Color(DarkRelay.UI_LINE, 0.8), false, 1.0)
	var o := r.position
	var k := r.size.x / 24.0
	if done:
		on.draw_polyline(PackedVector2Array([o + Vector2(6, 12.5) * k, o + Vector2(10.5, 17) * k, o + Vector2(18, 8) * k]), DarkRelay.GOOD, 2.0 * k, true)
		return
	on.draw_line(o + Vector2(7.5, 5) * k, o + Vector2(7.5, 19.5) * k, col, 2.0 * k, true)
	on.draw_colored_polygon(PackedVector2Array([o + Vector2(8.5, 5.5) * k, o + Vector2(18.5, 5.5) * k, o + Vector2(15.5, 9.5) * k, o + Vector2(18.5, 13.5) * k, o + Vector2(8.5, 13.5) * k]), col)
