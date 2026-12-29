class_name ReportWindow
extends PanelContainer
## The small window behind the flag beside a player on the scoreboard, the
## post-game screen and the friends list: pick what went wrong, add a note,
## maybe block them too. The report goes to the account service
## (tools/accounts/reports.go), where a person reads it: nothing happens to
## the player by itself, and they are never told who sent it. Opened by
## Social.open_report(), over a match, its results or the friends list. The
## match goes on under it.

const WIDTH := 440.0
const MAX_NOTE := 300
## Sent id, button text, tooltip.
const REASONS := [
	["chat", "Abusive Chat", "Insults, Slurs, Threats Or Spam In Chat."],
	["away", "Left Or Went AFK", "They Left, Or Stood Still And Didn't Play."],
	["griefing", "Losing On Purpose", "Feeding, Blocking Teammates Or Helping The Other Team."],
	["cheating", "Cheating", "Scripts, Map Hacks Or Anything Else The Game Doesn't Allow."],
	["name", "Offensive Name", "Their Player Name Is Insulting Or Hateful."],
	["other", "Something Else", "Tell Us What Happened In The Note."],
]

## Seconds the thank-you stays up.
const THANKS := 2.0
const PROMISE := "A Person Reads Every Report. They Won't Be Told Who Sent It."

## {id, name, and from a match: match (its id), voyager (ChampionData or null), team}
## and messages: true for a friend, whose last private messages can go along.
var who := {}
var reason := ""
var _note: TextEdit
var _messages: CheckBox
var _block: CheckBox
var _send: Button
var _status: Label
var _sending := false


func _init(player := {}) -> void:
	who = player
	name = "ReportWindow"


func _ready() -> void:
	# Clicks on it never move the Voyager underneath (Hud.mouse_over_ui).
	add_to_group(SurrenderBanner.HUD_CLICK_GROUP)
	mouse_filter = Control.MOUSE_FILTER_STOP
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

	col.add_child(DarkRelay.label("What Happened?", DarkRelay.FS_BODY, DarkRelay.TEXT_2))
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
	_note.placeholder_text = "Add A Note (Optional)"
	_note.custom_minimum_size.y = 72
	_note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_note.text_changed.connect(_on_note)
	col.add_child(_note)

	_messages = CheckBox.new()
	_messages.text = "Include Our Last 20 Messages"
	_messages.tooltip_text = "The Person Who Reads The Report Sees Them. Deleted 30 Days After It Is Handled."
	_messages.focus_mode = Control.FOCUS_NONE
	_messages.button_pressed = true
	_messages.hide()
	col.add_child(_messages)

	_block = CheckBox.new()
	_block.text = "Block This Player Too"
	_block.tooltip_text = "Hides Their Chat And Friend Requests. Undo It In Friends."
	_block.focus_mode = Control.FOCUS_NONE
	_block.visible = not Social.blocked.any(func(b: Dictionary) -> bool: return b.id == who.id)
	col.add_child(_block)

	_status = DarkRelay.label(PROMISE, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.x = WIDTH - 2.0 * DarkRelay.SP_4
	col.add_child(_status)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(row)
	row.add_child(_button("Cancel", close))
	_send = _button("Send Report", send)
	DarkRelay.make_primary(_send)
	_send.disabled = true
	row.add_child(_send)
	if who.get("messages", false):
		(grid.get_node("Reason_chat") as Button).button_pressed = true
	_center()
	get_viewport().size_changed.connect(_center)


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
	_messages.visible = id == "chat" and who.get("messages", false)
	_send.disabled = _sending
	reset_size()


func _on_note() -> void:
	if _note.text.length() > MAX_NOTE:
		_note.text = _note.text.left(MAX_NOTE)
		_note.set_caret_line(_note.get_line_count() - 1)
		_note.set_caret_column(MAX_NOTE)


## In the middle, at the size its text needs.
func _center() -> void:
	reset_size()
	position = ((get_viewport_rect().size - size) * 0.5).round()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_inside_tree():
		position = ((get_viewport_rect().size - size) * 0.5).round()


func close() -> void:
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventMouseButton and event.pressed and not get_global_rect().has_point(event.position):
		# Back to the match: its keys work again.
		_note.release_focus()


func send() -> void:
	if reason == "" or _sending:
		return
	_sending = true
	_send.disabled = true
	_say("Sending…", DarkRelay.TEXT_2)
	var block := _block.visible and _block.button_pressed
	var answer: Dictionary = await Social.send_report(who.merged({"messages": _messages.visible and _messages.button_pressed}, true), reason, _note.text.strip_edges(), block)
	if not is_inside_tree():
		return
	if answer.refused != "":
		_sending = false
		_send.disabled = false
		var blocked: bool = block and answer.block_refused == ""
		if blocked:
			_block.visible = false
			_block.button_pressed = false
		_say(answer.refused + (" %s Is Blocked." % who.name if blocked else ""), DarkRelay.BAD)
		return
	var thanks := "Report Sent. Thank You."
	if block:
		thanks = "Report Sent, And %s Is Blocked." % who.name if answer.block_refused == "" else "Report Sent, But Blocking Didn't Work: %s" % answer.block_refused
	_say(thanks, DarkRelay.GOOD)
	await get_tree().create_timer(THANKS, true, false, true).timeout
	if is_inside_tree():
		close()


func _say(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)
