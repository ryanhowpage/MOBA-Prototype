class_name ChatBox
extends VBoxContainer
## The in-match text chat (core/chat.gd), bottom left above the item grid.
## Enter opens it for team chat, Shift+Enter for all chat (actions
## "chat_team" / "chat_all", rebindable). While open: Enter sends (an empty
## line just closes), Esc cancels, Tab switches Team / All, the quick chat
## buttons send a ready-made line, and clicking a name in the log mutes or
## unmutes that player. /mute, /unmute and /help work too (Chat.command).
## A friend's private message (core/friend_messages.gd) shows here too; Tab then
## also reaches that friend, and the answer goes to them alone.
## Closed, the newest lines show for SHOW_TIME seconds and then fade; the log
## never takes clicks while closed, so it never gets in the way of the game.
## Never touches game state: it emits `send` and the HUD passes it on.

signal send(scope: int, text: String, quick: int)

const WIDTH := 380.0
const LOG_HEIGHT := 150.0
## Seconds a new line stays on screen while the box is closed, then its fade.
const SHOW_TIME := 10.0
const FADE_TIME := 1.5
## Lines kept for scrolling back while the box is open.
const MAX_LINES := 60

## Our own name: our lines always show, even with /mute all.
var my_name := ""
## Set by the HUD while a picker covers this corner: the closed log hides.
var log_hidden := false:
	set(v):
		if v != log_hidden:
			log_hidden = v
			_refresh()

var scope := Chat.TEAM
## The friend who last wrote to us, {id, name}: who Chat.FRIEND writes to.
var friend := {}
var _log: RichTextLabel
var _quick: HFlowContainer
var _row: HBoxContainer
var _scope_button: Button
var line: LineEdit
## {bb: String, at: float (seconds, Time.get_ticks_msec)}, oldest first.
var _lines: Array = []
var _open := false
## Senders named in the log; a name link's meta is its index here.
var _names: Array = []
var _shown_count := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	alignment = BoxContainer.ALIGNMENT_END
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(WIDTH, LOG_HEIGHT)
	_log.add_theme_font_size_override("normal_font_size", DarkRelay.FS_SMALL)
	_log.add_theme_constant_override("outline_size", 4)
	_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_log.add_theme_color_override("default_color", DarkRelay.SIGNAL)
	_log.meta_underlined = false
	_log.meta_clicked.connect(_on_name_clicked)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_log)

	_quick = HFlowContainer.new()
	_quick.add_theme_constant_override("h_separation", 4)
	_quick.add_theme_constant_override("v_separation", 4)
	_quick.custom_minimum_size.x = WIDTH
	for i in Chat.QUICK.size():
		var b := Button.new()
		b.text = Chat.QUICK[i][0]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		b.tooltip_text = "Send \"%s\" to the chat you have open." % Chat.QUICK[i][1]
		b.pressed.connect(_send_quick.bind(i))
		_quick.add_child(b)
	add_child(_quick)

	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 4)
	add_child(_row)
	_scope_button = Button.new()
	_scope_button.focus_mode = Control.FOCUS_NONE
	_scope_button.custom_minimum_size = Vector2(56, 0)
	_scope_button.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_scope_button.tooltip_text = "Who reads it: your team, every player, or the friend who wrote to you. Tab switches."
	_scope_button.pressed.connect(_next_scope)
	_row.add_child(_scope_button)
	line = LineEdit.new()
	line.max_length = Chat.MAX_TEXT
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	line.placeholder_text = "Enter sends, Esc cancels, /help"
	line.context_menu_enabled = false
	# Tab switches the scope instead of moving focus away (see _input).
	line.focus_next = NodePath(".")
	line.focus_previous = NodePath(".")
	line.text_submitted.connect(func(_t: String) -> void: _submit())
	_row.add_child(line)
	_set_open(false)


func _enter_tree() -> void:
	Social.messages.arrived.connect(_on_friend_wrote)
	_keep_typing.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _open and is_inside_tree():
		_keep_typing.call_deferred()


## Hiding the chat (the match ending) or moving it (the results) takes the
## cursor out of the text box: back to the line that was being written.
func _keep_typing() -> void:
	if _open and is_visible_in_tree() and not line.has_focus():
		line.grab_focus()


func _exit_tree() -> void:
	# MatchLoading cuts outside signals before freeing the retired match.
	if Social.messages.arrived.is_connected(_on_friend_wrote):
		Social.messages.arrived.disconnect(_on_friend_wrote)


func is_open() -> bool:
	return _open


## Opens the box for typing, in `chat_scope` (Chat.TEAM or Chat.ALL).
func open(chat_scope: int) -> void:
	set_scope(chat_scope)
	line.text = ""
	_set_open(true)
	line.grab_focus()


func close() -> void:
	if not _open:
		return
	line.release_focus()
	line.text = ""
	_set_open(false)


func set_scope(s: int) -> void:
	scope = s if Chat.valid_scope(s) or (s == Chat.FRIEND and _can_answer()) else Chat.TEAM
	_scope_button.text = "To %s" % friend.name if scope == Chat.FRIEND else Chat.scope_tag(scope)
	_scope_button.add_theme_color_override("font_color", _scope_color(scope))


## Team, All, then the friend who wrote last, if any.
func _next_scope() -> void:
	set_scope(Chat.ALL if scope == Chat.TEAM else Chat.FRIEND if scope == Chat.ALL and _can_answer() else Chat.TEAM)


func _can_answer() -> bool:
	return not friend.is_empty() and Social.messages.allowed_here()


func _on_friend_wrote(from: Dictionary, text: String) -> void:
	# An answer being typed still goes to the friend it was meant for.
	if not (_open and scope == Chat.FRIEND):
		friend = {"id": from.id, "name": from.name}
	_add_friend_line(from.name, text)


func _add_friend_line(who: String, text: String) -> void:
	_add("[color=#%s][lb]Friend] %s[/color]: %s" % [_scope_color(Chat.FRIEND).to_html(false), Chat.escape(who), Chat.escape(text)])


## Private: it never goes through the match server.
func _answer_friend(text: String) -> void:
	var to := friend
	Social.messages.answered(to.id)
	var why: String = await Social.messages.send(to.id, text)
	if not is_inside_tree():
		return
	if why == "":
		_add_friend_line("To " + to.name, text)
	else:
		add_system(KillFeed.title_case("%s didn't get your message: %s") % [to.name, why], true)


## A chat line from a player (the server's echo of ours included).
func add_message(msg_scope: int, team: int, sender: String, voyager: String, text: String) -> void:
	if sender != my_name and Chat.is_muted(sender):
		return
	var who := Chat.escape(sender)
	if voyager != "" and voyager != sender:
		who += " (%s)" % Chat.escape(voyager)
	var idx := _names.find(sender)
	if idx < 0:
		idx = _names.size()
		_names.append(sender)
	var bb := "[color=#%s][lb]%s][/color] [url=n%d][color=#%s]%s[/color][/url]: %s" % [
		_scope_color(msg_scope).to_html(false), Chat.scope_tag(msg_scope), idx,
		Game.team_color(team).lightened(0.25).to_html(false), who, Chat.escape(text)]
	_add(bb)


## A line only we see (command answers, mute changes), in Title Case like
## every in-game announcement. `cased`: already cased from its template.
func add_system(text: String, cased := false) -> void:
	_add("[color=#%s]%s[/color]" % [DarkRelay.TEXT_2.to_html(false), Chat.escape(text if cased else KillFeed.title_case(text))])


## Plain text of every line in the log, oldest first (for tests).
func log_text() -> String:
	return _log.get_parsed_text()


func _add(bb: String) -> void:
	_lines.append({"bb": bb, "at": Time.get_ticks_msec() / 1000.0})
	while _lines.size() > MAX_LINES:
		_lines.pop_front()
	_shown_count = -1
	_refresh()


func _send_quick(index: int) -> void:
	if scope == Chat.FRIEND:
		_answer_friend(Chat.quick_line(index))
	else:
		send.emit(scope, "", index)
	close()


func _submit() -> void:
	var t := Chat.clean_text(line.text)
	var s := scope
	close()
	if t == "":
		return
	var players := []
	if t.begins_with("/"):
		for unit in Game.units:
			if is_instance_valid(unit) and unit.is_champion and unit != Game.player and unit.player_name != "":
				players.append(unit.player_name)
	var answer := Chat.command(t, players)
	if answer != "":
		add_system(answer, true)  # Chat.command cases its own templates
		return
	if s == Chat.FRIEND:
		_answer_friend(t)
	else:
		send.emit(s, t, -1)


func _on_name_clicked(meta) -> void:
	var m := str(meta)
	var idx := m.substr(1).to_int() if m.begins_with("n") else -1
	if idx < 0 or idx >= _names.size():
		return
	var sender: String = _names[idx]
	if sender == "" or sender == my_name:
		return
	var on := not Chat.is_muted(sender)
	Chat.set_muted(sender, on)
	add_system(KillFeed.title_case("%s is muted. Click the name again to unmute." if on else "%s is unmuted.") % sender, true)


func _scope_color(s: int) -> Color:
	return DarkRelay.NEBULA.lightened(0.5) if s == Chat.FRIEND else DarkRelay.GOLD if s == Chat.ALL else DarkRelay.UI_LINE


func _set_open(on: bool) -> void:
	_open = on
	_quick.visible = on
	_row.visible = on
	_log.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	_log.scroll_active = on
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(DarkRelay.UI_BG, 0.7 if on else 0.0)
	bg.set_content_margin_all(6)
	_log.add_theme_stylebox_override("normal", bg)
	_shown_count = -1
	_refresh()


func _process(_delta: float) -> void:
	if not _open and not _lines.is_empty() and _shown_count != 0:
		_refresh()


## Open: every kept line. Closed: only lines newer than SHOW_TIME + FADE_TIME,
## the log fading out with the newest one.
func _refresh() -> void:
	if _log == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var shown: Array = _lines
	if not _open:
		shown = _lines.filter(func(l) -> bool: return now - float(l.at) < SHOW_TIME + FADE_TIME)
	if shown.size() != _shown_count:
		_shown_count = shown.size()
		_log.text = "\n".join(shown.map(func(l) -> String: return l.bb))
	var alpha := 1.0
	if not _open:
		if log_hidden or shown.is_empty():
			alpha = 0.0
		else:
			var age := now - float(shown.back().at)
			alpha = clampf(1.0 - (age - SHOW_TIME) / FADE_TIME, 0.0, 1.0)
	_log.modulate.a = alpha


func _input(event: InputEvent) -> void:
	if not _open or not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		close()
	elif event.keycode == KEY_TAB or event.physical_keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
		_next_scope()


## Closed: Enter / Shift+Enter open the box. Open: keys the text box didn't
## use (F-keys, for example) stop here, so typing never casts, buys or opens
## anything in the match.
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not is_visible_in_tree():
		return
	if _open:
		get_viewport().set_input_as_handled()
		return
	# Another text box (the shop search) keeps its keys, Shift+Enter included.
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit or f is TextEdit:
		return
	if Keybinds.pressed(event, "chat_all"):
		get_viewport().set_input_as_handled()
		open(Chat.ALL)
	elif Keybinds.pressed(event, "chat_team"):
		get_viewport().set_input_as_handled()
		open(Chat.TEAM)
