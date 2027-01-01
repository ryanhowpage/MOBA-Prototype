class_name FriendsPanel
extends Control
## The friends list: a drawer on the right edge, over the main menu or a
## lobby (Social.open_panel()). Top to bottom: add a player by name, find
## Discord friends, lobby invites, friend requests, friends (online first),
## sent requests, players from recent matches and blocked players. Everything
## comes from the Social autoload; nothing is decided here. All text is in
## Title Case, like the main menu it opens on.

const WIDTH := 440.0
## Sections that start closed.
const FOLDED := ["Recent Players", "Blocked"]

var _drawer: PanelContainer
var _summary: Label
var _name: LineEdit
var _add: Button
var _note: Label
var _discord: Button
var _discord_line: HBoxContainer
var _list: VBoxContainer
var _hide: CheckButton
var _menu := PopupMenu.new()
var _menu_for := {}
var _open := {}
var _drawn := ""
var _note_left := 0.0
var _was_linked := false


func _ready() -> void:
	name = "FriendsPanel"
	theme = DarkRelay.ui_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Clicks beside the drawer close it (_gui_input).
	mouse_filter = Control.MOUSE_FILTER_STOP
	_was_linked = Social.discord.get("linked", false)
	_build()
	Social.changed.connect(_refresh)
	Social.messages.changed.connect(_refresh)
	_refresh()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.14)


func _exit_tree() -> void:
	Social.changed.disconnect(_refresh)
	Social.messages.changed.disconnect(_refresh)


func close() -> void:
	Audio.play_ui("ui_close")
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		close()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## Keys typed here (a name, Enter) never reach the lobby under it.
func _unhandled_key_input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _note_left > 0.0:
		_note_left -= delta
		if _note_left <= 0.0:
			_note.hide()


# -------------------------------------------------------------- layout

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(DarkRelay.VOID, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_drawer = PanelContainer.new()
	_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	# A drawer on the window's edge: only its open side has the steel rail.
	var style := DarkRelay.panel_style(DarkRelay.STEEL, 0, 0)
	style.bg_color.a = 1.0
	style.border_width_left = 3
	style.set_content_margin_all(DarkRelay.SP_4)
	_drawer.add_theme_stylebox_override("panel", style)
	add_child(_drawer)
	_drawer.anchor_left = 1.0
	_drawer.anchor_right = 1.0
	_drawer.anchor_bottom = 1.0
	_drawer.offset_left = -WIDTH
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	_drawer.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(head)
	head.add_child(DarkRelay.title_label("Friends"))
	_summary = DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_summary)
	var shut := Button.new()
	shut.theme_type_variation = DarkRelay.ICON_BUTTON
	shut.icon = DarkRelay.glyph_icon("close")
	shut.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shut.custom_minimum_size = Vector2(DarkRelay.H_MD, DarkRelay.H_MD)
	shut.tooltip_text = "Close (Esc)"
	shut.pressed.connect(close)
	head.add_child(shut)

	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(add_row)
	_name = LineEdit.new()
	_name.placeholder_text = "Add A Friend By Name"
	_name.max_length = 32
	_name.custom_minimum_size.y = DarkRelay.H_MD
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_submitted.connect(func(_text: String) -> void: _on_add())
	_name.text_changed.connect(func(text: String) -> void: _add.disabled = text.strip_edges() == "")
	add_row.add_child(_name)
	_add = _button("Add", _on_add, true)
	_add.disabled = true
	add_row.add_child(_add)

	_note = DarkRelay.label("", DarkRelay.FS_BODY)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.hide()
	col.add_child(_note)

	_discord = _button("Find Discord Friends", _on_discord)
	_discord.icon = MainMenu.discord_icon(18)
	_discord.add_theme_color_override("icon_normal_color", MainMenu.COL_DISCORD)
	_discord.tooltip_text = "Opens Discord In Your Browser To Ask Permission.\nDiscord Friends Who Play The Relay Are Then Added For You."
	col.add_child(_discord)
	_discord_line = HBoxContainer.new()
	_discord_line.add_theme_constant_override("separation", DarkRelay.SP_2)
	var mark := TextureRect.new()
	mark.texture = MainMenu.discord_icon(18)
	mark.modulate = MainMenu.COL_DISCORD
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_discord_line.add_child(mark)
	var on := DarkRelay.label("Discord Friends Are Added For You", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	on.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_discord_line.add_child(on)
	var off := _small("Turn Off", func() -> void: _do("discord-off", {}, "Discord Friends Are Off. Friends You Have Stay."))
	off.tooltip_text = "The Relay Stops Reading Your Discord Friends"
	_discord_line.add_child(off)
	col.add_child(_discord_line)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", DarkRelay.SP_1)
	# Room for the scroll bar beside the rows.
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_right", DarkRelay.SP_2)
	scroll.add_child(inset)
	inset.add_child(_list)

	_hide = CheckButton.new()
	_hide.text = "Appear Offline"
	_hide.tooltip_text = "Friends See You As Offline. You Can Still See And Invite Them."
	_hide.toggled.connect(_on_hide)
	col.add_child(_hide)
	add_child(_menu)
	_menu.id_pressed.connect(_on_menu)


func _button(text: String, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = DarkRelay.H_MD
	if primary:
		DarkRelay.make_primary(b)
	b.pressed.connect(action)
	return b


func _small(text: String, action: Callable, primary := false) -> Button:
	var b := _button(text, action, primary)
	b.custom_minimum_size.y = DarkRelay.H_SM
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	return b


# ---------------------------------------------------------------- list

func _refresh() -> void:
	var total: int = Social.friends.size()
	_summary.text = "%d Online · %d Total" % [Social.online_count(), total] if total > 0 else ""
	var linked: bool = Social.discord.get("linked", false)
	_discord.visible = Social.discord.get("available", false) and not linked
	_discord_line.visible = linked
	if linked and not _was_linked:
		_say("Discord Friends Who Play The Relay Are In Your List Now.")
	_was_linked = linked
	_hide.set_pressed_no_signal(Social.appear_offline)
	# Redrawing under the mouse loses a press, so only when something changed.
	var why: String = Social.invite_problem()
	var now := var_to_str([Social.loaded, Social.unreachable, Social.friends, Social.incoming, Social.outgoing, Social.blocked,
		Social.recent, Social.invites, Social.draft_invites, _open, why, Social.doing().get("server", ""), Social.friends.map(Social.can_party),
		Social.messages.available, Social.messages.unread, Social.messages.open_id])
	if now == _drawn:
		return
	_drawn = now
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if not Social.loaded:
		_line("Can't Reach The Account Service. Trying Again…" if Social.unreachable else "Loading Your Friends…")
		return
	if Social.unreachable:
		_line("Can't Reach The Account Service. This List May Be Old.", DarkRelay.WARN)
	if _section("Lobby Invites", Social.invites):
		for p in Social.invites:
			_row(p, "%s · %d/%d" % [Social.game_name(p), int(p.players), int(p.seats)], DarkRelay.GOOD,
				[_small("Join", _join.bind(p), true), _small("Dismiss", _do.bind("dismiss", {"id": p.id}, ""))])
	if _section("Captain Draft Invites", Social.draft_invites):
		for p in Social.draft_invites:
			_row(p, "Wants To Draft Against You", DarkRelay.GOOD,
				[_small("Join", _join_draft.bind(p), true), _small("Dismiss", Social.dismiss_draft.bind(p))])
	if _section("Friend Requests", Social.incoming):
		for p in Social.incoming:
			_row(p, "Wants To Be Friends", DarkRelay.TEXT_2,
				[_small("Accept", _do.bind("accept", {"id": p.id}, "%s Is Your Friend Now." % p.name), true), _small("Decline", _do.bind("decline", {"id": p.id}, ""))])
	var online: Array = Social.friends.filter(func(f: Dictionary) -> bool: return f.status != "offline")
	var away: Array = Social.friends.filter(func(f: Dictionary) -> bool: return f.status == "offline")
	if _section("Online", online):
		for f in online:
			_friend(f, why)
	if _section("Offline", away):
		for f in away:
			_friend(f, why)
	if Social.friends.is_empty():
		_line("No Friends Yet. Add Someone By Name, Or Pick Them From Your Recent Players Below." if not Social.recent.is_empty()
			else "No Friends Yet. Add Someone By The Name They Play With.")
	if _section("Sent Requests", Social.outgoing):
		for p in Social.outgoing:
			_row(p, "Waiting For An Answer", DarkRelay.TEXT_3, [_small("Cancel", _do.bind("cancel", {"id": p.id}, ""))])
	if _section("Recent Players", Social.recent):
		for p in Social.recent:
			var sent: bool = Social.outgoing.any(func(o: Dictionary) -> bool: return o.id == p.id)
			var add := _small("Sent" if sent else "Add", _do.bind("request", {"id": p.id}, "Request Sent To %s." % p.name))
			add.disabled = sent
			_row(p, "Your Teammate" if p.get("ally", false) else "Played Against You", DarkRelay.TEXT_2, [add, _more(p, false)])
	if _section("Blocked", Social.blocked):
		for p in Social.blocked:
			_row(p, "Can't Send You Requests Or Chat", DarkRelay.TEXT_3, [_small("Unblock", _do.bind("unblock", {"id": p.id}, ""))])


func _line(text: String, color := DarkRelay.TEXT_2) -> void:
	var l := DarkRelay.label(text, DarkRelay.FS_BODY, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)


## The heading of a section with something in it. False when its rows don't
## show: nothing in it, or folded.
func _section(title: String, rows: Array) -> bool:
	if rows.is_empty():
		return false
	if _list.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = DarkRelay.SP_2
		_list.add_child(gap)
	var folds := title in FOLDED
	# With no friends yet the recent players are the way to start.
	var open: bool = _open.get(title, not folds or (title == "Recent Players" and Social.friends.is_empty()))
	var head := Button.new()
	head.flat = true
	head.text = "%s · %d" % [title, rows.size()]
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_theme_font_override("font", DarkRelay.ui_font(700))
	head.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	head.add_theme_color_override("font_color", DarkRelay.TEXT_2)
	for state in ["normal", "hover", "pressed"]:
		head.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	head.icon = DarkRelay.glyph_icon("up" if open else "down")
	head.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_theme_constant_override("icon_max_width", 12)
	head.pressed.connect(func() -> void:
		_open[title] = not open
		_refresh())
	_list.add_child(head)
	return open


func _friend(f: Dictionary, no_invite: String) -> void:
	var actions: Array = []
	var here: bool = f.server != "" and f.server == Social.doing().get("server", "")
	if Social.joinable(f):
		var join := _small("Join", _join.bind(f), true)
		join.tooltip_text = "Leave Here And Join This Lobby"
		actions.append(join)
	elif f.status in ["menu", "lobby", "practice", "bots", "tutorial"] and not here and no_invite == "" and f.channel == BuildChannel.id():
		var invite := _small("Invite", _do.bind("invite", {"id": f.id}, "Invite Sent To %s." % f.name), true)
		invite.tooltip_text = "Ask Them To Join This Lobby"
		actions.append(invite)
	elif Social.can_party(f):
		var ask := _small("Invite", _invite_to_party.bind(f), true)
		ask.tooltip_text = "Ask Them Into Your Party For The Queue"
		actions.append(ask)
	if Social.messages.available:
		actions.append(_talk(f))
	actions.append(_more(f, true))
	_row(f, "In This Lobby With You" if here else Social.status_text(f), FriendFace.status_color(f.status), actions, f.status)


func _row(p: Dictionary, text: String, color: Color, actions: Array, status := "") -> void:
	var plate := PanelContainer.new()
	var style := DarkRelay.inset_style()
	style.set_content_margin_all(DarkRelay.SP_2)
	if status != "" and Social.messages.open_id == p.id:
		style.border_color = DarkRelay.UI_LINE
		style.set_border_width_all(1)
	plate.add_theme_stylebox_override("panel", style)
	_list.add_child(plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	plate.add_child(row)
	row.add_child(FriendFace.make(p, status))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DarkRelay.SP_2)
	words.add_child(top)
	var who := DarkRelay.label(p.name, DarkRelay.FS_BODY, DarkRelay.TEXT_2 if status == "offline" else DarkRelay.SIGNAL)
	who.add_theme_font_override("font", DarkRelay.ui_font(650))
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(who)
	var level := int(p.get("level", 0))
	if level > 0:
		top.add_child(DarkRelay.label("Lv %d" % level, DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
	var line := DarkRelay.label(text, DarkRelay.FS_SMALL, color)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	line.tooltip_text = text
	words.add_child(line)
	for b in actions:
		row.add_child(b)


## Opens the chat with a friend, with a gold count of unread messages.
func _talk(f: Dictionary) -> Button:
	var b := Button.new()
	b.theme_type_variation = DarkRelay.ICON_BUTTON
	b.icon = DarkRelay.glyph_icon("chat")
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(DarkRelay.H_SM, DarkRelay.H_SM)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = "Message %s" % f.name
	b.pressed.connect(Social.open_chat.bind(f.id))
	var waiting := int(Social.messages.unread.get(f.id, 0))
	if waiting > 0:
		var count := FriendsButton.count_label()
		count.text = str(mini(waiting, 99))
		b.add_child(count)
		# On the button's corner, over the "…" button beside it.
		count.z_index = 1
		count.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		count.offset_left = -12.0
		count.offset_top = -8.0
		count.offset_right = 8.0
		count.offset_bottom = 12.0
	return b


## The "…" button: view profile, remove, block and report.
func _more(p: Dictionary, friend: bool) -> Button:
	var b := Button.new()
	b.theme_type_variation = DarkRelay.ICON_BUTTON
	b.text = "…"
	b.custom_minimum_size = Vector2(DarkRelay.H_SM, DarkRelay.H_SM)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = "View Profile, Remove, Block Or Report" if friend else "View Profile, Block Or Report"
	b.pressed.connect(func() -> void:
		_menu_for = p
		_menu.clear()
		_menu.add_item("View Profile", 3)
		if friend:
			_menu.add_item("Remove Friend", 0)
		_menu.add_item("Block Player", 1)
		_menu.add_item("Report Player", 2)
		_menu.reset_size()
		var at := b.get_screen_position() + Vector2(b.size.x - _menu.size.x, b.size.y + 2.0)
		_menu.popup(Rect2i(at, Vector2i.ZERO)))
	return b


# ------------------------------------------------------------- actions

func _on_menu(id: int) -> void:
	if id == 0:
		_do("remove", {"id": _menu_for.id}, "%s Is No Longer Your Friend." % _menu_for.name)
	elif id == 2:
		Social.open_report({"id": _menu_for.id, "name": _menu_for.name, "messages": Social.messages.shared_with(_menu_for.id)})
	elif id == 3:
		Social.open_profile({"id": _menu_for.id, "name": _menu_for.name})
	else:
		_do("block", {"id": _menu_for.id}, "%s Is Blocked. Their Requests And Chat Stay Hidden." % _menu_for.name)


func _on_add() -> void:
	var player := _name.text.strip_edges()
	if player == "" or _add.disabled:
		return
	_add.disabled = true
	var before: int = Social.friends.size()
	var why: String = await Social.act("request", {"name": player})
	if not is_inside_tree():
		return
	if why == "":
		_name.clear()
		_say("%s Is Your Friend Now." % player if Social.friends.size() > before else "Request Sent To %s." % player)
	else:
		_say(why, true)
	_add.disabled = _name.text.strip_edges() == ""


func _on_discord() -> void:
	_discord.disabled = true
	var why: String = await Social.find_discord_friends()
	if not is_inside_tree():
		return
	_discord.disabled = false
	_say("Answer Discord In Your Browser, Then Come Back Here." if why == "" else why, why != "", 30.0)


func _on_hide(on: bool) -> void:
	_do("hidden", {"on": on}, "Friends See You As Offline Now." if on else "Friends Can See You Again.")


func _join(p: Dictionary) -> void:
	var why: String = Social.join(p)
	if why != "":
		_say(why, true)


func _join_draft(p: Dictionary) -> void:
	var why: String = Social.join_draft(p)
	if why != "":
		_say(why, true)


func _invite_to_party(f: Dictionary) -> void:
	Audio.play_ui("ui_click")
	var why: String = await Social.invite_to_party(f)
	if is_inside_tree():
		_say(why if why != "" else "Party Invite Sent To %s. They Have A Minute To Join." % f.name, why != "")


func _do(action: String, data: Dictionary, done: String) -> void:
	Audio.play_ui("ui_click")
	var why: String = await Social.act(action, data)
	if not is_inside_tree():
		return
	if why != "":
		_say(why, true)
		_hide.set_pressed_no_signal(Social.appear_offline)
	elif done != "":
		_say(done)


## A line under the name field about what just happened.
func _say(text: String, bad := false, seconds := 7.0) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", DarkRelay.BAD if bad else DarkRelay.GOOD)
	_note.show()
	_note_left = seconds
