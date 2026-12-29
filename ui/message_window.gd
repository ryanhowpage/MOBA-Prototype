class_name MessageWindow
extends PanelContainer
## The chat with one friend (core/friend_messages.gd), bottom right, beside
## the friends list when that is open. Opened by Social.open_chat(). It stays
## up on the menu and in a lobby, and goes when an online draft or match
## starts. Labels are in Title Case, like the menu; messages stay as written.

const WIDTH := 440.0
const HEIGHT := 600.0
const BUBBLE_WIDTH := 300.0
## Messages closer together than this share one time.
const TOGETHER := 300

var who := {}
var _face: Control
var _title: Label
var _status: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _hint: Label
var _more: Button
var _send: Button
var line: LineEdit
var _menu := PopupMenu.new()
var _drawn := ""
var _error := ""
var _sending := false
## The chat ended while it was open: one of the two removed the other.
var _ended := false


func _init(friend := {}) -> void:
	who = friend
	name = "MessageWindow"


func _ready() -> void:
	# Clicks on it never move the Voyager underneath (Hud.mouse_over_ui).
	add_to_group(SurrenderBanner.HUD_CLICK_GROUP)
	theme = DarkRelay.ui_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style := DarkRelay.window_style()
	style.bg_color.a = 1.0
	style.set_content_margin_all(DarkRelay.SP_4)
	add_theme_stylebox_override("panel", style)
	_build()
	line.text = Social.messages.drafts.get(who.id, "")
	line.caret_column = line.text.length()
	Social.messages.open_id = who.id
	Social.messages.changed.connect(refresh)
	Social.changed.connect(refresh)
	get_viewport().size_changed.connect(place)
	place()
	refresh()
	Social.messages.read(who.id)
	line.grab_focus()


func _exit_tree() -> void:
	Social.messages.drafts[who.id] = line.text
	if Social.messages.open_id == who.id:
		Social.messages.open_id = ""
	Social.messages.changed.disconnect(refresh)
	Social.changed.disconnect(refresh)


func close() -> void:
	Audio.play_ui("ui_close")
	queue_free()


## Bottom right, left of the friends list while that is open.
func place() -> void:
	var room := get_viewport_rect().size
	var gap := float(DarkRelay.SP_4)
	size = Vector2(WIDTH, minf(HEIGHT, room.y - 2.0 * gap))
	var right := room.x - gap - (FriendsPanel.WIDTH if Social.panel_open() else 0.0)
	position = Vector2(maxf(gap, right - WIDTH), room.y - gap - size.y).round()


## Esc closes the chat, so on the menu and in a lobby it never leaves the screen
## under it. In a match it does that only while the player types here.
func _input(event: InputEvent) -> void:
	if (event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel")) and (line.has_focus() or Social.panel_open() or Social.messages.arrived.get_connections().is_empty()):
		get_viewport().set_input_as_handled()
		close()
	elif event is InputEventMouseButton and event.pressed and not get_global_rect().has_point(event.position):
		line.release_focus()


## Keys the text box didn't use never reach the screen under it.
func _unhandled_key_input(_event: InputEvent) -> void:
	if line.has_focus():
		get_viewport().set_input_as_handled()


# -------------------------------------------------------------- layout

func _build() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(head)
	_face = MarginContainer.new()
	head.add_child(_face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	head.add_child(words)
	_title = DarkRelay.title_label(who.name)
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_title)
	_status = DarkRelay.label("", DarkRelay.FS_SMALL)
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_status)
	var more := _icon_button("View Profile, Block Or Report")
	more.text = "…"
	more.pressed.connect(_open_menu.bind(more))
	head.add_child(more)
	var shut := _icon_button("Close (Esc)")
	shut.icon = DarkRelay.glyph_icon("close")
	shut.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shut.pressed.connect(close)
	head.add_child(shut)

	var rule := ColorRect.new()
	rule.color = DarkRelay.HULL_EDGE
	rule.custom_minimum_size.y = 1
	col.add_child(rule)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_scroll)
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_right", DarkRelay.SP_2)
	_scroll.add_child(inset)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	inset.add_child(_list)

	_hint = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_hint)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(row)
	line = LineEdit.new()
	line.max_length = FriendMessages.MAX_TEXT
	line.keep_editing_on_text_submit = true
	line.placeholder_text = "Message %s" % who.name
	line.custom_minimum_size.y = DarkRelay.H_MD
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.text_submitted.connect(func(_text: String) -> void: send())
	row.add_child(line)
	_send = Button.new()
	_send.text = "Send"
	_send.focus_mode = Control.FOCUS_NONE
	_send.custom_minimum_size.y = DarkRelay.H_MD
	DarkRelay.make_primary(_send)
	_send.pressed.connect(send)
	row.add_child(_send)
	add_child(_menu)
	_menu.add_item("View Profile", 2)
	_menu.add_item("Report Messages", 0)
	_menu.add_item("Block Player", 1)
	_menu.id_pressed.connect(_on_menu)


func _icon_button(tip: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = DarkRelay.ICON_BUTTON
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(DarkRelay.H_MD, DarkRelay.H_MD)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = tip
	return b


# ---------------------------------------------------------------- list

func refresh() -> void:
	var now := Social.find(who.id)
	_ended = now.is_empty() and Social.loaded
	if not now.is_empty():
		who = now
	var status: String = who.get("status", "offline")
	var chat := Social.messages.chat(who.id)
	_hint.text = _error if _error != "" else _hint_text(chat, status)
	_hint.visible = _hint.text != ""
	_hint.add_theme_color_override("font_color", DarkRelay.BAD if _error != "" else DarkRelay.TEXT_2)
	line.editable = not _ended
	_send.disabled = _ended or _sending
	_status.text = "" if _ended else Social.status_text(who)
	_status.add_theme_color_override("font_color", FriendFace.status_color(status))
	# Days change at midnight, so the day is part of what is drawn.
	var drawn := var_to_str([chat.lines, chat.more, chat.loaded, chat.failed, status, who.get("badge", ""), Time.get_date_string_from_system()])
	if drawn == _drawn:
		return
	_drawn = drawn
	for c in _face.get_children():
		c.queue_free()
	_face.add_child(FriendFace.make(who, status))
	_draw_lines(chat)


func _hint_text(chat: Dictionary, status: String) -> String:
	if _ended:
		return "This Chat Has Ended."
	if not chat.loaded:
		return "Can't Reach The Account Service. Close This And Try Again." if chat.failed else "Loading…"
	if chat.earlier_failed:
		return "Couldn't Load Earlier Messages. Please Try Again."
	if not chat.can_read:
		return "%s's Game Doesn't Have Chat Yet. They See This After They Update." % who.name
	if status == "offline":
		return "%s Is Offline And Sees This At Their Next Sign-In." % who.name
	if status in FriendFace.IN_GAME:
		return "%s Is In A Match And May Answer Later." % who.name
	return "Say Hello To %s." % who.name if chat.lines.is_empty() else ""


func _draw_lines(chat: Dictionary) -> void:
	var bar := _scroll.get_v_scroll_bar()
	# New messages keep the view at the end, unless the player scrolled up.
	var from_end: float = bar.max_value - bar.page - _scroll.scroll_vertical
	var at_end := from_end < 40.0
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if chat.more:
		_more = Button.new()
		_more.text = "Show Earlier Messages"
		_more.focus_mode = Control.FOCUS_NONE
		_more.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_more.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		_more.pressed.connect(func() -> void:
			_more.disabled = true
			await Social.messages.read(who.id, true)
			if is_instance_valid(_more):
				_more.disabled = false)
		_list.add_child(_more)
	var last_day := ""
	for i in chat.lines.size():
		var l: Dictionary = chat.lines[i]
		var day := FriendMessages.day(l.at)
		if day != last_day:
			last_day = day
			var heading := DarkRelay.label(day, DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
			heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_list.add_child(heading)
		_list.add_child(_bubble(l))
		var next: Dictionary = chat.lines[i + 1] if i + 1 < chat.lines.size() else {}
		if next.is_empty() or next.me != l.me or next.at - l.at > TOGETHER or FriendMessages.day(next.at) != day:
			var time := DarkRelay.label(FriendMessages.clock(l.at), DarkRelay.FS_MICRO, DarkRelay.TEXT_3)
			time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if l.me else HORIZONTAL_ALIGNMENT_LEFT
			_list.add_child(time)
	# The new size is known a frame later.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		_scroll.scroll_vertical = int(bar.max_value if at_end else bar.max_value - bar.page - from_end)


func _bubble(l: Dictionary) -> Control:
	var box := PanelContainer.new()
	var style := DarkRelay.inset_style()
	style.bg_color = DarkRelay.HULL_EDGE.lightened(0.05) if l.me else DarkRelay.BUTTON_FILL
	style.set_content_margin_all(DarkRelay.SP_2)
	style.content_margin_left = DarkRelay.SP_3
	style.content_margin_right = DarkRelay.SP_3
	box.add_theme_stylebox_override("panel", style)
	box.size_flags_horizontal = Control.SIZE_SHRINK_END if l.me else Control.SIZE_SHRINK_BEGIN
	var text := DarkRelay.label(l.text, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	var wide := text.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_BODY).x + 2.0
	if wide > BUBBLE_WIDTH:
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = BUBBLE_WIDTH
	box.add_child(text)
	return box


# ------------------------------------------------------------- actions

func send() -> void:
	var text := line.text
	if _sending or _ended or text.strip_edges() == "":
		return
	_sending = true
	_error = ""
	_send.disabled = true
	line.clear()
	var id: String = who.id
	var why: String = await Social.messages.send(id, text)
	if not is_inside_tree():
		if why != "" and Social.messages.drafts.get(id, "") == "":
			Social.messages.drafts[id] = text
		return
	_sending = false
	_error = why
	if why != "" and line.text == "":
		# Nothing typed gets lost.
		line.text = text
		line.caret_column = text.length()
	refresh()


func _open_menu(from: Button) -> void:
	_menu.reset_size()
	var at := from.get_screen_position() + Vector2(from.size.x - _menu.size.x, from.size.y + 2.0)
	_menu.popup(Rect2i(at, Vector2i.ZERO))


func _on_menu(id: int) -> void:
	if id == 0:
		Social.open_report({"id": who.id, "name": who.name, "messages": true})
		return
	if id == 2:
		# Typing doesn't go on under it.
		line.release_focus()
		Social.open_profile({"id": who.id, "name": who.name})
		return
	var why: String = await Social.act("block", {"id": who.id})
	if is_inside_tree():
		_error = why
		refresh()
